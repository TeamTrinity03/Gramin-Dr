import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

class AppColors {
  // Brand Colors
  static const Color primaryBlue = Color(0xFF005696);
  static const Color accentTeal = Color(0xFF4FD1C5);
  static const Color tealGreen = Color(0xFF38A899);
  static const Color accentGreen = Color(0xFF63FFB4);
  static const Color darkGreen = Color(0xFF22543D);

  // Background Colors
  static const Color lightBg = Color(0xFFF8FAFF);
  static const Color darkBg = Color(0xFF121212);
  static const Color lightCardBg = Colors.white;
  static const Color darkCardBg = Color(0xFF1E2633);
  static const Color darkSurface = Color(0xFF1A202C);
  static const Color darkContainer = Color(0xFF2D3748);

  // Status Colors
  static const Color pendingYellow = Color(0xFFD69E2E);
  static const Color approvedGreen = Color(0xFF38A169);
  static const Color rejectedRed = Color(0xFFE53E3E);
  static const Color emergencyRed = Color(0xFFE53E3E);
  static const Color infoBlue = Color(0xFF3182CE);
}

class AppBreakpoints {
  static const double mobile = 768.0;
  static const double tablet = 1200.0;
}

class AppConfig {
  static const String defaultAiApiUrl = 'http://localhost:8000';
  
  static String get aiApiUrl {
    String url = const String.fromEnvironment('AI_API_URL', defaultValue: defaultAiApiUrl);
    
    // Automatically swap localhost for 10.0.2.2 if running on an Android emulator
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      if (url.contains('localhost')) {
        return url.replaceAll('localhost', '10.0.2.2');
      } else if (url.contains('127.0.0.1')) {
        return url.replaceAll('127.0.0.1', '10.0.2.2');
      }
    }
    return url;
  }
}

class FirestoreCollections {
  static const String users = 'users';
  static const String diagnoses = 'diagnoses';
  static const String auditLog = 'audit_log';
  static const String systemConfig = 'system_config';
}
