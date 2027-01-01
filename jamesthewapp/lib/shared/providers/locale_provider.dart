import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/app_strings.dart';

class LocaleProvider extends ChangeNotifier {
  static const _prefKey = 'jt_preferred_lang';

  String _lang = 'en';
  String get lang => _lang;
  AppStrings get s => AppStrings(_lang);

  Future<void> init() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_prefKey);
      if (saved == 'en' || saved == 'vi') {
        _lang = saved!;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> setLanguage(String newLang) async {
    final normalized = newLang.toLowerCase().startsWith('vi') ? 'vi' : 'en';
    if (_lang == normalized) return;
    _lang = normalized;
    notifyListeners();
    try {
      await (await SharedPreferences.getInstance()).setString(_prefKey, _lang);
    } catch (_) {}
  }

  Future<void> toggleLanguage() => setLanguage(_lang == 'en' ? 'vi' : 'en');
}
