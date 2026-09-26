import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'theme_provider.dart';

class PreventionPage extends StatefulWidget {
  const PreventionPage({super.key});

  @override
  State<PreventionPage> createState() => _PreventionPageState();
}

class _PreventionPageState extends State<PreventionPage> {
  File? _image;
  bool _isLoading = false;
  String? _apiResponse;

  // IMPORTANT: Replace with your laptop's real IP address
  final String _apiUrl = "http://192.168.1.4:8000/ask"; // Updated to match your AI service port/route

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    try {
      final pickedFile = await picker.pickImage(source: source, imageQuality: 85);
      if (pickedFile != null) {
        setState(() {
          _image = File(pickedFile.path);
          _apiResponse = null; // Clear previous answer
        });
        // Automatically send to laptop after picking
        _sendImageToBackend();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error picking image: $e")),
        );
      }
    }
  }

  Future<void> _sendImageToBackend() async {
    if (_image == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final List<int> imageBytes = await _image!.readAsBytes();
      final String imageBase64 = base64Encode(imageBytes);

      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'text': "Please analyze this image for potential health issues.",
          'image_base64': imageBase64,
          'default_language': 'english',
        }),
      ).timeout(const Duration(seconds: 45));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _apiResponse = data['response'] ?? "Analysis complete!";
        });
      } else {
        setState(() {
          _apiResponse = "Server Error: ${response.statusCode}";
        });
      }
    } catch (e) {
      setState(() {
        _apiResponse = "Could not connect to laptop. Check IP and Wi-Fi. Error: $e";
      });
      debugPrint("Error: $e");
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    const Color primaryBlue = Color(0xFF005696);
    const Color tealGreen = Color(0xFF2C7A7B);

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : const Color(0xFFF7FAFF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, size: 20, color: isDarkMode ? Colors.white : primaryBlue),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Proactive Wellness",
          style: TextStyle(color: isDarkMode ? Colors.white : primaryBlue, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            Text(
              "Prevention First",
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : const Color(0xFF005696)),
            ),
            const SizedBox(height: 8),
            Text(
              "Upload an image to get AI-powered health guidance.",
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.5),
            ),
            const SizedBox(height: 30),
            
            // Image Preview Area
            Container(
              width: double.infinity,
              height: 200,
              decoration: BoxDecoration(
                color: isDarkMode ? const Color(0xFF1E2633) : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: primaryBlue.withValues(alpha: 0.1)),
              ),
              child: _image == null
                  ? const Center(child: Icon(Icons.image_search, size: 50, color: Colors.grey))
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.file(_image!, fit: BoxFit.cover),
                    ),
            ),

            const SizedBox(height: 20),

            // AI Result Display
            if (_apiResponse != null)
              Container(
                padding: const EdgeInsets.all(20),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isDarkMode ? const Color(0xFF1E2633) : const Color(0xFFEBF8FF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: primaryBlue.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("AI Analysis Result:", style: TextStyle(fontWeight: FontWeight.bold, color: primaryBlue)),
                    const SizedBox(height: 8),
                    Text(_apiResponse!, style: TextStyle(fontSize: 15, color: isDarkMode ? Colors.white70 : Colors.black87)),
                  ],
                ),
              ),

            const SizedBox(height: 30),

            // Upload Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt, color: Colors.white),
                    label: const Text("Camera", style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryBlue,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library, color: Colors.white),
                    label: const Text("Gallery", style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: tealGreen,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator(color: primaryBlue)),
              ),

            const SizedBox(height: 40),

            _buildInfoCard(
              context,
              icon: Icons.psychology_outlined,
              title: "AI Risk Assessments",
              description: "Our model analyzes genetic and visual markers to predict risks.",
              iconColor: const Color(0xFF38B2AC),
            ),

            const SizedBox(height: 16),

            _buildInfoCard(
              context,
              icon: Icons.eco_outlined,
              title: "Natural Remedies",
              description: "Get personalized herbal suggestions based on the analysis.",
              iconColor: const Color(0xFF2F855A),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context, {required IconData icon, required String title, required String description, required Color iconColor}) {
    final isDarkMode = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E2633) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: isDarkMode ? [] : [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: iconColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : const Color(0xFF2D3748)),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: const TextStyle(color: Colors.grey, fontSize: 13, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
