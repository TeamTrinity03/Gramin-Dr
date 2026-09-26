import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class Translations {
  static Map<String, dynamic> _localizedStrings = {};

  static Future<bool> load(String lang) async {
    try {
      String jsonString = await rootBundle.loadString('assets/lang/$lang.json');
      _localizedStrings = json.decode(jsonString);
      return true;
    } catch (e) {
      debugPrint('Translation load error: $e');
      return false;
    }
  }

  static String translate(String key) {
    return _localizedStrings[key] ?? key;
  }
}
