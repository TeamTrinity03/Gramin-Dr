import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/foundation.dart';

class TtsService {
  static final FlutterTts _flutterTts = FlutterTts();
  static bool _isInitialized = false;

  static Future<void> initTts() async {
    if (_isInitialized) return;
    try {
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);
      _isInitialized = true;
    } catch (e) {
      debugPrint("TTS Initialization Error: $e");
    }
  }

  static Future<void> speak(String text, String language) async {
    try {
      await initTts();
      
      // Map app language to TTS locale
      String ttsLang = "en-IN";
      if (language.toLowerCase() == 'hindi') {
        ttsLang = "hi-IN";
      } else if (language.toLowerCase() == 'hinglish') {
        ttsLang = "hi-IN"; // Use Hindi voice for Hinglish
      }

      await _flutterTts.setLanguage(ttsLang);
      await _flutterTts.speak(text);
    } catch (e) {
      debugPrint("TTS Speak Error: $e");
    }
  }

  static Future<void> stop() async {
    await _flutterTts.stop();
  }
}
