import 'package:flutter/foundation.dart';
import '../utils/translations.dart';

class LanguageProvider extends ChangeNotifier {
  String _currentLang = 'en';

  String get currentLang => _currentLang;

  Future<void> setLanguage(String lang) async {
    await Translations.load(lang);
    _currentLang = lang;
    notifyListeners();
  }
}
