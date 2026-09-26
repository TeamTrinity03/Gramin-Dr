import 'package:flutter/material.dart';
import '../models/disease_model.dart';

// App constants
const String appName = 'Gramin Dr';
const List<String> languages = ['en', 'hi', 'mar'];
const List<String> languageNames = ['English', 'Hindi', 'Marwari'];

// Disease icons
const Map<DiseaseType, IconData> diseaseIcons = {
  DiseaseType.oralLesions: Icons.face,
  DiseaseType.skinDiseases: Icons.texture,
  DiseaseType.cataract: Icons.remove_red_eye,
};

// Risk colors
const Map<String, Color> riskColors = {
  'low': Colors.green,
  'medium': Colors.orange,
  'high': Colors.red,
  'normal': Colors.blue,
};

// Model path
const String modelPath = 'assets/models/disease_classifier.tflite';
