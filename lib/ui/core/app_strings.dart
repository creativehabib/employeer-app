import 'package:flutter/foundation.dart';
import '../../data/services/local_storage_service.dart';

enum AppLang {
  en('EN', 'English'),
  bn('বাং', 'বাংলা');

  const AppLang(this.shortCode, this.displayName);
  final String shortCode;
  final String displayName;
}

class LanguageController extends ChangeNotifier {
  LanguageController({this._storage}) {
    final saved = _storage?.getString(_langKey);
    if (saved == 'bn') {
      _lang = AppLang.bn;
    } else {
      _lang = AppLang.en; // English by default
    }
  }

  static const String _langKey = 'app_language_code';
  final LocalStorageService? _storage;

  AppLang _lang = AppLang.en;
  AppLang get lang => _lang;
  bool get isBn => _lang == AppLang.bn;

  Future<void> setLanguage(AppLang next) async {
    if (_lang == next) return;
    _lang = next;
    notifyListeners();
    await _storage?.setString(_langKey, next.name);
  }

  Future<void> toggle() =>
      setLanguage(_lang == AppLang.en ? AppLang.bn : AppLang.en);

  String tr(String en, String bn) => _lang == AppLang.bn ? bn : en;
}
