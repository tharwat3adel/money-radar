import 'package:telephony/telephony.dart';
import 'api_service.dart';

class SmsListenerService {
  SmsListenerService(this._api);
  final ApiService _api;
  final Telephony _telephony = Telephony.instance;

  /// مرسلون معروفون في مصر — عدّل/زوّد حسب الرسائل اللي بتوصلك فعليًا.
  static const List<String> kKnownSenders = [
    'NBE', 'Banque Misr', 'CIB', 'QNB', 'InstaPay',
    'VF-Cash', 'Vodafone', 'Etisalat', 'Orange Cash', 'WE Pay',
  ];

  static bool isKnownSender(String? address) {
    if (address == null) return false;
    final a = address.toLowerCase();
    return kKnownSenders.any((s) => a.contains(s.toLowerCase()));
  }

  /// اطلب الصلاحية وابدأ الاستماع. [onSaved] بتتنادى بعد حفظ أي معاملة
  /// عشان الـ Provider يحدّث الداشبورد فورًا.
  Future<bool> start({required void Function() onSaved}) async {
    try {
      final granted = await _telephony.requestPhoneAndSmsPermissions ?? false;
    if (!granted) return false;
    _telephony.listenIncomingSms(
      onNewMessage: (SmsMessage msg) async {
        final body = msg.body ?? '';
        if (body.length < 10 || !isKnownSender(msg.address)) return;
        try {
          final res = await _api.analyzeSms(body, sender: msg.address);
          if (res.saved) onSaved();
        } catch (_) {
          // متوقعّش التطبيق لو السيرفر مش متاح — الرسالة موجودة
          // في صندوق الوارد والمستخدم يقدر يلصقها يدويًا من شاشة المسح.
        }
      },
      listenInBackground: false, // للـ MVP؛ الخلفية محتاجة Isolate منفصل
    );
    return true;
    } catch (_) {
      // أي فشل في الاستماع (مثلاً على الويب) مش بيوقف التطبيق.
      return false;
    }
  }
}
