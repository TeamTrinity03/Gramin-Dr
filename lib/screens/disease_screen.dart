import 'package:flutter/material.dart';
import '../utils/translations.dart';
import '../models/disease_model.dart';
import 'camera_screen.dart';

class DiseaseScreen extends StatelessWidget {
  final String selectedLang;

  const DiseaseScreen({super.key, required this.selectedLang});

  void _startDiagnosis(BuildContext context, DiseaseType type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CameraScreen(
          diseaseType: type,
          language: selectedLang,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(Translations.translate('select_disease')),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            Card(
              child: ListTile(
                leading: Icon(Icons.face, color: Colors.teal, size: 40),
                title: Text(Translations.translate('oral_lesions')),
                subtitle: Text(Translations.translate('oral_subtitle')),
                trailing: Icon(Icons.arrow_forward_ios),
                onTap: () => _startDiagnosis(context, DiseaseType.oralLesions),
              ),
            ),
            Card(
              child: ListTile(
                leading: Icon(Icons.texture, color: Colors.orange, size: 40),
                title: Text(Translations.translate('skin_diseases')),
                subtitle: Text(Translations.translate('skin_subtitle')),
                trailing: Icon(Icons.arrow_forward_ios),
                onTap: () => _startDiagnosis(context, DiseaseType.skinDiseases),
              ),
            ),
            Card(
              child: ListTile(
                leading: Icon(Icons.remove_red_eye, color: Colors.blue, size: 40),
                title: Text(Translations.translate('cataract')),
                subtitle: Text(Translations.translate('cataract_subtitle')),
                trailing: Icon(Icons.arrow_forward_ios),
                onTap: () => _startDiagnosis(context, DiseaseType.cataract),
              ),
            ),
            Spacer(),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: Icon(Icons.language),
              label: Text(Translations.translate('change_language')),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey,
                minimumSize: Size(double.infinity, 50),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
