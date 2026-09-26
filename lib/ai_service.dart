import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'core/constants.dart';
import 'core/platform_utils.dart';
import 'models/diagnosis.dart';
import 'services/diagnosis_service.dart';

class AIService {
  /// Base URL configured dynamically via AppConfig (supports environment overrides)
  static String get _baseUrl => AppConfig.aiApiUrl;

  /// Sends a health query to the backend AI using Uint8List bytes or imagePath.
  /// [text] is the user's query or symptom description.
  /// [imageBytes] optional raw byte array (preferred cross-platform).
  /// [imagePath] optional image file path (read via XFile for web compatibility).
  /// [language] selected language.
  /// [history] previous conversation messages.
  static Future<Map<String, dynamic>> askAI({
    required String text,
    Uint8List? imageBytes,
    String? imagePath,
    String? language,
    List<Map<String, String>>? history,
  }) async {
    try {
      String? imageBase64;

      Uint8List? bytesToProcess = imageBytes;

      // If imagePath is provided instead of imageBytes, read cross-platform via XFile
      if (bytesToProcess == null && imagePath != null && imagePath.isNotEmpty) {
        try {
          final xFile = XFile(imagePath);
          bytesToProcess = await xFile.readAsBytes();
        } catch (e) {
          debugPrint('Error reading image from path ($imagePath): $e');
        }
      }

      if (bytesToProcess != null && bytesToProcess.isNotEmpty) {
        final Uint8List compressedBytes = PlatformUtils.compressImageBytes(
          bytesToProcess,
          maxWidth: 1024,
          quality: 85,
        );
        imageBase64 = base64Encode(compressedBytes);
      }

      final apiUrl = '$_baseUrl/ask';
      debugPrint('AI Request: $apiUrl');
      debugPrint('AI Payload: text=${text.length} chars, image=${imageBase64?.length ?? 0} bytes');

      final response = await http
          .post(
            Uri.parse(apiUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'text': text,
              'image_base64': imageBase64,
              'default_language': language?.toLowerCase(),
              'conversation_history': history,
              'stream': false,
            }),
          )
          .timeout(const Duration(seconds: 90));

      debugPrint('AI Response Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        return data;
      } else {
        debugPrint('AI Error: ${response.statusCode} - ${response.body}');
        return {
          'response':
              'Sorry, I am having trouble connecting to my brain right now. Please try again later.',
          'is_emergency': false,
        };
      }
    } catch (e) {
      debugPrint('AI Exception: $e');
      return {
        'response': 'An error occurred while analyzing: $e',
        'is_emergency': false,
      };
    }
  }

  /// Sends AI scan query AND submits the result to Firestore as a pending diagnosis.
  static Future<Diagnosis?> processAndSubmitScan({
    required String scanType,
    required String queryText,
    String? customPrompt,
    Uint8List? imageBytes,
    String? imagePath,
    String? language,
  }) async {
    // Combine base query with custom prompt if provided
    final String finalText = customPrompt != null && customPrompt.isNotEmpty 
        ? "$queryText. User specific question: $customPrompt" 
        : queryText;

    final aiResult = await askAI(
      text: finalText,
      imageBytes: imageBytes,
      imagePath: imagePath,
      language: language,
    );

    final String fullResult = aiResult['response'] ?? 'Analysis pending.';
    final bool isEmergency = aiResult['is_emergency'] ?? false;
    final double? confidence = (aiResult['confidence'] as num?)?.toDouble();

    // Parse potential medication recommendation split if formatted by AI
    String diagnosisText = fullResult;
    String? medication;

    // Improved splitting logic for TIER 1 and TIER 2 formats
    final medicationPattern = RegExp(r'(5\.\s*MEDICINE CATEGORY:|Medication:|Treatment:|Recommended Medicine:)', caseSensitive: false);
    
    if (fullResult.contains(medicationPattern)) {
      final parts = fullResult.split(medicationPattern);
      diagnosisText = parts[0].trim();
      medication = parts.length > 1 ? parts[1].trim() : null;
    }

    Uint8List? bytesToUpload = imageBytes;
    if (bytesToUpload == null && imagePath != null && imagePath.isNotEmpty) {
      try {
        bytesToUpload = await XFile(imagePath).readAsBytes();
      } catch (_) {}
    }

    return await DiagnosisService.submitDiagnosis(
      scanType: scanType,
      aiDiagnosis: diagnosisText,
      medicationRecommendation: medication ?? "Consult with ASHA worker for medication guidance.",
      imageBytes: bytesToUpload,
      aiConfidence: confidence,
      isEmergency: isEmergency,
    );
  }

  /// Translates the provided text into the target language using the backend.
  static Future<String> translateText(String text, String targetLanguage) async {
    try {
      final apiUrl = '$_baseUrl/translate';
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'text': text,
          'target_language': targetLanguage,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['translated_text'] ?? text;
      } else {
        debugPrint('Translation Error: ${response.body}');
        return text;
      }
    } catch (e) {
      debugPrint('Translation Exception: $e');
      return text;
    }
  }
}
