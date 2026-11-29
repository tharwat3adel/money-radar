import 'package:flutter/foundation.dart';

class AppConfig {
  // العنوان بيتحدد لوحده حسب المنصة، فمفيش داعي تغيّره يدويًا كل مرة:
  // - على كروم (ويب): 127.0.0.1 لأن المتصفح والسيرفر على نفس الجهاز.
  // - على محاكي Android: 10.0.2.2 بدل localhost.
  // على موبايل حقيقي: IP الجهاز اللي شغّال عليه uvicorn على نفس الواي فاي،
  // مثال: http://192.168.1.10:8000 — غيّر السطر ده بس في الحالة دي.
  static String get baseUrl =>
      kIsWeb ? 'http://127.0.0.1:8000' : 'http://10.0.2.2:8000';

  // UUID مستخدم Supabase Auth التجريبي (Authentication → Users في Supabase).
  // في النسخة الحقيقية: خده من جلسة Supabase Auth بعد تسجيل الدخول،
  // ومتخزّنوش ثابت في الكود أبدًا.
  static const String demoUserId = '04a8a718-5127-4c76-bf17-e4eba54305fb';

  static const String currency = 'ج.م';
}
