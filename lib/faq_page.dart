import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme_provider.dart';

class FAQPage extends StatelessWidget {
  const FAQPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    const Color primaryBlue = Color(0xFF005696);

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : const Color(0xFFF8FAFF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, size: 20, color: isDarkMode ? Colors.white : primaryBlue),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Frequently Asked Questions", style: TextStyle(color: isDarkMode ? Colors.white : primaryBlue, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          _buildFAQItem(context, "How accurate are the AI scans?", "Our AI models are trained on thousands of validated clinical images and achieve over 90% precision in detection of common issues."),
          _buildFAQItem(context, "Is my data stored securely?", "Yes, all health data is encrypted using AES-256 standards and stored on secure cloud servers complying with health data regulations."),
          _buildFAQItem(context, "Can I use the app without internet?", "Basic symptom recording works offline, but AI analysis and syncing require an active internet connection."),
          _buildFAQItem(context, "How do I link my Smart Watch?", "Go to 'Upgrade Medical Profile' and toggle the 'Smart Watch / Wearables' option to begin syncing."),
        ],
      ),
    );
  }

  Widget _buildFAQItem(BuildContext context, String question, String answer) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E2633) : Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: ExpansionTile(
        title: Text(question, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : const Color(0xFF2D3748))),
        childrenPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        children: [
          Text(answer, style: const TextStyle(fontSize: 13, color: Colors.grey, height: 1.5)),
        ],
      ),
    );
  }
}
