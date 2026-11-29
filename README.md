# Money Radar — تطبيق إدارة مصاريف بالذكاء الاصطناعي (السوق المصري)

> الاسم القديم: حصّالة AI

تطبيق موبايل بيقرأ رسايل البنوك والمحافظ أوتوماتيك، بيصوّر الفواتير ويحلّلها، وبيقدّم نصايح مالية بالعامية المصرية — مبنية على مصاريف المستخدم الحقيقية.

## الميزات الجديدة

### ١) اللغة — عربي / إنجليزي
- من أيقونة 🌐 في شريط الرئيسية: اختار **العربية** أو **English**.
- الاختيار بيتحفظ على الجهاز (`shared_preferences`) وبيتطبّق على كل الشاشات والتنقّل.
- الترجمات في `hassala_ai/lib/l10n/app_localizations.dart` — الشاشات الرئيسية والتنقّل مترجمة بالكامل، وباقي النصوص التفصيلية (مثل تنبيه الـ burn-rate ورسايل الـ Demo) لسه عربي وعليها تعليق TODO في الكود.

### ٢) بطاقاتي — بنوك ومحافظ
- جدول `cards` في Supabase: البنك/المحفظة، النوع (خصم مباشر / ائتمانية / ميزة / محفظة)، آخر 4 أرقام، اسم مختصر.
- من الرئيسية → **بطاقاتي**: ضيف بطاقتك (الأهلي، مصر، CIB، QNB، فودافون كاش، اتصالات كاش، أورنج كاش، ميزة) أو امسحها.
- رسايل الـ SMS بتتربط بالبطاقة أوتوماتيك: السيرفر بيدوّر على اسم البنك/المحفظة في نص الرسالة (مثال: "فودافون كاش" أو "البنك الأهلي")، واسم البطاقة بيظهر جنب المعاملة في «آخر المعاملات». لو مفيش مطابقة، المعاملة بتتحفظ عادي من غير بطاقة.
- من شاشة **مسح** → «سجّل تحويل» / «سجّل سحب»: فورم سريع (المبلغ، إلى/من، البطاقة) بيتسجّل في `POST /manual-transaction`.

### ٣) اشتري — مساعد التسوّق
- تبويب **اشتري**: اكتب الحاجة اللي عايزها (مثال: تلاجة)، والمدينة (الافتراضي: القاهرة)، وأقصى ميزانية (اختياري).
- السيرفر (`POST /shop-search`) بيدوّر بـ **Gemini + Google Search grounding** على عروض حقيقية في مصر (جوميا، أمازون مصر، نون، كارفور، بي تك…) ويرجعها مرتبة حسب السعر، وأرخص عرض متعلّم بنجمة.
- **مهم:** الأسعار تقريبية دايمًا ومكتوب كده في الرد — ولينك المتجر بيظهر بس لو جاي من نتيجة بحث حقيقية؛ غير كده بيظهر اسم المتجر والمنطقة بس. اتأكد من السعر والتوفر في المتجر قبل ما تشتري.

### ٤) احوش لحاجة — أهداف التحويش
- جدول `savings_goals` في Supabase: اسم الحاجة، المبلغ المستهدف، اللي اتجمّع، الميعاد (اختياري).
- تبويب **احوش**: كل هدف فيه شريط تقدّم (نسبة مئوية)، والمبلغ الفاضل، و**المبلغ اللي لازم يتحوّش كل شهر** عشان يوصل في ميعاده (أو «من غير ميعاد» لو مفيش تاريخ).
- زرار **«زود مبلغ»** في كل هدف لإضافة فلوس للتحويشة.
- لما الهدف يكمل ١٠٠٪: بيظهر «مبروك! جمعت المبلغ 🎉» وزرار **«دوّر على أحسن سعر»** بيفتح تبويب «اشتري» ويدوّر على الحاجة دي أوتوماتيك.

## التصميم

الواجهة بألوان عادية (أزرق عادي على خلفية فاتحة):
— **الأساسي:** أزرق عادي `#2563EB` (الغامق منه `#1D4ED8` للأزرار والنصوص المهمة)
- **الخلفية:** كريمي دافئ `#FAF7F2`، والكروت أبيض
- **الثانوي:** رمادي-أزرق مغبّر `#8A9BAE`
- **لمسة صغيرة بس:** طيني (تراكوتا) هادي `#C08A6B`
- وتنبيه معدل الحرق أحمر باهت ناعم (`#F7E4DE`) مش أحمر صارخ
- **الوضع الداكن:** خلفية كحلي غامق `#0B1220`، كروت `#131C31`، وأزرق فاتح `#4F8CFF` للأزرار والنصوص المهمة — وبيتغيّر **يدويًا** من زرار القمر/الشمس في شريط الرئيسية (فاتح ← داكن ← حسب النظام، والاختيار بيتحفظ على الجهاز)، أو من قايمة المظهر اللي جنبه. الافتراضي: حسب النظام.
- كروت مستديرة (18px) بظل خفيف، مسافات مريحة، انتقالات ناعمة بين الصفحات، وأشرطة التقدّم بتتملي بحركة ناعمة
- الخط **Cairo** من حزمة `google_fonts` (بيتحمّل مرة واحدة من النت، ولو مفيش نت بيرجع للخط الافتراضي)، والاتجاه RTL مظبوط في كل الشاشات
- كل ده في ملف واحد مركزي: `hassala_ai/lib/theme/app_theme.dart` — مفيش ألوان عشوائية في الشاشات

## أجزاء المشروع

```
hassala-ai-project/
├── README.md                 ← الملف ده
├── supabase/
│   └── schema.sql            ← جداول transactions و receipt_items و budgets
│                               + cards و savings_goals + RLS + GRANTs
├── backend/
│   ├── main.py               ← FastAPI: /analyze-sms و /analyze-receipt و /chat و /dashboard + المدمج (/summary و /add-wallet و /parse-sms و /scan-receipt و /find-deal و /ai-coach و واجهة ويب على /)
│   │                           + /cards و /manual-transaction و /shop-search و /goals
│   ├── requirements.txt
│   ├── .env.example          ← انسخه لـ .env وحط مفاتيحك (مش مفاتيح حقيقية هنا)
│   └── README.md
└── hassala_ai/               ← مشروع Flutter
    ├── pubspec.yaml
    ├── android/app/src/main/AndroidManifest.xml   ← ملحوظة: دي مقتطف الصلاحيات بس (شوف تحت)
    └── lib/
        ├── main.dart
        ├── config/app_config.dart
        ├── l10n/app_localizations.dart  ← ترجمات عربي/إنجليزي
        ├── models/           ← transaction.dart, dashboard_data.dart, chat_message.dart
        │                     + card.dart, savings_goal.dart, shop_offer.dart
        ├── services/         ← api_service.dart, sms_listener_service.dart
        ├── providers/        ← app_provider.dart, language_provider.dart
        │                     + theme_provider.dart (الوضع الداكن اليدوي)
        ├── screens/          ← dashboard_screen.dart, scan_screen.dart, chat_screen.dart
        │                     + cards_screen.dart, goals_screen.dart, shop_screen.dart
        ├── theme/app_theme.dart  ← لوحة الألوان العادية + الوضع الداكن (ملف مركزي واحد)
        └── widgets/          ← category_chart.dart, animated_progress_bar.dart
```

## التشغيل (3 أوامر)

### 1) قاعدة البيانات — Supabase
- اعمل مشروع على https://supabase.com
- افتح **SQL Editor** والصق محتوى `supabase/schema.sql` وشغّله مرة واحدة
- اعمل مستخدم من **Authentication ← Users** وانسخ الـ UUID بتاعه
- ضيف ميزانية الشهر (اختياري بس مهم لكارت الـ Burn-Rate):
```sql
insert into public.budgets (user_id, month, total_limit)
values ('<USER_UUID>', date_trunc('month', now())::date, 15000)
on conflict (user_id, month) do update set total_limit = excluded.total_limit;
```

### 2) السيرفر — FastAPI
```bash
cd backend
cp .env.example .env
# افتح .env وحط: GEMINI_API_KEY (من aistudio.google.com)
# و SUPABASE_URL و SUPABASE_SERVICE_ROLE_KEY (من مشروع Supabase بتاعك)
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```
اتأكد إنه شغال: http://localhost:8000/health لازم يرد `{"ok": true}`

### 3) التطبيق — Flutter
```bash
cd hassala_ai
flutter pub get
flutter run
```
- قبل التشغيل: حط نفس الـ UUID في `lib/config/app_config.dart` (في `demoUserId`)
- وعدّل `baseUrl` حسب بيئة التشغيل: `10.0.2.2` للمحاكي، أو IP اللابتوب (مثال `http://192.168.1.10:8000`) للموبايل الحقيقي على نفس الواي فاي
- السيرفر لازم يكون شغال الأول

## فين تحط المفاتيح؟

| المفتاح | منين | فين يتحط |
|---|---|---|
| Gemini API Key | https://aistudio.google.com ← Get API Key | `backend/.env` ← `GEMINI_API_KEY` |
| Supabase URL | مشروعك على supabase.com | `backend/.env` ← `SUPABASE_URL` |
| Supabase Service Role Key | Supabase ← Settings ← API | `backend/.env` ← `SUPABASE_SERVICE_ROLE_KEY` |
| User UUID | Supabase ← Authentication ← Users | `hassala_ai/lib/config/app_config.dart` ← `demoUserId` |

## ملحوظات مهمة من المصدر

- **AndroidManifest.xml:** الملف اللي في المشروع ده فيه مقتطف الصلاحيات بس (INTERNET / CAMERA / RECEIVE_SMS / READ_SMS) زي ما كان مكتوب في المصدر — مش ملف Manifest كامل. لما تعمل المشروع بـ `flutter create hassala_ai`، الصق الصلاحيات دي فوق وسم `<application>` في الملف اللي هيتولد، وحط `android:label="Money Radar"` في وسم `<application>`، واتأكد إن `minSdkVersion` على الأقل `21`.
- **المصادقة:** `demoUserId` ثابت للـ Demo بس. قبل أي نشر حقيقي: Supabase Auth في Flutter + تحقق JWT في FastAPI.
- **قراءة الرسايل:** بتشتغل أوتوماتيك على Android بس. على iPhone استخدم خانة «لصق رسالة» في شاشة المسح.
- **صلاحية READ_SMS:** حساسة في Google Play ومحتاجة تبرير عند النشر.
- **الـ demo-sms:** رسالة البنك التجريبية للـ Live Demo موجودة في الوثيقة الأصلية (`hassala-ai-backend.md` قسم 2.3) — وفي شاشة المسح زرارين جاهزين: رسالة InstaPay وفودافون كاش.
