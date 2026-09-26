import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/constants.dart';
import '../core/responsive.dart';
import '../models/diagnosis.dart';
import '../services/diagnosis_service.dart';
import '../theme_provider.dart';

class AshaCallVerificationDashboard extends StatefulWidget {
  const AshaCallVerificationDashboard({super.key});

  @override
  State<AshaCallVerificationDashboard> createState() =>
      _AshaCallVerificationDashboardState();
}

class _AshaCallVerificationDashboardState
    extends State<AshaCallVerificationDashboard> {
  Diagnosis? _selectedDiagnosis;
  final TextEditingController _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _makePhoneCall(String phoneNumber) async {
    if (phoneNumber.isEmpty) return;
    final Uri url = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not launch phone call to $phoneNumber')),
        );
      }
    }
  }

  void _showConfirmDialog(Diagnosis diagnosis) {
    _notesController.clear();
    showDialog(
      context: context,
      builder: (context) {
        final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
        return AlertDialog(
          backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              Icon(Icons.verified, color: AppColors.approvedGreen),
              const SizedBox(width: 10),
              const Text("Confirm Call Verification"),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Verify that you have called ${diagnosis.patientInfo?['name'] ?? 'the patient'} and confirmed their symptoms.",
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _notesController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: "ASHA Call Review Notes (Optional)",
                  hintText: "Enter details confirmed during phone call...",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: isDark ? AppColors.darkCardBg : AppColors.lightBg,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(context);
                try {
                  await DiagnosisService.confirmCallVerification(
                    diagnosisId: diagnosis.id,
                    reviewNotes: _notesController.text.trim(),
                    verificationMethod: VerificationMethod.call,
                  );
                  if (context.mounted) {
                    setState(() {
                      _selectedDiagnosis = null;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Diagnosis verified & approved via Call! Medication unlocked for patient."),
                        backgroundColor: AppColors.approvedGreen,
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Error confirming verification: $e")),
                    );
                  }
                }
              },
              icon: const Icon(Icons.check_circle, color: Colors.white),
              label: const Text("Confirm & Unlock Medication", style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.approvedGreen,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showRejectDialog(Diagnosis diagnosis) {
    _notesController.clear();
    showDialog(
      context: context,
      builder: (context) {
        final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
        return AlertDialog(
          backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              Icon(Icons.cancel, color: AppColors.rejectedRed),
              const SizedBox(width: 10),
              const Text("Reject / Issue Follow-up"),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Provide a reason for rejecting or requesting in-person clinic visit."),
              const SizedBox(height: 16),
              TextField(
                controller: _notesController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: "Reason / Recommendation",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: isDark ? AppColors.darkCardBg : AppColors.lightBg,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                if (_notesController.text.trim().isEmpty) return;
                Navigator.pop(context);
                try {
                  await DiagnosisService.rejectDiagnosis(
                    diagnosisId: diagnosis.id,
                    reasonNotes: _notesController.text.trim(),
                  );
                  if (context.mounted) {
                    setState(() {
                      _selectedDiagnosis = null;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Diagnosis rejected with follow-up notes."),
                        backgroundColor: AppColors.rejectedRed,
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Error: $e")),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.rejectedRed),
              child: const Text("Reject Case", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    return StreamBuilder<List<Diagnosis>>(
      stream: DiagnosisService.getCallVerificationQueueStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final queue = snapshot.data ?? [];

        if (queue.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.phone_callback_rounded,
                  size: 64,
                  color: isDark ? Colors.grey.shade600 : Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  "No Pending Call Verifications",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : AppColors.primaryBlue,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "All patient scan submissions have been reviewed.",
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        // Default select first case if none selected or selected was removed
        if (_selectedDiagnosis == null ||
            !queue.any((d) => d.id == _selectedDiagnosis!.id)) {
          _selectedDiagnosis = queue.first;
        }

        return ResponsiveLayout(
          mobile: _buildMobileQueue(queue, isDark),
          desktop: _buildDesktopSplitPane(queue, isDark),
        );
      },
    );
  }

  Widget _buildMobileQueue(List<Diagnosis> queue, bool isDark) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: queue.length,
      itemBuilder: (context, index) {
        final item = queue[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          color: isDark ? AppColors.darkCardBg : Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCaseHeader(item, isDark),
                const Divider(height: 24),
                _buildCaseBody(item, isDark),
                const SizedBox(height: 16),
                _buildActionButtons(item),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDesktopSplitPane(List<Diagnosis> queue, bool isDark) {
    return Row(
      children: [
        // Left Column: Queue List (Width 360)
        Container(
          width: 380,
          decoration: BoxDecoration(
            border: Border(right: BorderSide(color: Colors.grey.withAlpha(30))),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Icon(Icons.phone_in_talk, color: AppColors.primaryBlue),
                    const SizedBox(width: 10),
                    Text(
                      "Call Verification Queue (${queue.length})",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isDark ? Colors.white : AppColors.primaryBlue,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  itemCount: queue.length,
                  itemBuilder: (context, index) {
                    final item = queue[index];
                    final isSelected = item.id == _selectedDiagnosis?.id;

                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryBlue.withAlpha(isDark ? 50 : 25)
                            : (isDark ? AppColors.darkCardBg : Colors.white),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primaryBlue
                              : Colors.transparent,
                        ),
                      ),
                      child: ListTile(
                        onTap: () => setState(() => _selectedDiagnosis = item),
                        contentPadding: const EdgeInsets.all(12),
                        leading: CircleAvatar(
                          backgroundColor: item.isEmergency
                              ? AppColors.emergencyRed.withAlpha(30)
                              : AppColors.primaryBlue.withAlpha(30),
                          child: Icon(
                            item.isEmergency ? Icons.warning_amber : Icons.person,
                            color: item.isEmergency
                                ? AppColors.emergencyRed
                                : AppColors.primaryBlue,
                          ),
                        ),
                        title: Text(
                          item.patientInfo?['name'] ?? 'Unknown Patient',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Scan: ${item.scanType.toUpperCase()} • ID: ${item.id.substring(0, 6)}",
                              style: const TextStyle(fontSize: 12),
                            ),
                            Text(
                              "Phone: ${item.patientInfo?['phone'] ?? 'N/A'}",
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.pendingYellow.withAlpha(30),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            "Pending Call",
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.pendingYellow,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),

        // Right Column: Detailed Verification Panel
        Expanded(
          child: _selectedDiagnosis == null
              ? const Center(child: Text("Select a case to verify"))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(32),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCardBg : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(10),
                          blurRadius: 20,
                        )
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildCaseHeader(_selectedDiagnosis!, isDark),
                        const SizedBox(height: 24),
                        const Divider(),
                        const SizedBox(height: 24),
                        _buildCaseBody(_selectedDiagnosis!, isDark),
                        const SizedBox(height: 32),
                        _buildActionButtons(_selectedDiagnosis!),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildCaseHeader(Diagnosis item, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withAlpha(25),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.person, color: AppColors.primaryBlue, size: 28),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.patientInfo?['name'] ?? 'Patient Name',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                Text(
                  "Village: ${item.patientInfo?['village'] ?? 'N/A'} • Age: ${item.patientInfo?['age'] ?? 'N/A'}",
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                ),
              ],
            ),
          ],
        ),
        if (item.isEmergency)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.emergencyRed.withAlpha(30),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.emergencyRed),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning, color: AppColors.emergencyRed, size: 18),
                SizedBox(width: 6),
                Text(
                  "EMERGENCY CASE",
                  style: TextStyle(
                    color: AppColors.emergencyRed,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCaseBody(Diagnosis item, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Phone Call Highlight Box
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.infoBlue.withAlpha(20),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.infoBlue.withAlpha(60)),
          ),
          child: Row(
            children: [
              Icon(Icons.phone_in_talk, color: AppColors.infoBlue, size: 32),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Patient Contact Number",
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.infoBlue),
                    ),
                    Text(
                      item.patientInfo?['phone'] ?? 'No Phone Number',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _makePhoneCall(item.patientInfo?['phone'] ?? ''),
                icon: const Icon(Icons.call, color: Colors.white, size: 18),
                label: const Text("Call Patient", style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.infoBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Scan Image Preview & AI Diagnosis
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (item.imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  item.imageUrl,
                  width: 140,
                  height: 140,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stack) => Container(
                    width: 140,
                    height: 140,
                    color: Colors.grey.shade300,
                    child: const Icon(Icons.broken_image, size: 40),
                  ),
                ),
              ),
            if (item.imageUrl.isNotEmpty) const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "AI Analysis (${item.scanType.toUpperCase()} SCAN)",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.aiDiagnosis,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                  if (item.aiConfidence != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      "Model Confidence: ${(item.aiConfidence! * 100).toStringAsFixed(1)}%",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ]
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButtons(Diagnosis item) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _showRejectDialog(item),
            icon: Icon(Icons.close, color: AppColors.rejectedRed),
            label: const Text("Reject / Follow-up",
                style: TextStyle(color: AppColors.rejectedRed)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(color: AppColors.rejectedRed),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _showConfirmDialog(item),
            icon: const Icon(Icons.check_circle, color: Colors.white),
            label: const Text("Confirm Verification",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: AppColors.approvedGreen,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ),
      ],
    );
  }
}
