import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme_provider.dart';
import '../core/responsive.dart';

class ReviewDraftSheet extends StatefulWidget {
  final String patientName;
  const ReviewDraftSheet({super.key, required this.patientName});

  @override
  State<ReviewDraftSheet> createState() => _ReviewDraftSheetState();
}

class _ReviewDraftSheetState extends State<ReviewDraftSheet> {
  // To track which ones are "Edited"
  final Map<String, bool> _editedState = {
    'Home Remedies': true,
  };

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    const Color tealGreen = Color(0xFF38A899);
    final isDesktop = ResponsiveLayout.isDesktop(context);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 600 : double.infinity),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.9,
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1A202C) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Text(
                        "Review Draft",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                    TextButton(
                      onPressed: () {},
                      child: const Text("Reset", style: TextStyle(color: Color(0xFF3182CE), fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
              
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "AI Recommendation",
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Review and modify the AI-generated assessment before finalizing.",
                        style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.5),
                      ),
                      const SizedBox(height: 30),
                      
                      _buildReviewItem(
                        "Diagnosis",
                        Icons.medical_services_outlined,
                        isEdited: _editedState['Diagnosis'] ?? false,
                      ),
                      _buildReviewItem(
                        "Home Remedies",
                        Icons.local_hospital_outlined,
                        isEdited: _editedState['Home Remedies'] ?? false,
                        isSelection: true,
                      ),
                      _buildReviewItem(
                        "Medicine Advice",
                        Icons.medication_outlined,
                        isEdited: _editedState['Medicine Advice'] ?? false,
                      ),
                      _buildReviewItem(
                        "Precautions",
                        Icons.warning_amber_rounded,
                        isEdited: _editedState['Precautions'] ?? false,
                      ),
                      _buildReviewItem(
                        "Lifestyle Advice",
                        Icons.self_improvement_outlined,
                        isEdited: _editedState['Lifestyle Advice'] ?? false,
                      ),
                      _buildReviewItem(
                        "Emergency Warning",
                        Icons.emergency_outlined,
                        isEdited: _editedState['Emergency Warning'] ?? false,
                        isEmergency: true,
                      ),
                      _buildReviewItem(
                        "Additional Notes",
                        Icons.note_add_outlined,
                        isEdited: _editedState['Additional Notes'] ?? false,
                      ),
                      
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
              
              // Footer
              Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  width: double.infinity,
                  height: 55,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: tealGreen,
                  ),
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.send, color: Colors.white, size: 18),
                        SizedBox(width: 12),
                        Text(
                          "Send Corrected Recommendation",
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReviewItem(
    String title,
    IconData icon, {
    bool isEdited = false,
    bool isEmergency = false,
    bool isSelection = false,
  }) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: isSelection 
          ? Border.all(color: const Color(0xFF38A899), width: 1.5)
          : Border.all(color: Colors.grey.withValues(alpha: 0.1), width: 1),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: isEmergency ? Colors.red : (isSelection ? const Color(0xFF38A899) : Colors.black87),
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isEmergency ? Colors.red.shade800 : (isSelection ? const Color(0xFF38A899) : (isDarkMode ? Colors.white : Colors.black87)),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isEdited ? const Color(0xFFC6F6D5) : const Color(0xFFEDF2F7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  isEdited ? Icons.edit : Icons.smart_toy_outlined,
                  size: 12,
                  color: isEdited ? const Color(0xFF2F855A) : const Color(0xFF4A5568),
                ),
                const SizedBox(width: 4),
                Text(
                  isEdited ? "Edited" : "AI Draft",
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isEdited ? const Color(0xFF2F855A) : const Color(0xFF4A5568),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
