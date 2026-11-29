import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// مظهر التطبيق — فاتح / داكن / حسب النظام، وبتتحفظ على الجهاز.
/// الافتراضي: حسب النظام.
class ThemeProvider extends ChangeNotifier {
  static const _key = 'app_theme_mode';
  ThemeMode _mode = ThemeMode.system;

  ThemeMode get mode => _mode;

  /// مفتاح الترجمة لاسم الوضع الحالي (فاتح / داكن / حسب النظام).
  String get labelKey => switch (_mode) {
        ThemeMode.light => 'theme_light',
        ThemeMode.dark => 'theme_dark',
        ThemeMode.system => 'theme_system',
      };

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _mode = switch (prefs.getString(_key)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    _mode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, mode == ThemeMode.light ? 'light' : mode == ThemeMode.dark ? 'dark' : 'system');
    notifyListeners();
  }

  /// يبدّل للوضع اللي بعده: فاتح ← داكن ← حسب النظام ← فاتح…
  /// وبيرجّع الوضع الجديد عشان اللي نده عليه يعرضه.
  Future<ThemeMode> cycle() async {
    final next = switch (_mode) {
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
      ThemeMode.system => ThemeMode.light,
    };
    await setMode(next);
    return next;
  }
}
