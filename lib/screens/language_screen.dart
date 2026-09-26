import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../utils/translations.dart';
import 'disease_screen.dart';

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  String selectedLang = 'en';

  Future<void> _selectLang(String lang) async {
    await Translations.load(lang);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => DiseaseScreen(selectedLang: lang),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.teal[50],
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.local_hospital, size: 100, color: Colors.teal),
            SizedBox(height: 30),
  Text(
              Translations.translate('app_title'),
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 50),
            Text(
              Translations.translate('select_language'),
              style: TextStyle(fontSize: 20, color: Colors.grey[700]),
            ),
            SizedBox(height: 40),
            ...List.generate(languages.length, (index) {
              final lang = languages[index];
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: ElevatedButton.icon(
                  onPressed: () => _selectLang(lang),
                  icon: Icon(Icons.language),
                  label: Text(languageNames[index], style: TextStyle(fontSize: 18)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    minimumSize: Size(250, 60),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
