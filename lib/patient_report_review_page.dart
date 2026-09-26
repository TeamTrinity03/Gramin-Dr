import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'theme_provider.dart';
import 'models/diagnosis.dart';
import 'services/diagnosis_service.dart';
import 'ai_service.dart';
import 'language_provider.dart';
import 'core/constants.dart';
import 'package:flutter_tts/flutter_tts.dart';

class PatientReportReviewPage extends StatefulWidget {
  final Diagnosis diagnosis;

  const PatientReportReviewPage({
    super.key,
    required this.diagnosis,
  });

  @override
  State<PatientReportReviewPage> createState() => _PatientReportReviewPageState();
}

class _PatientReportReviewPageState extends State<PatientReportReviewPage> {
  final TextEditingController _notesController = TextEditingController();
  bool _isSubmitting = false;
  
  late FlutterTts _flutterTts;
  String _currentLanguage = 'English';
  String _displayDiagnosis = '';
  String _displayMedication = '';
  bool _isTranslating = false;

  @override
  void initState() {
    super.initState();
    _displayDiagnosis = widget.diagnosis.aiDiagnosis;
    _displayMedication = widget.diagnosis.medicationRecommendation ?? '';
    _initTts();
  }

  void _initTts() {
    _flutterTts = FlutterTts();
    _flutterTts.setLanguage("en-US");
    _flutterTts.setSpeechRate(0.5);
    _flutterTts.setVolume(1.0);
    _flutterTts.setPitch(1.0);
  }

  Future<void> _speak(String text) async {
    if (text.isNotEmpty) {
      // Basic language detection or just use the current selected language
      String langCode = "en-US";
      if (_currentLanguage == 'Hindi') langCode = "hi-IN";
      if (_currentLanguage == 'Marathi') langCode = "mr-IN";
      if (_currentLanguage == 'Kannada') langCode = "kn-IN";
      if (_currentLanguage == 'Tamil') langCode = "ta-IN";
      if (_currentLanguage == 'Telugu') langCode = "te-IN";
      if (_currentLanguage == 'Bengali') langCode = "bn-IN";
      if (_currentLanguage == 'Gujarati') langCode = "gu-IN";
      
      await _flutterTts.setLanguage(langCode);
      await _flutterTts.speak(text);
    }
  }

  Future<void> _handleTranslation(String targetLanguage) async {
    if (targetLanguage == _currentLanguage) return;
    
    setState(() {
      _isTranslating = true;
      _currentLanguage = targetLanguage;
    });

    try {
      // If switching back to English, just use original
      if (targetLanguage == 'English') {
        setState(() {
          _displayDiagnosis = widget.diagnosis.aiDiagnosis;
          _displayMedication = widget.diagnosis.medicationRecommendation ?? '';
        });
      } else {
        final translatedDiag = await AIService.translateText(widget.diagnosis.aiDiagnosis, targetLanguage);
        String? translatedMed;
        if (widget.diagnosis.medicationRecommendation != null) {
          translatedMed = await AIService.translateText(widget.diagnosis.medicationRecommendation!, targetLanguage);
        }
        
        setState(() {
          _displayDiagnosis = translatedDiag;
          _displayMedication = translatedMed ?? '';
        });
      }
    } catch (e) {
      debugPrint("Translation error: $e");
    } finally {
      setState(() => _isTranslating = false);
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    _flutterTts.stop();
    super.dispose();
  }

  void _makePhoneCall(String? phoneNumber) async {
    if (phoneNumber == null || phoneNumber.isEmpty) return;
    final Uri url = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  Future<void> _handleApprove() async {
    setState(() => _isSubmitting = true);
    try {
      await DiagnosisService.confirmCallVerification(
        diagnosisId: widget.diagnosis.id,
        reviewNotes: _notesController.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text("Diagnosis Approved & Verified"), backgroundColor: AppColors.approvedGreen),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _handleReject() async {
    if (_notesController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please provide rejection notes")));
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      await DiagnosisService.rejectDiagnosis(
        diagnosisId: widget.diagnosis.id,
        reasonNotes: _notesController.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text("Diagnosis Rejected"), backgroundColor: AppColors.rejectedRed),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    final langProvider = Provider.of<LanguageProvider>(context);
    const Color primaryBlue = Color(0xFF005696);
    const Color urgentRed = Color(0xFFE53E3E);
    const Color successGreen = Color(0xFF38A169);
    final diagnosis = widget.diagnosis;

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : const Color(0xFFF8FAFF),
      appBar: AppBar(
        backgroundColor: isDarkMode ? const Color(0xFF1A202C) : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: isDarkMode ? Colors.white : Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Review Case: ${diagnosis.id.substring(0, 6)}",
          style: const TextStyle(color: primaryBlue, fontWeight: FontWeight.bold),
        ),
        actions: [
          // Language Selector
          if (!_isTranslating)
            PopupMenuButton<String>(
              icon: const Icon(Icons.translate, color: primaryBlue),
              onSelected: _handleTranslation,
              itemBuilder: (context) => langProvider.languages.map((lang) => PopupMenuItem(
                value: lang,
                child: Text(lang, style: TextStyle(fontWeight: _currentLanguage == lang ? FontWeight.bold : FontWeight.normal)),
              )).toList(),
            )
          else
            const SizedBox(width: 48, height: 48, child: Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)))),
          
          StreamBuilder<Diagnosis?>(
            stream: DiagnosisService.getDiagnosisStream(diagnosis.id),
            builder: (context, snapshot) {
              final d = snapshot.data ?? diagnosis;
              final user = FirebaseAuth.instance.currentUser;
              final isBookmarked = d.bookmarkedBy.contains(user?.uid);
              return IconButton(
                icon: Icon(isBookmarked ? Icons.bookmark : Icons.bookmark_border, color: isBookmarked ? Colors.amber : primaryBlue),
                onPressed: () => DiagnosisService.toggleBookmark(d.id, user?.uid ?? ''),
              );
            }
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPatientInfoCard(diagnosis, isDarkMode, urgentRed),
                  const SizedBox(height: 24),
                  if (diagnosis.imageUrl.isNotEmpty) ...[
                    _buildUploadedScanCard(diagnosis.imageUrl, isDarkMode),
                    const SizedBox(height: 24),
                  ],
                  _buildAIAnalysisCard(diagnosis, isDarkMode, successGreen),
                  const SizedBox(height: 24),
                  _buildNotesInput(isDarkMode),
                  const SizedBox(height: 120), // Space for bottom actions
                ],
              ),
            ),
          ),
          if (_isSubmitting || _isTranslating)
            Container(
              color: Colors.black12,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
      bottomSheet: _buildBottomActions(successGreen, primaryBlue, diagnosis),
    );
  }

  Widget _buildPatientInfoCard(Diagnosis d, bool isDarkMode, Color urgentRed) {
    final info = d.patientInfo ?? {};
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E2633) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10)],
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: const Color(0xFFEBF8FF),
                child: Text(
                  (info['name'] ?? "P")[0].toUpperCase(),
                  style: const TextStyle(color: Color(0xFF3182CE), fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          info['name'] ?? "Patient",
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : const Color(0xFF2D3748)),
                        ),
                        const SizedBox(width: 8),
                        if (d.isEmergency)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: urgentRed.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                            child: Text("Urgent", style: TextStyle(color: urgentRed, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "${info['age'] ?? 'N/A'} yrs • ${d.scanType.toUpperCase()}",
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _buildInfoItem(Icons.location_on_outlined, "Village", info['village'] ?? "N/A"),
              const SizedBox(width: 40),
              _buildInfoItem(Icons.phone_outlined, "Contact", info['phone'] ?? "N/A"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
            Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF4A5568))),
          ],
        ),
      ],
    );
  }

  Widget _buildUploadedScanCard(String url, bool isDarkMode) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E2633) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.image_outlined, size: 20, color: Color(0xFF3182CE)),
              const SizedBox(width: 8),
              const Text("Uploaded Scan", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const Spacer(),
              TextButton.icon(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => Dialog(
                      backgroundColor: Colors.transparent,
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.network(url, fit: BoxFit.contain),
                          ),
                          Positioned(
                            right: 10, top: 10,
                            child: IconButton(
                              icon: const Icon(Icons.close, color: Colors.white, size: 30),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.zoom_in, size: 16),
                label: const Text("View Full", style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              url, 
              height: 250, 
              width: double.infinity, 
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 250,
                color: Colors.grey.shade100,
                child: const Center(child: Icon(Icons.broken_image_outlined, color: Colors.grey)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAIAnalysisCard(Diagnosis d, bool isDarkMode, Color successGreen) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E2633) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.smart_toy_outlined, size: 20, color: Color(0xFF3182CE)),
                  SizedBox(width: 8),
                  Text("AI Analysis", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.volume_up, size: 20, color: Color(0xFF3182CE)),
                    onPressed: () => _speak(_displayDiagnosis + (_displayMedication.isNotEmpty ? ". Suggested Treatment: $_displayMedication" : "")),
                  ),
                  if (d.aiConfidence != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: successGreen.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                      child: Text("${(d.aiConfidence! * 100).toInt()}% Confidence", style: TextStyle(color: successGreen, fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(_displayDiagnosis, style: TextStyle(fontSize: 14, color: isDarkMode ? Colors.white70 : Colors.grey.shade700, height: 1.5)),
          if (_displayMedication.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text("SUGGESTED TREATMENT", style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(_displayMedication, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primaryBlue)),
          ]
        ],
      ),
    );
  }

  Widget _buildNotesInput(bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E2633) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10)],
      ),
      child: TextField(
        controller: _notesController,
        maxLines: 3,
        decoration: const InputDecoration(
          labelText: "ASHA Review Notes",
          hintText: "Add your observations or instructions for the patient...",
          border: OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _buildBottomActions(Color successGreen, Color primaryBlue, Diagnosis d) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
      decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Color(0xFFEDF2F7)))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _handleApprove,
                  icon: const Icon(Icons.check, color: Colors.white),
                  label: const Text("Approve & Unlock", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(backgroundColor: successGreen, minimumSize: const Size(double.infinity, 55), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () => _makePhoneCall(d.patientInfo?['phone']),
                child: Container(
                  height: 55, width: 55,
                  decoration: BoxDecoration(color: primaryBlue, borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.phone, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _isSubmitting ? null : _handleReject,
            icon: const Icon(Icons.close, color: Colors.redAccent),
            label: const Text("Reject Case / Follow-up", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
