enum DiseaseType {
  oralLesions,
  skinDiseases,
  cataract,
}

class DiseaseResult {
  final DiseaseType diseaseType;
  final String riskLevel; // 'low', 'medium', 'high', 'normal'
  final double confidence;
  final String message;

  DiseaseResult({
    required this.diseaseType,
    required this.riskLevel,
    required this.confidence,
    required this.message,
  });
}
