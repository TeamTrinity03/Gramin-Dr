import 'package:flutter/material.dart';
import '../services/database_service.dart';
import '../models/patient_model.dart';
import '../utils/constants.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<PatientRecord> patients = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final allPatients = await DatabaseService.instance.getAllPatients();
    setState(() {
      patients = allPatients;
    });
  }

  Future<void> _deletePatient(int id) async {
    await DatabaseService.instance.deletePatient(id);
    _loadHistory();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Patient History'),
        backgroundColor: Colors.teal,
      ),
      body: patients.isEmpty
          ? Center(child: Text('No records found'))
          : ListView.builder(
              itemCount: patients.length,
              itemBuilder: (context, index) {
                final patient = patients[index];
                final color = riskColors[patient.result.toLowerCase().contains('low') ? 'low' 
                    : patient.result.toLowerCase().contains('medium') ? 'medium' 
                    : 'high'] ?? Colors.grey;
                return Card(
                  margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.3),
                      child: Icon(Icons.person, color: color),
                    ),
                    title: Text(patient.name),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Age: ${patient.age}'),
                        Text('Result: ${patient.result}'),
                        Text('Date: ${patient.date.toString().split(' ')[0]}'),
                      ],
                    ),
                    trailing: IconButton(
                      icon: Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deletePatient(patient.id!),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
