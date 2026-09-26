import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme_provider.dart';

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF1A202C) : const Color(0xFFF8FAFF),
      appBar: AppBar(
        title: const Text("Privacy Policy", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSection(
              "Data Collection",
              "We collect health data, including symptom descriptions and uploaded images, solely for the purpose of providing AI-powered preliminary diagnosis. Your data is processed securely and is only shared with authorized ASHA workers for verification.",
              isDarkMode,
            ),
            const SizedBox(height: 24),
            _buildSection(
              "Your Consent",
              "By using Gramin Vaidya, you consent to the collection and processing of your medical data. You can withdraw your consent at any time by contacting us, although this may limit your ability to use certain features.",
              isDarkMode,
            ),
            const SizedBox(height: 24),
            _buildSection(
              "Security",
              "We use industry-standard encryption to protect your sensitive information. Our servers are secured and monitored to prevent unauthorized access.",
              isDarkMode,
            ),
            const SizedBox(height: 40),
            Center(
              child: Text(
                "Last Updated: August 2026",
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content, bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDarkMode ? Colors.white : const Color(0xFF005696),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          content,
          style: TextStyle(
            fontSize: 14,
            color: isDarkMode ? Colors.white70 : Colors.black87,
            height: 1.6,
          ),
        ),
      ],
    );
  }
}
