import '../models/disease_model.dart';

class PatientRecord {
  final int? id;
  final String name;
  final int age;
  final DiseaseType diseaseType;
  final String result;
  final DateTime date;
  final String language;

  PatientRecord({
    this.id,
    required this.name,
    required this.age,
    required this.diseaseType,
    required this.result,
    required this.date,
    required this.language,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'age': age,
      'disease_type': diseaseType.toString().split('.').last,
      'result': result,
      'date': date.toIso8601String(),
      'language': language,
    };
  }

  factory PatientRecord.fromMap(Map<String, dynamic> map) {
    return PatientRecord(
      id: map['id'],
      name: map['name'],
      age: map['age'],
      diseaseType: DiseaseType.values.firstWhere(
        (e) => e.toString().split('.').last == map['disease_type'],
      ),
      result: map['result'],
      date: DateTime.parse(map['date']),
      language: map['language'],
    );
  }
}
