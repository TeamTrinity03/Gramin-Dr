import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'language_provider.dart';
import 'ai_service.dart';
import 'theme_provider.dart';
import 'ai_scan_progress_page.dart';
import 'widgets/chat_prompt_dialog.dart';
import 'ai_chat_widget.dart';

class ScanOptionsPage extends StatelessWidget {
  final String scanTitle;
  const ScanOptionsPage({super.key, required this.scanTitle});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    const Color primaryBlue = Color(0xFF005696);
    const Color accentGreen = Color(0xFF63FFB4);

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF1A202C) : const Color(0xFFF7FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: primaryBlue, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          scanTitle,
          style: const TextStyle(color: primaryBlue, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          children: [
            const SizedBox(height: 30),
            Text(
              "Analyze Health Imagery",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDarkMode ? Colors.white : const Color(0xFF005696),
              ),
            ),
            const SizedBox(height: 40),
            
            // Upload Image Card
            _buildOptionCard(
              context: context,
              title: "Upload Image",
              subtitle: "Medical Reports, Oral, Skin, Eye",
              icon: Icons.image_outlined,
              iconBgColor: primaryBlue,
              iconColor: Colors.white,
              onTap: () => _handleImageSource(context, ImageSource.gallery),
            ),
            
            const SizedBox(height: 24),
            
            // Capture Live Image Card
            _buildOptionCard(
              context: context,
              title: "Capture Live Image",
              subtitle: "Real-time Analysis",
              icon: Icons.camera_alt_outlined,
              iconBgColor: accentGreen,
              iconColor: const Color(0xFF22543D),
              onTap: () => _handleImageSource(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleImageSource(BuildContext context, ImageSource source) async {
    final picker = ImagePicker();
    final currentLang = Provider.of<LanguageProvider>(context, listen: false).selectedLanguage;
    try {
      final XFile? image = await picker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (image != null && context.mounted) {
        final Uint8List imageBytes = await image.readAsBytes();

        // 1. Show Chat Prompt View first
        final String? userPrompt = await showDialog<String>(
          context: context,
          barrierDismissible: false,
          builder: (context) => ChatPromptDialog(
            imageBytes: imageBytes,
            title: "$scanTitle Prompt",
          ),
        );

        if (userPrompt == null) return;

        if (context.mounted) {
          // Show high-fidelity scan progress page
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AiScanProgressPage(
                scanTitle: scanTitle,
                onCancel: () => Navigator.pop(context),
              ),
            ),
          );
        }
        
        final result = await AIService.processAndSubmitScan(
          scanType: scanTitle,
          queryText: "Please perform a $scanTitle on this image.",
          customPrompt: userPrompt,
          imagePath: image.path,
          language: currentLang,
        );

        if (context.mounted) {
          Navigator.pop(context); // Close Scan Progress Page
          if (result != null) {
             _showAIResponse(context, result.aiDiagnosis, result.isEmergency, image.path);
          }
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  void _showAIResponse(BuildContext context, String response, bool isEmergency, String? imagePath, {List<Map<String, String>>? history, bool lockMedication = true}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AiChatWidget(
        initialResponse: response,
        isEmergency: isEmergency,
        imagePath: imagePath,
        initialHistory: history ?? [],
        scanTitle: scanTitle,
        lockMedication: lockMedication,
      ),
    );
  }

  Widget _buildOptionCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    final isDarkMode = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF2D3748) : Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            if (!isDarkMode)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 20,
                offset: const Offset(0, 10),
              )
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: iconBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 35),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDarkMode ? Colors.white : const Color(0xFF2D3748),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
