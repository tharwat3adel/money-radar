# Money Radar — Backend

السيرفر بتاع تطبيق Money Radar: بيحلّل رسايل البنوك والفواتير بالذكاء الاصطناعي (Gemini) وبيحفظها في Supabase.

## التشغيل

```bash
cd backend
cp .env.example .env
# افتح .env وحط مفاتيحك الحقيقية (شوف تحت)
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

التوثيق التفاعلي: http://localhost:8000/docs

## المفاتيح (في ملف `.env`)

- `GEMINI_API_KEY` — من Google AI Studio: https://aistudio.google.com (دوس Get API Key)
- `SUPABASE_URL` — من مشروعك على supabase.com
- `SUPABASE_SERVICE_ROLE_KEY` — من نفس المشروع: Settings ← API
- `SUPABASE_JWT_SECRET` — اختياري في الـ MVP المحلي، وفعّله قبل أي نشر عام

⚠️ ملف `.env` فيه مفاتيح سرية — متشاركوش على GitHub أبدًا.

## الـ Endpoints

| Endpoint | الوصف |
|---|---|
| `GET /health` | فحص السيرفر |
| `POST /analyze-sms` | تحليل رسالة بنك / InstaPay / محفظة وتصنيفها |
| `POST /analyze-receipt` | تحليل صورة فاتورة (multipart: `file` + `user_id`) |
| `POST /chat` | المستشار المالي بالعامية (من بيانات الشهر الحقيقية) |
| `GET /dashboard/{user_id}` | ملخص الشهر + Burn-Rate |
| `POST /cards` ، `GET /cards/{user_id}` ، `DELETE /cards/{card_id}` | بطاقاتي |
| `POST /manual-transaction` | تسجيل تحويل / سحب يدوي |
| `POST /shop-search` | مساعد التسوّق — عروض وأسعار تقريبية |
| `POST /goals` ، `GET /goals/{user_id}` ، `POST /goals/{goal_id}/add` ، `DELETE /goals/{goal_id}` | أهداف التحويش |
| `GET /` | واجهة الويب المدمجة (الرادار / رسائل / أرخص / مدرب) — افتح http://localhost:8000/ |
| `GET /summary` | ملخص الرصيد + الصرف الشهري + معدل الحرق (نفس حسابات النسخة البسيطة) |
| `GET /recent` | آخر معاملات الشهر + أعلى فئات الصرف (لواجهة الرادار) |
| `POST /add-wallet` | إضافة كارت/محفظة برصيد (على جدول `cards`) |
| `POST /parse-sms` | نفس تحليل `/analyze-sms` بصيغة الرد البسيطة `{ok, parsed, wallet}` |
| `POST /scan-receipt` | نفس تحليل `/analyze-receipt` بصيغة الرد البسيطة `{store, total, items}` (حقل الصورة اسمه `image`) |
| `POST /find-deal` | نفس بحث `/shop-search` بصيغة الرد البسيطة `{product, best_price, store, address, fits_budget, advice}` |
| `POST /ai-coach` | نفس المستشار `/chat` بصيغة الرد البسيطة `{reply}` |

> **واجهة الويب المدمجة:** `GET /` بيعرض صفحة HTML بتصميم «الرادار» الغامق (عدّاد دائري أخضر + تحذير + أعلى المصروفات + آخر المعاملات، من `/summary` و `/recent`) و 4 تبويبات: الرادار، رسائل، أرخص، مدرب — بتنده على الـ endpoints البسيطة اللي فوق — جرّبها من المتصفح من غير تطبيق Flutter. `cards.balance` بيتحدّث أوتوماتيك مع كل معاملة مرتبطة ببطاقة (من `/analyze-sms` و `/parse-sms` و `/manual-transaction`) — لازم تشغّل `supabase/schema.sql` المحدّث مرة واحدة عشان عمود `balance` يتضاف.
