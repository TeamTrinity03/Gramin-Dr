import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/disease_model.dart';
import '../models/patient_model.dart';
import '../services/database_service.dart';
import '../utils/constants.dart';
import 'history_screen.dart';

class ResultScreen extends StatefulWidget {
  final DiseaseResult result;
  final Uint8List imageBytes;
  final DiseaseType diseaseType;
  final String language;

  const ResultScreen({
    super.key,
    required this.result,
    required this.imageBytes,
    required this.diseaseType,
    required this.language,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();

  Future<void> _savePatient() async {
    if (_formKey.currentState!.validate()) {
      final patient = PatientRecord(
        name: _nameController.text,
        age: int.parse(_ageController.text),
        diseaseType: widget.diseaseType,
        result: '${widget.result.riskLevel.toUpperCase()} (${(widget.result.confidence * 100).toStringAsFixed(1)}%)',
        date: DateTime.now(),
        language: widget.language,
      );

      await DatabaseService.instance.insertPatient(patient);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => HistoryScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = riskColors[widget.result.riskLevel] ?? Colors.grey;
    return Scaffold(
      appBar: AppBar(title: Text('Result'), backgroundColor: Colors.teal),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image
            Container(
              height: 250,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                image: DecorationImage(
                  image: MemoryImage(widget.imageBytes),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            SizedBox(height: 20),
            // Risk Level
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: color, width: 3),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.warning,
                    size: 60,
                    color: color,
                  ),
                  SizedBox(height: 10),
                  Text(
                    widget.result.riskLevel.toUpperCase(),
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    '${(widget.result.confidence * 100).toStringAsFixed(1)}% confidence',
                    style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                  ),
                ],
              ),
            ),
            SizedBox(height: 20),
            // Message
            Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  widget.result.message,
                  style: TextStyle(fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            SizedBox(height: 20),
            // Patient Form
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'Patient Name',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    validator: (value) => value!.isEmpty ? 'Enter name' : null,
                  ),
                  SizedBox(height: 15),
                  TextFormField(
                    controller: _ageController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Age',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.cake),
                    ),
                    validator: (value) {
                      if (value!.isEmpty) return 'Enter age';
                      final age = int.tryParse(value);
                      if (age == null || age < 0 || age > 120) return 'Valid age';
                      return null;
                    },
                  ),
                  SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: _savePatient,
                    icon: Icon(Icons.save),
                    label: Text('Save Record'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 20),
            TextButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => HistoryScreen())),
              icon: Icon(Icons.history),
              label: Text('View History'),
            ),
          ],
        ),
      ),
    );
  }
}
