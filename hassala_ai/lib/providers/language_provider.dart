import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// اللغة الحالية — عربي افتراضي، وبتتحفظ على الجهاز.
class LanguageProvider extends ChangeNotifier {
  static const _key = 'app_lang';
  Locale _locale = const Locale('ar');

  Locale get locale => _locale;
  bool get isArabic => _locale.languageCode == 'ar';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_key) ?? 'ar';
    _locale = Locale(code == 'en' ? 'en' : 'ar');
    notifyListeners();
  }

  Future<void> setLocale(Locale locale) async {
    _locale = locale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, locale.languageCode);
    notifyListeners();
  }
}
