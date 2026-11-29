# main.py — Money Radar Backend (FastAPI + Gemini 3.8 Flash + Supabase)
import json
import os
import re
from datetime import datetime, timezone
from io import BytesIO
from typing import Any, Optional

from dotenv import load_dotenv
from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.responses import HTMLResponse
from fastapi.middleware.cors import CORSMiddleware
from PIL import Image
from pydantic import BaseModel, Field
from supabase import Client, create_client

load_dotenv()

GEMINI_API_KEY = os.environ["GEMINI_API_KEY"]
SUPABASE_URL = os.environ["SUPABASE_URL"]
SUPABASE_KEY = os.environ["SUPABASE_SERVICE_ROLE_KEY"]
MODEL = "gemini-3.8-flash"

# المستخدم التجريبي الافتراضي للـ endpoints البسيطة (من Supabase Auth)
DEMO_USER_ID = "04a8a718-5127-4c76-bf17-e4eba54305fb"

from google import genai
from google.genai import types

gemini = genai.Client(api_key=GEMINI_API_KEY)
sb: Client = create_client(SUPABASE_URL, SUPABASE_KEY)

CATEGORIES = ["food", "transport", "bills", "shopping", "health",
              "entertainment", "transfer", "income", "education", "other"]

app = FastAPI(title="Money Radar", version="0.1.0")
app.add_middleware(
    CORSMiddleware, allow_origins=["*"], allow_credentials=True,
    allow_methods=["*"], allow_headers=["*"],
)


@app.get("/health")
def health():
    return {"ok": True, "model": MODEL}


# ---------- أدوات مساعدة ----------
def clean_json(text: str) -> dict[str, Any]:
    # Gemini أحيانًا يلف الـ JSON في code fence — بنشيل اللف ون parse
    t = (text or "").strip()
    fence = chr(96) * 3  # علامة الـ code fence من غير كتابتها حرفيًا
    if t.startswith(fence):
        t = t[len(fence):].lstrip()
        if t.lower().startswith("json"):
            t = t[4:].lstrip()
    if t.endswith(fence):
        t = t[:-len(fence)].rstrip()
    start, end = t.find("{"), t.rfind("}")
    if start >= 0 and end > start:
        t = t[start:end + 1]
    return json.loads(t)


def ask_gemini_json(prompt: str, image: Image.Image | None = None) -> dict:
    contents: list[Any] = [prompt]
    if image is not None:
        contents.append(image)
    resp = gemini.models.generate_content(
        model=MODEL,
        contents=contents,
        config=types.GenerateContentConfig(
            response_mime_type="application/json",
            temperature=0.1,
        ),
    )
    return clean_json(resp.text)


def ask_gemini_text(prompt: str) -> str:
    resp = gemini.models.generate_content(
        model=MODEL,
        contents=[prompt],
        config=types.GenerateContentConfig(temperature=0.4),
    )
    return (resp.text or "").strip()


def safe_category(value: Any, default: str = "other") -> str:
    v = str(value or "").strip().lower()
    return v if v in CATEGORIES else default


def update_card_balance(card_id: str, tx_type: str, amount: float) -> None:
    """يحدّث رصيد البطاقة بعد معاملة مرتبطة بيها: + للمبالغ الواردة، − للصرف.
    الفشل هنا مش بيوقف حفظ المعاملة أبدًا (try/except وخلاص) —
    مثلاً لو عمود balance لسه متنفذش في قاعدة البيانات."""
    try:
        cur = (sb.table("cards").select("balance").eq("id", card_id)
               .limit(1).execute().data or [])
        if not cur:
            return
        new_balance = float(cur[0].get("balance") or 0) + (
            amount if tx_type == "income" else -amount)
        sb.table("cards").update({"balance": new_balance}).eq("id", card_id).execute()
    except Exception:
        pass


def get_card_label(card_id: str | None) -> tuple[str | None, str | None]:
    """بيرجع (nickname, last4) للبطاقة، أو (None, None). مش بيرمي استثناء أبدًا."""
    if not card_id:
        return None, None
    try:
        rows = (sb.table("cards").select("nickname,bank,last4")
                .eq("id", card_id).limit(1).execute().data or [])
        if not rows:
            return None, None
        c = rows[0]
        nick = (c.get("nickname") or
                f"{c.get('bank') or ''} ••{c.get('last4') or ''}".strip() or None)
        return nick, c.get("last4")
    except Exception:
        return None, None


def save_transaction(user_id: str, data: dict) -> dict:
    row = {
        "user_id": user_id,
        "type": data.get("type", "expense"),
        "amount": float(data["amount"]),
        "currency": data.get("currency") or "EGP",
        "merchant": data.get("merchant"),
        "category": safe_category(data.get("category")),
        "source": data.get("source", "manual"),
        "source_ref": data.get("source_ref"),
        "raw_text": data.get("raw_text"),
        "note": data.get("note"),
        "occurred_at": data.get("occurred_at") or datetime.now(timezone.utc).isoformat(),
    }
    # ربط اختياري بالبطاقة — لو مفيش card_id صالح، المعاملة بتتحفظ من غيره
    if data.get("card_id"):
        row["card_id"] = data["card_id"]
    res = sb.table("transactions").insert(row).execute()
    tx = res.data[0]
    # تحديث رصيد البطاقة المرتبطة (لو فيه) — الفشل هنا مش بيوقف الحفظ
    if data.get("card_id"):
        update_card_balance(str(data["card_id"]), row["type"], float(row["amount"]))
    return tx


# ---------- بطاقاتي: مطابقة رسالة البنك ببطاقة المستخدم ----------
# أسماء البنوك/المحافظ زي ما بتتكتب في رسايل الـ SMS (عربي وإنجليزي)
_BANK_ALIASES: dict[str, list[str]] = {
    "الأهلي": ["الأهلي", "nbe", "national bank of egypt", "البنك الأهلي المصري"],
    "مصر": ["بنك مصر", "banque misr"],  # من غير كلمة "مصر" لوحدها — بتتطابق بالغلط مع "المصري" في أسماء بنوك تانية
    "CIB": ["cib", "البنك التجاري الدولي", "التجاري الدولي"],
    "QNB": ["qnb", "بنك قطر الوطني", "قطر الوطني"],
    "فودافون كاش": ["فودافون", "vodafone", "vf-cash", "vf cash", "vodafone cash"],
    "اتصالات كاش": ["اتصالات", "etisalat", "etisalat cash"],
    "أورنج كاش": ["أورنج", "orange", "orange cash", "اورانج"],
    "ميزة": ["ميزة", "meeza"],
}


def find_card_id(user_id: str, *texts: str | None) -> str | None:
    """بيرجع id أول بطاقة للمستخدم اسم بنكها باين في نص الرسالة.
    لو مفيش مطابقة أو حصل أي خطأ، بيرجع None — والحفظ عمره ما يفشل بسببه."""
    try:
        haystack = " ".join(t for t in texts if t).lower()
        if not haystack:
            return None
        cards = (sb.table("cards").select("id,bank")
                 .eq("user_id", user_id).limit(50).execute().data or [])
        for card in cards:
            bank = str(card.get("bank") or "")
            aliases = _BANK_ALIASES.get(bank, [bank])
            for alias in aliases:
                if alias and alias.lower() in haystack:
                    return str(card["id"])
    except Exception:
        return None
    return None
# ---------- 1) تحليل رسائل البنوك والمحافظ ----------
class SmsIn(BaseModel):
    user_id: str
    text: str = Field(min_length=3, description="نص رسالة البنك / InstaPay / المحفظة")
    sender: Optional[str] = None  # مثال: NBE, CIB, InstaPay, VF-Cash


SMS_PROMPT = """انت محلل رسائل بنكية مصرية. حلل الرسالة دي وارجع JSON بس:
{{
  "is_financial": true,
  "type": "expense أو income",
  "amount": 0.0,
  "currency": "EGP",
  "merchant": "الجهة أو اسم المستلم أو null",
  "category": "واحدة من: {cats}",
  "source_ref": "اسم البنك أو الخدمة: الأهلي أو مصر أو CIB أو QNB أو InstaPay أو Vodafone Cash أو Etisalat Cash أو غيره",
  "occurred_at": "ISO datetime لو موجود في الرسالة وإلا null"
}}
قواعد: سحب/خصم/شراء/دفع/تحويل صادر = expense. إيداع/راتب/تحويل وارد/استرداد = income.
لو الرسالة مش مالية خالص ارجع {{"is_financial": false}}.
الرسالة:
\"\"\"{text}\"\"\"
"""


def _analyze_sms_core(user_id: str, text: str, sender: Optional[str] = None) -> dict:
    """المنطق المشترك بين /analyze-sms و /parse-sms: تحليل Gemini + الحفظ + ربط البطاقة.
    بيرجع {"parsed", "saved", "transaction", "card_nickname", "card_last4"}.
    خطأ Gemini بيطلع HTTPException 502 زي ما كان في /analyze-sms."""
    try:
        data = ask_gemini_json(SMS_PROMPT.format(cats=", ".join(CATEGORIES), text=text))
    except Exception as e:
        raise HTTPException(502, f"Gemini error: {e}") from e

    if not data.get("is_financial") or not data.get("amount"):
        return {"parsed": data, "saved": False, "transaction": None,
                "card_nickname": None, "card_last4": None}

    data.update({"source": "sms", "raw_text": text,
                 "source_ref": data.get("source_ref") or sender})
    if data.get("type") == "income":
        data["category"] = "income"
    # ربط المعاملة ببطاقة المستخدم لو اسم البنك/المحفظة باين في الرسالة
    card_id = find_card_id(user_id, data.get("source_ref"), sender, text)
    data["card_id"] = card_id
    tx = save_transaction(user_id, data)
    nickname, last4 = get_card_label(card_id)
    return {"parsed": data, "saved": True, "transaction": tx,
            "card_nickname": nickname, "card_last4": last4}


@app.post("/analyze-sms")
def analyze_sms(body: SmsIn):
    res = _analyze_sms_core(body.user_id, body.text, body.sender)
    if not res["saved"]:
        return {"saved": False, "reason": "not_financial", "parsed": res["parsed"]}
    return {"saved": True, "transaction": res["transaction"]}


# ---------- 2) تحليل الفواتير بالكاميرا ----------
RECEIPT_PROMPT = """انت قارئ فواتير مصري (عربي وإنجليزي). حلل صورة الفاتورة وارجع JSON بس:
{{
  "merchant": "اسم المحل أو null",
  "occurred_at": "ISO datetime لو مطبوع وإلا null",
  "currency": "EGP",
  "total": 0.0,
  "items": [
    {{"name": "اسم الصنف", "quantity": 1, "unit_price": 0.0,
      "total_price": 0.0, "category": "food"}}
  ]
}}
قواعد: total_price = quantity × unit_price لو مش مطبوع.
صنّف كل صنف لوحده من: food, bills, shopping, health, other.
لو فيه ضريبة أو خدمة، متضيفهاش كصنف — الإجمالي النهائي هو حقل total.
"""


async def _analyze_receipt_core(user_id: str, raw: bytes) -> dict:
    """المنطق المشترك بين /analyze-receipt و /scan-receipt.
    بيرجع {"transaction", "items", "parsed"} حيث parsed بصيغة الباك إند البسيط."""
    if len(raw) > 8 * 1024 * 1024:
        raise HTTPException(413, "الصورة أكبر من 8 ميجا")
    try:
        image = Image.open(BytesIO(raw)).convert("RGB")
        image.thumbnail((1600, 1600))
    except Exception as e:
        raise HTTPException(400, "ملف الصورة غير صالح") from e

    try:
        data = ask_gemini_json(RECEIPT_PROMPT, image=image)
    except Exception as e:
        raise HTTPException(502, f"Gemini error: {e}") from e

    items = data.get("items") or []
    total = float(data.get("total") or sum(float(i.get("total_price") or 0) for i in items))
    if total <= 0:
        raise HTTPException(422, "معرفتش أقرأ إجمالي الفاتورة")

    tx = save_transaction(user_id, {
        "type": "expense", "amount": total, "merchant": data.get("merchant"),
        "category": "food", "source": "receipt",
        "occurred_at": data.get("occurred_at"),
        "note": f"فاتورة {data.get('merchant') or ''}".strip(),
    })
    rows = [{
        "transaction_id": tx["id"], "user_id": user_id,
        "name": str(i.get("name") or "صنف"),
        "quantity": float(i.get("quantity") or 1),
        "unit_price": float(i.get("unit_price") or i.get("total_price") or 0),
        "total_price": float(i.get("total_price") or 0),
        "category": safe_category(i.get("category"), "food"),
    } for i in items]
    if rows:
        sb.table("receipt_items").insert(rows).execute()
    parsed = {"store": data.get("merchant"), "total": total, "items": items}
    return {"transaction": tx, "items": rows, "parsed": parsed}


@app.post("/analyze-receipt")
async def analyze_receipt(user_id: str = Form(...), file: UploadFile = File(...)):
    raw = await file.read()
    res = await _analyze_receipt_core(user_id, raw)
    return {"saved": True, "transaction": res["transaction"], "items": res["items"]}


# ---------- 3) المستشار المالي بالعامية المصرية ----------
class ChatIn(BaseModel):
    user_id: str
    message: str = Field(min_length=1)


def month_bounds(now: datetime | None = None):
    now = now or datetime.now(timezone.utc)
    start = now.replace(day=1, hour=0, minute=0, second=0, microsecond=0)
    nxt = (start.replace(year=start.year + 1, month=1) if start.month == 12
           else start.replace(month=start.month + 1))
    return start, nxt, now


def load_context(user_id: str) -> dict:
    start, nxt, now = month_bounds()
    txs = (sb.table("transactions").select("type,amount,category,merchant,occurred_at,card_id")
           .eq("user_id", user_id)
           .gte("occurred_at", start.isoformat()).lt("occurred_at", nxt.isoformat())
           .order("occurred_at", desc=True).limit(300).execute().data or [])
    # اسم البطاقة لكل معاملة (لل عرض في «آخر المعاملات»)
    try:
        cards = (sb.table("cards").select("id,nickname,bank,last4")
                 .eq("user_id", user_id).execute().data or [])
        nick = {str(c["id"]): (c.get("nickname") or
                               f"{c.get('bank') or ''} ••{c.get('last4') or ''}".strip())
                for c in cards}
        for t in txs:
            if t.get("card_id") and str(t["card_id"]) in nick:
                t["card_nickname"] = nick[str(t["card_id"])]
    except Exception:
        pass
    budget = (sb.table("budgets").select("*").eq("user_id", user_id)
              .eq("month", start.date().isoformat()).limit(1).execute().data or [])
    spent = sum(float(t["amount"]) for t in txs if t["type"] == "expense")
    income = sum(float(t["amount"]) for t in txs if t["type"] == "income")
    by_cat: dict[str, float] = {}
    for t in txs:
        if t["type"] == "expense":
            by_cat[t["category"]] = by_cat.get(t["category"], 0) + float(t["amount"])
    limit = float(budget[0]["total_limit"]) if budget else None
    days_passed = max(now.day, 1)
    days_in_month = (nxt - start).days
    burn = spent / days_passed if days_passed else 0
    allowed = (limit / days_in_month) if limit else None
    return {
        "spent": round(spent, 2), "income": round(income, 2),
        "budget_limit": limit, "remaining": (round(limit - spent, 2) if limit else None),
        "by_category": dict(sorted(by_cat.items(), key=lambda x: -x[1])),
        "burn_rate_per_day": round(burn, 2), "allowed_per_day": (round(allowed, 2) if allowed else None),
        "over_burn_rate": bool(allowed and burn > allowed),
        "recent": txs[:15], "days_passed": days_passed, "days_in_month": days_in_month,
    }


@app.get("/dashboard/{user_id}")
def dashboard(user_id: str):
    """ملخص جاهز لشاشة الـ Dashboard + تنبيه الـ Burn-Rate."""
    return load_context(user_id)


def _coach_core(user_id: str, message: str) -> dict:
    """المنطق المشترك بين /chat و /ai-coach: المستشار بالعامية من بيانات الشهر الحقيقية."""
    ctx = load_context(user_id)
    prompt = f"""انت مستشار مالي مصري ودود، بتتكلم عامية مصرية بسيطة ومحترمة.
رد على سؤال المستخدم بناءً على بياناته الحقيقية الشهر ده بس، ومتخترعش أرقام بره البيانات.
لو معدل الصرف (burn rate) أعلى من المسموح، نبّهه بلطف واقترح خطوة عملية واحدة أو اتنين.
خلي الرد قصير (3 لـ 6 جمل)، واستخدم جنيه / ج.م للأرقام.

بيانات الشهر الحالي:
{json.dumps(ctx, ensure_ascii=False, default=str)}

سؤال المستخدم: {message}
"""
    try:
        reply = ask_gemini_text(prompt)
    except Exception as e:
        raise HTTPException(502, f"Gemini error: {e}") from e
    return {"reply": reply, "context": ctx}


@app.post("/chat")
def chat(body: ChatIn):
    return _coach_core(body.user_id, body.message)


# ---------- 4) بطاقاتي ----------
class CardIn(BaseModel):
    user_id: str
    bank: str = Field(min_length=1, description="اسم البنك أو المحفظة")
    card_type: str = "debit"  # debit | credit | meezah | wallet
    last4: Optional[str] = None
    nickname: Optional[str] = None


@app.post("/cards")
def create_card(body: CardIn):
    if body.card_type not in ("debit", "credit", "meezah", "wallet"):
        raise HTTPException(400, "نوع البطاقة لازم يكون debit أو credit أو meezah أو wallet")
    last4 = (body.last4 or "").strip()
    if last4 and (len(last4) != 4 or not last4.isdigit()):
        raise HTTPException(400, "آخر 4 أرقام لازم تكون 4 أرقام بالظبط")
    try:
        res = sb.table("cards").insert({
            "user_id": body.user_id, "bank": body.bank.strip(),
            "card_type": body.card_type,
            "last4": last4 or None,
            "nickname": (body.nickname or "").strip() or None,
        }).execute()
        return {"card": res.data[0]}
    except Exception as e:
        raise HTTPException(500, f"مقدرتش أحفظ البطاقة: {e}") from e


@app.get("/cards/{user_id}")
def list_cards(user_id: str):
    try:
        res = (sb.table("cards").select("*").eq("user_id", user_id)
               .order("created_at", desc=True).execute())
        return {"cards": res.data or []}
    except Exception as e:
        raise HTTPException(500, f"مقدرتش أجيب البطاقات: {e}") from e


@app.delete("/cards/{card_id}")
def delete_card(card_id: str):
    try:
        sb.table("cards").delete().eq("id", card_id).execute()
        return {"deleted": True}
    except Exception as e:
        raise HTTPException(500, f"مقدرتش أمسح البطاقة: {e}") from e


# ---------- 5) تسجيل تحويل / سحب يدوي ----------
class ManualTxIn(BaseModel):
    user_id: str
    kind: str = Field(description="transfer = تحويل، withdrawal = سحب")
    amount: float = Field(gt=0)
    merchant: Optional[str] = None  # اسم المستلم / مكان السحب
    card_id: Optional[str] = None
    note: Optional[str] = None


@app.post("/manual-transaction")
def manual_transaction(body: ManualTxIn):
    if body.kind not in ("transfer", "withdrawal"):
        raise HTTPException(400, "kind لازم يكون transfer أو withdrawal")
    label = "تحويل" if body.kind == "transfer" else "سحب"
    try:
        tx = save_transaction(body.user_id, {
            "type": "expense",
            "amount": body.amount,
            "merchant": (body.merchant or "").strip() or label,
            "category": "transfer" if body.kind == "transfer" else "other",
            "source": "manual",
            "source_ref": label,
            "card_id": body.card_id,
            "note": body.note,
        })
        return {"saved": True, "transaction": tx}
    except Exception as e:
        raise HTTPException(500, f"مقدرتش أسجّل العملية: {e}") from e


# ---------- 6) مساعد التسوّق: دوّر على أحسن سعر ----------
class ShopSearchIn(BaseModel):
    user_id: Optional[str] = None
    query: str = Field(min_length=2, description="الحاجة اللي عايز تشتريها، مثال: تلاجة")
    city: str = "القاهرة"
    max_budget: Optional[float] = Field(default=None, gt=0)


SHOP_PROMPT = """انت مساعد تسوّق مصري. المستخدم عايز يشتري: "{query}" في {city}.
{budget_line}
دوّر على الإنترنت عن عروض حقيقية في مصر (جوميا، أمازون مصر، نون، كارفور مصر، بي تك، راية، دريم 2000، محلات معروفة في {city}).
رجّع JSON بس بالشكل ده:
{{
  "offers": [
    {{"store": "اسم المتجر", "product_name": "اسم المنتج", "price_egp": 0, "area": "المنطقة/الفرع", "notes": "ملحوظة قصيرة"}}
  ],
  "best_deal_summary": "جملة أو اتنين بالعامية المصرية: أرخص عرض فين، وهل فيه عرض يستاهل، ونصيحة قبل الشراء"
}}
قواعد: هات 3 لـ 6 عروض بأسعار تقريبية بالجنيه المصري. متخترعش روابط — حقل الـ URL هنضيفه احنا من نتايج البحث بس.
لو مفيش نتايج كفاية، رجّع عروض من معرفتك واكتب في notes إن السعر تقريبي ولازم يتأكد منه.
"""


def _grounding_urls(resp: Any) -> list[dict]:
    """روابط حقيقية من Google Search grounding — بس دي اللي مسموح نعرضها."""
    out: list[dict] = []
    try:
        cand = (resp.candidates or [None])[0]
        meta = getattr(cand, "grounding_metadata", None) if cand else None
        chunks = getattr(meta, "grounding_chunks", None) or []
        for ch in chunks:
            web = getattr(ch, "web", None)
            if web and getattr(web, "uri", None):
                out.append({"title": getattr(web, "title", "") or "",
                            "uri": web.uri})
    except Exception:
        return []
    return out


def _shop_search_core(query: str, city: str, max_budget: Optional[float]) -> dict:
    """المنطق المشترك بين /shop-search و /find-deal: بحث Gemini (grounding لو متاح) + تجهيز العروض."""
    budget_line = (f"الميزانية القصوى: {max_budget:g} جنيه — اعرض بس اللي تحتها."
                   if max_budget else "مفيش ميزانية محددة — اعرض كل الأسعار.")
    prompt = SHOP_PROMPT.format(query=query, city=city, budget_line=budget_line)
    grounded = False
    sources: list[dict] = []
    try:
        # محاولة 1: بحث حقيقي بـ Google Search grounding (google-genai 1.x)
        resp = gemini.models.generate_content(
            model=MODEL,
            contents=[prompt],
            config=types.GenerateContentConfig(
                tools=[types.Tool(google_search=types.GoogleSearch())],
                temperature=0.2,
            ),
        )
        sources = _grounding_urls(resp)
        data = clean_json(resp.text or "")
        grounded = True
    except Exception:
        # محاولة 2: من غير grounding — أسعار تقريبية من معرفة الموديل
        try:
            data = ask_gemini_json(prompt)
        except Exception as e:
            raise HTTPException(502, f"Gemini error: {e}") from e

    offers = data.get("offers") or []
    # نضيف URL بس لو جاي من نتايج البحث الحقيقية — غير كده اسم المتجر والمنطقة بس
    for offer in offers:
        offer["url_or_place"] = f"{offer.get('store', '')} — {offer.get('area', '')}".strip(" —")
        store = str(offer.get("store") or "").strip().lower().replace(" ", "")
        for src in sources:
            title = str(src.get("title") or "").lower().replace(" ", "")
            uri = str(src.get("uri") or "")
            if store and (store in title or store in uri.lower().replace(" ", "")):
                offer["url_or_place"] = uri
                break
    offers = [o for o in offers if float(o.get("price_egp") or 0) > 0]
    offers.sort(key=lambda o: float(o.get("price_egp") or 0))
    if max_budget:
        offers = [o for o in offers if float(o.get("price_egp") or 0) <= max_budget]
    cheapest = offers[0] if offers else None
    return {
        "query": query,
        "city": city,
        "max_budget": max_budget,
        "offers": offers,
        "cheapest_offer": cheapest,
        "best_deal_summary": data.get("best_deal_summary") or "",
        "grounded": grounded,
        "sources": sources,
        "prices_approximate": True,
        "disclaimer": ("الأسعار دي تقريبية وممكن تتغير — اتأكد من السعر والتوفر "
                       "في المتجر نفسه قبل ما تشتري."),
        "searched_at": datetime.now(timezone.utc).isoformat(),
    }


@app.post("/shop-search")
def shop_search(body: ShopSearchIn):
    return _shop_search_core(body.query, body.city, body.max_budget)


# ---------- 7) أهداف التحويش ----------
class GoalIn(BaseModel):
    user_id: str
    title: str = Field(min_length=1, description="اسم الحاجة اللي بتحوّش لها")
    target_amount: float = Field(gt=0)
    deadline: Optional[str] = None  # YYYY-MM-DD


class GoalAddIn(BaseModel):
    amount: float = Field(gt=0)


@app.post("/goals")
def create_goal(body: GoalIn):
    try:
        res = sb.table("savings_goals").insert({
            "user_id": body.user_id, "title": body.title.strip(),
            "target_amount": body.target_amount, "saved_amount": 0,
            "deadline": body.deadline,
        }).execute()
        return {"goal": res.data[0]}
    except Exception as e:
        raise HTTPException(500, f"مقدرتش أحفظ الهدف: {e}") from e


@app.get("/goals/{user_id}")
def list_goals(user_id: str):
    try:
        res = (sb.table("savings_goals").select("*").eq("user_id", user_id)
               .order("created_at", desc=True).execute())
        return {"goals": res.data or []}
    except Exception as e:
        raise HTTPException(500, f"مقدرتش أجيب الأهداف: {e}") from e


@app.post("/goals/{goal_id}/add")
def add_to_goal(goal_id: str, body: GoalAddIn):
    try:
        cur = (sb.table("savings_goals").select("saved_amount")
               .eq("id", goal_id).limit(1).execute().data or [])
        if not cur:
            raise HTTPException(404, "الهدف مش موجود")
        new_saved = float(cur[0]["saved_amount"] or 0) + body.amount
        res = (sb.table("savings_goals").update({"saved_amount": new_saved})
               .eq("id", goal_id).execute())
        return {"goal": res.data[0]}
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(500, f"مقدرتش أضيف المبلغ: {e}") from e


@app.delete("/goals/{goal_id}")
def delete_goal(goal_id: str):
    try:
        sb.table("savings_goals").delete().eq("id", goal_id).execute()
        return {"deleted": True}
    except Exception as e:
        raise HTTPException(500, f"مقدرتش أمسح الهدف: {e}") from e


# ---------- 8) دمج الباك إند البسيط: ملخص + محفظة + واجهة ويب مدمجة ----------
# نفس وظايف النسخة البسيطة، بس على جداول Money Radar الحالية
# (cards بدل wallets_cards، و savings_goals بدل saving_goals،
#  و transactions.type بدل direction). مفيش جداول جديدة هنا،
# والـ UID الوهمي 11111111-... مش مستخدم — الافتراضي هو DEMO_USER_ID.


class AddWalletIn(BaseModel):
    name: str = Field(min_length=1, description="اسم الكارت / المحفظة")
    last4: str = Field(min_length=4, max_length=4, description="آخر 4 أرقام")
    balance: float = Field(default=0, ge=0)
    user_id: Optional[str] = None


@app.post("/add-wallet")
def add_wallet(body: AddWalletIn):
    """إضافة كارت/محفظة برصيد — نسخة الباك إند البسيط، على جدول cards."""
    last4 = (body.last4 or "").strip()
    if len(last4) != 4 or not last4.isdigit():
        raise HTTPException(400, "آخر 4 أرقام لازم تكون 4 أرقام بالظبط")
    try:
        res = sb.table("cards").insert({
            "user_id": body.user_id or DEMO_USER_ID,
            "bank": body.name.strip(),
            "card_type": "debit", "last4": last4,
            "nickname": body.name.strip(), "balance": body.balance,
        }).execute()
        return {"ok": True, "card": res.data[0]}
    except Exception as e:
        raise HTTPException(500, f"مقدرتش أحفظ الكارت: {e}") from e


def _summary_core(user_id: str) -> dict:
    """ملخص الرصيد + الصرف الشهري + معدل الحرق — نفس حسابات الباك إند البسيط."""
    try:
        rows = (sb.table("cards").select("balance").eq("user_id", user_id)
                .execute().data or [])
        balance = sum(float(r.get("balance") or 0) for r in rows)
    except Exception:
        balance = 0.0  # لو عمود balance لسه متنفذش في قاعدة البيانات
    start, _nxt, now = month_bounds()
    spent_rows = (sb.table("transactions").select("amount").eq("user_id", user_id)
                  .eq("type", "expense").gte("created_at", start.isoformat())
                  .execute().data or [])
    spent = sum(float(r.get("amount") or 0) for r in spent_rows)
    day = max(now.day, 1)
    safe = balance / max(30 - day, 1)
    burn = spent / day
    return {"balance": round(balance, 2), "spent": round(spent, 2),
            "burn": round(burn, 1), "safe": round(safe, 1), "alert": burn > safe}


@app.get("/summary")
def summary(user_id: Optional[str] = None):
    return _summary_core(user_id or DEMO_USER_ID)



@app.get("/recent")
def recent(user_id: Optional[str] = None, limit: int = 5):
    """آخر معاملات الشهر + أعلى فئات الصرف — لواجهة الرادار في GET /."""
    user_id = user_id or DEMO_USER_ID
    limit = max(1, min(limit, 15))
    ctx = load_context(user_id)
    txs = [{
        "merchant": t.get("merchant"),
        "amount": t.get("amount"),
        "type": t.get("type"),
        "category": t.get("category"),
        "created_at": t.get("occurred_at"),
        "card_nickname": t.get("card_nickname"),
    } for t in ctx["recent"][:limit]]
    top = [{"category": k, "total": round(v, 2)}
           for k, v in list(ctx["by_category"].items())[:5]]
    return {"transactions": txs, "top_categories": top}


class ParseSmsIn(BaseModel):
    text: str = Field(min_length=3)
    user_id: Optional[str] = None


@app.post("/parse-sms")
def parse_sms(body: ParseSmsIn):
    """نفس تحليل /analyze-sms، بس بصيغة الرد البسيطة {ok, parsed, wallet}."""
    res = _analyze_sms_core(body.user_id or DEMO_USER_ID, body.text)
    if not res["saved"]:
        return {"ok": False}
    parsed = res["parsed"]
    return {"ok": True,
            "parsed": {
                "amount": parsed.get("amount"),
                "direction": "credit" if parsed.get("type") == "income" else "debit",
                "merchant": parsed.get("merchant"),
                "category": parsed.get("category"),
                "last4": res["card_last4"],
            },
            "wallet": res["card_nickname"]}


@app.post("/scan-receipt")
async def scan_receipt(user_id: Optional[str] = Form(None),
                       image: UploadFile = File(...)):
    """نفس تحليل /analyze-receipt، بس بصيغة الرد البسيطة {store, total, items}.
    ملحوظة: اسم حقل الصورة هنا `image` عشان واجهة الويب المدمجة بتبعتها كده."""
    raw = await image.read()
    res = await _analyze_receipt_core(user_id or DEMO_USER_ID, raw)
    return res["parsed"]


class FindDealIn(BaseModel):
    query: str = Field(min_length=2)
    lat: Optional[float] = None
    lng: Optional[float] = None
    user_id: Optional[str] = None


@app.post("/find-deal")
def find_deal(body: FindDealIn):
    """نفس بحث /shop-search، بس بصيغة الرد البسيطة
    {product, best_price, store, address, fits_budget, advice}.
    الموقع (lat/lng) بيتترجم لمدينة القاهرة، والميزانية من رصيد /summary."""
    user_id = body.user_id or DEMO_USER_ID
    balance = _summary_core(user_id)["balance"]
    res = _shop_search_core(body.query, "القاهرة",
                            balance if balance and balance > 0 else None)
    cheapest = res.get("cheapest_offer")
    if not cheapest:
        return {"product": body.query, "best_price": None, "store": None,
                "address": None, "fits_budget": False,
                "advice": "ملقيتش عروض دلوقتي — جرّب تاني بعد شوية أو غيّر الكلمة اللي بتدوّر بيها."}
    price = float(cheapest.get("price_egp") or 0)
    return {"product": cheapest.get("product_name") or body.query,
            "best_price": price,
            "store": cheapest.get("store"),
            "address": cheapest.get("area") or cheapest.get("url_or_place"),
            "fits_budget": bool(balance and balance > 0 and price <= balance),
            "advice": res.get("best_deal_summary") or ""}


class AiCoachIn(BaseModel):
    text: str = Field(min_length=1)
    user_id: Optional[str] = None


@app.post("/ai-coach")
def ai_coach(body: AiCoachIn):
    """نفس المستشار /chat، بس بصيغة الرد البسيطة {reply}."""
    return {"reply": _coach_core(body.user_id or DEMO_USER_ID, body.text)["reply"]}


# واجهة الويب المدمجة — تصميم «الرادار» الغامق (زي الصورة اللي بعتها ثروت):
# عدّاد رادار دائري أخضر + تحذير + أعلى المصروفات + آخر المعاملات، وبتنده
# على /summary و /recent و /add-wallet. التبويبات التانية (رسائل / أرخص / مدرب)
# زي ما هي من الباك إند البسيط، وبتنده على /parse-sms و /scan-receipt
# و /find-deal و /ai-coach اللي فوق.
HTML_UI = """<!doctype html><html dir=rtl lang=ar><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1">
<title>Money Radar</title>
<style>
*{box-sizing:border-box;margin:0;padding:0}
body{margin:0 auto;max-width:480px;background:#0A0F1E;color:#fff;font-family:Tahoma,system-ui,sans-serif;padding-bottom:96px;min-height:100vh}
.topbar{display:flex;justify-content:space-between;align-items:center;padding:18px 20px 4px}
.topbar h1{font-size:22px;font-weight:800}
.topicons{display:flex;gap:14px;align-items:center;color:#CBD5E1;font-size:20px}
.avatar{width:30px;height:30px;border-radius:50%;background:linear-gradient(135deg,#2563EB,#7C3AED);display:grid;place-items:center;font-size:15px;font-weight:800;color:#fff}
.gauge-wrap{position:relative;width:260px;height:260px;margin:10px auto 4px}
.gauge-wrap svg{width:100%;height:100%;display:block}
.gauge-center{position:absolute;inset:0;display:flex;flex-direction:column;justify-content:center;align-items:center;text-align:center;pointer-events:none}
.gauge-center .bal{font-size:34px;font-weight:800;direction:ltr}
.gauge-center .tot{font-size:13px;color:#9AA5B1;margin-top:2px;direction:ltr}
.gauge-center .lbl{font-size:12px;color:#9AA5B1;margin-top:6px}
.pill{margin:10px 20px 4px;border:1px solid #00E599;color:#00E599;border-radius:999px;padding:10px 14px;text-align:center;font-size:13px;font-weight:700}
.pill.alert{border-color:#FF5C7A;color:#FF8FA3}
.sec{padding:16px 20px 0}
.sec-head{display:flex;justify-content:space-between;align-items:baseline;margin-bottom:10px}
.sec-head .en{font-size:12px;color:#7C8AA0;letter-spacing:.4px}
.sec-head .ar{font-size:15px;font-weight:800}
.row{display:flex;align-items:center;gap:12px;padding:10px 0;border-bottom:1px solid #16213A}
.row:last-child{border-bottom:0}
.ic{width:42px;height:42px;min-width:42px;border-radius:12px;display:grid;place-items:center;font-size:20px}
.ic.insta{background:#00E599;color:#06281C;font-size:11px;font-weight:800;line-height:1.1;text-align:center;border-radius:10px}
.row .mid{flex:1;min-width:0}
.row .nm{font-size:14px;font-weight:700;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.row .dt{font-size:12px;color:#9AA5B1;margin-top:2px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.row .amt{font-size:14px;font-weight:800;direction:ltr;white-space:nowrap}
.amt.in{color:#00E599}.amt.out{color:#FF5C7A}
.bar{height:6px;background:#1E2A45;border-radius:6px;margin-top:6px;overflow:hidden}
.bar i{display:block;height:100%;border-radius:6px}
.empty{color:#9AA5B1;font-size:13px;text-align:center;padding:14px 0}
.err{color:#FF8FA3;font-size:13px;text-align:center;padding:14px 20px}
.c{background:#151C2C;border:1px solid #232c42;border-radius:16px;padding:14px;margin:12px 20px}
button{background:#00E599;border:0;border-radius:10px;padding:10px;font-weight:700;width:100%;margin-top:6px;color:#06281C;font-size:15px;cursor:pointer}
input,textarea{width:100%;box-sizing:border-box;background:#0B0F19;color:#fff;border:1px solid #232c42;border-radius:10px;padding:8px;margin:4px 0;font-family:inherit}
nav{position:fixed;bottom:0;left:50%;transform:translateX(-50%);width:100%;max-width:480px;background:#111A2E;border-top:1px solid #1E2A45;display:flex;justify-content:space-around;align-items:flex-end;padding:10px 8px 14px;z-index:10}
nav .ni{flex:1;text-align:center;color:#7C8AA0;font-size:11px;cursor:pointer;background:none;border:0;padding:0}
nav .ni.on{color:#00E599}
nav .ni svg{display:block;margin:0 auto 3px}
.scan-btn{width:56px;height:56px;border-radius:50%;background:#00E599;border:0;margin-top:-28px;display:grid;place-items:center;box-shadow:0 4px 16px rgba(0,229,153,.45);cursor:pointer}
.s{display:none}.s.on{display:block}
pre{white-space:pre-wrap;color:#9fb0cc;font-size:13px}
h3{font-size:15px;margin:0 0 6px}
</style>
<div class="topbar"><h1>Money Radar</h1><div class="topicons"><span>🔔</span><span class="avatar">ث</span></div></div>

<div id="a" class="s on">
  <div class="gauge-wrap">
    <svg viewBox="0 0 200 200">
      <defs>
        <linearGradient id="sweep" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0%" stop-color="#00E599" stop-opacity=".55"/>
          <stop offset="100%" stop-color="#00E599" stop-opacity="0"/>
        </linearGradient>
        <filter id="glow" x="-40%" y="-40%" width="180%" height="180%">
          <feGaussianBlur stdDeviation="3" result="b"/>
          <feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge>
        </filter>
      </defs>
      <circle cx="100" cy="100" r="90" fill="none" stroke="#1C2942" stroke-width="1"/>
      <circle cx="100" cy="100" r="70" fill="none" stroke="#1C2942" stroke-width="1"/>
      <circle cx="100" cy="100" r="50" fill="none" stroke="#1C2942" stroke-width="1"/>
      <circle cx="100" cy="100" r="30" fill="none" stroke="#1C2942" stroke-width="1"/>
      <line x1="100" y1="10" x2="100" y2="190" stroke="#1C2942" stroke-width="1"/>
      <line x1="10" y1="100" x2="190" y2="100" stroke="#1C2942" stroke-width="1"/>
      <path d="M100,100 L100,10 A90,90 0 0 1 190,100 Z" fill="url(#sweep)"/>
      <circle id="arc" cx="100" cy="100" r="90" fill="none" stroke="#00E599" stroke-width="5" stroke-linecap="round" stroke-dasharray="0 565.5" transform="rotate(-90 100 100)" filter="url(#glow)"/>
    </svg>
    <div class="gauge-center"><div class="bal" id="bal">—</div><div class="tot" id="tot"></div><div class="lbl">الميزانية المتبقية</div></div>
  </div>
  <div class="pill" id="pill">جارِ تحميل الرادار…</div>
  <div class="err" id="homeErr" style="display:none"></div>

  <div class="sec">
    <div class="sec-head"><span class="ar">أعلى المصروفات</span><span class="en">Top Spending</span></div>
    <div id="topList"><div class="empty">جارِ التحميل…</div></div>
  </div>

  <div class="sec">
    <div class="sec-head"><span class="ar">العمليات الأخيرة</span><span class="en">Recent Transactions</span></div>
    <div id="txList"><div class="empty">جارِ التحميل…</div></div>
  </div>

  <div class="c"><b>إضافة كارت تجريبي</b><input id="wn" placeholder="اسم الكارت"><input id="wl" placeholder="آخر 4 أرقام"><input id="wb" placeholder="الرصيد" type="number"><button onclick="addW()">إضافة</button></div>
</div>

<div id="b" class="s"><div class="c"><b>تجربة رسالة</b><textarea id="sms" rows="3" placeholder="تم خصم 250 جنيه من كارت ***1234 لدى كارفور"></textarea><button onclick="P('/parse-sms',{text:sms.value})">تحليل</button></div>
<div class="c"><b>ماسح الفواتير</b><input id="img" type="file" accept="image/*" capture><button onclick="scan()">مسح</button></div><div class="c"><pre id="o1"></pre></div></div>
<div id="c" class="s"><div class="c"><b>الرادار الشرائي</b><input id="q" placeholder="أرخص مكان أجيب منه زيت وسكر"><button onclick="deal()">دور</button></div><div class="c"><pre id="o2"></pre></div></div>
<div id="d" class="s"><div class="c"><b>المدرب المالي</b><input id="ch" placeholder="اسأل..."><button onclick="coach()">إرسال</button></div><div class="c"><pre id="o3"></pre></div></div>

<nav>
  <button class="ni on" id="nav-a" onclick="go('a')"><svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M3 11l9-8 9 8v9a1 1 0 01-1 1h-5v-6h-6v6H4a1 1 0 01-1-1z"/></svg>الرئيسية</button>
  <button class="ni" id="nav-b" onclick="go('b')"><svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="4" width="18" height="14" rx="2"/><path d="M3 8h18M7 12h4"/></svg>رسائل</button>
  <button class="scan-btn" onclick="goScan()" aria-label="مسح"><svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="#06281C" stroke-width="2.4"><path d="M3 7V5a2 2 0 012-2h2M17 3h2a2 2 0 012 2v2M21 17v2a2 2 0 01-2 2h-2M7 21H5a2 2 0 01-2-2v-2"/><circle cx="12" cy="12" r="3.2"/></svg></button>
  <button class="ni" id="nav-c" onclick="go('c')"><svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M6 7h12l1 13H5z"/><path d="M9 7a3 3 0 016 0"/></svg>أرخص</button>
  <button class="ni" id="nav-d" onclick="go('d')"><svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M21 12a8 8 0 01-8 8H4l2-3a8 8 0 1115-5z"/></svg>مدرب</button>
</nav>

<script>
const CAT={
 food:{ar:'الطعام',icon:'🍔',color:'#F59E0B'},
 transport:{ar:'المواصلات',icon:'🚗',color:'#3B82F6'},
 shopping:{ar:'تسوق',icon:'🛍️',color:'#A855F7'},
 bills:{ar:'فواتير',icon:'🧾',color:'#14B8A6'},
 health:{ar:'صحة',icon:'💊',color:'#F43F5E'},
 entertainment:{ar:'ترفيه',icon:'🎬',color:'#8B5CF6'},
 transfer:{ar:'تحويلات',icon:'↔️',color:'#22D3EE'},
 income:{ar:'دخل',icon:'💰',color:'#00E599'},
 other:{ar:'أخرى',icon:'🧾',color:'#94A3B8'}};
const catOf=c=>CAT[c]||{ar:c||'أخرى',icon:'🧾',color:'#94A3B8'};
const fmt=n=>Number(n||0).toLocaleString('en-US');
const esc=s=>String(s??'').replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;');
function go(i){document.querySelectorAll('.s').forEach(e=>e.classList.remove('on'));document.getElementById(i).classList.add('on');document.querySelectorAll('nav .ni').forEach(e=>e.classList.remove('on'));const n=document.getElementById('nav-'+i);if(n)n.classList.add('on');if(i=='a')load();}
function goScan(){go('b');setTimeout(()=>{const el=document.getElementById('img');if(el)el.scrollIntoView({behavior:'smooth',block:'center'});},80);}
const P=async(u,b,o='o1')=>{document.getElementById(o).textContent='...';const r=await fetch(u,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(b)});const j=await r.json();document.getElementById(o).textContent=JSON.stringify(j,null,1);return j};
async function load(){
  try{
    const [s,r]=await Promise.all([ (await fetch('/summary')).json(), (await fetch('/recent?limit=5')).json() ]);
    document.getElementById('homeErr').style.display='none';
    const total=(s.balance||0)+(s.spent||0);
    const pct=total>0?(s.balance/total):0;
    document.getElementById('arc').setAttribute('stroke-dasharray',(pct*565.5).toFixed(1)+' 565.5');
    document.getElementById('arc').setAttribute('stroke',s.alert?'#FF5C7A':'#00E599');
    document.getElementById('bal').textContent=fmt(s.balance)+' EGP';
    document.getElementById('tot').textContent='/ '+fmt(total)+' EGP';
    const pill=document.getElementById('pill');
    pill.classList.toggle('alert',!!s.alert);
    pill.textContent=s.alert?('⚠️ تحذير الرادار: مصاريفك أعلى من المعتاد — بتصرف '+s.burn+' جنيه يوميًا والآمن '+s.safe):('✓ ماشي تمام، المعدل الآمن '+s.safe+' جنيه يوميًا');
    const top=r.top_categories||[];
    const topEl=document.getElementById('topList');
    if(!top.length){topEl.innerHTML='<div class="empty">لسه مفيش مصروفات الشهر ده</div>';}
    else{const mx=Math.max(...top.map(t=>t.total));
      topEl.innerHTML=top.map(t=>{const c=catOf(t.category);const p=mx>0?(t.total/mx*100):0;
        return '<div class="row"><div class="ic" style="background:'+c.color+'22">'+c.icon+'</div><div class="mid"><div style="display:flex;justify-content:space-between"><span class="nm">'+esc(c.ar)+'</span><span class="amt">'+fmt(t.total)+' EGP</span></div><div class="bar"><i style="width:'+p.toFixed(0)+'%;background:'+c.color+'"></i></div></div></div>';}).join('');}
    const txs=r.transactions||[];
    const txEl=document.getElementById('txList');
    if(!txs.length){txEl.innerHTML='<div class="empty">لسه مفيش معاملات</div>';}
    else{txEl.innerHTML=txs.map(t=>{const c=catOf(t.category);const isIn=t.type==='income';
        const m=String(t.merchant||'');
        const icon=/instapay/i.test(m)?'<div class="ic insta">insta<br>Pay</div>':'<div class="ic" style="background:'+c.color+'22">'+c.icon+'</div>';
        const det=t.card_nickname?esc(t.card_nickname):esc(c.ar);
        return '<div class="row">'+icon+'<div class="mid"><div class="nm">'+esc(m||c.ar)+'</div><div class="dt">'+det+'</div></div><div class="amt '+(isIn?'in':'out')+'">'+(isIn?'+':'−')+fmt(t.amount)+' EGP</div></div>';}).join('');}
  }catch(e){
    document.getElementById('homeErr').style.display='block';
    document.getElementById('homeErr').textContent='مش قادر أوصل للسيرفر. اتأكد إن uvicorn شغّال وإن العنوان صح.';
    document.getElementById('pill').textContent='⚠️ مش قادر أوصل للسيرفر';
  }
}
async function addW(){await P('/add-wallet',{name:wn.value,last4:wl.value,balance:+wb.value},'msg');load()}
async function scan(){const f=new FormData();f.append('image',img.files[0]);o1.textContent='...';o1.textContent=JSON.stringify(await (await fetch('/scan-receipt',{method:'POST',body:f})).json(),null,1)}
function deal(){const go2=(la,ln)=>P('/find-deal',{query:q.value,lat:la,lng:ln},'o2');navigator.geolocation.getCurrentPosition(p=>go2(p.coords.latitude,p.coords.longitude),()=>go2(30.04,31.23))}
const coach=()=>P('/ai-coach',{text:ch.value},'o3');load();
</script></html>
"""


@app.get("/", response_class=HTMLResponse)
def home():
    """واجهة الويب المدمجة — افتح http://localhost:8000/ في المتصفح."""
    return HTML_UI
