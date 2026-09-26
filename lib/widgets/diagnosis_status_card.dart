import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../models/diagnosis.dart';
import '../theme_provider.dart';

class DiagnosisStatusCard extends StatelessWidget {
  final Diagnosis diagnosis;

  const DiagnosisStatusCard({
    super.key,
    required this.diagnosis,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    return Card(
      margin: const EdgeInsets.only(bottom: 20),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      color: isDark ? AppColors.darkCardBg : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Header: Scan Type + Status Badge
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withAlpha(25),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _getScanIcon(diagnosis.scanType),
                          color: AppColors.primaryBlue,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "${diagnosis.scanType.toUpperCase()} REPORT",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                            Text(
                              _formatDate(diagnosis.createdAt),
                              style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _buildStatusBadge(diagnosis.status),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 12),

            // Scan Image Preview & AI Diagnosis
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (diagnosis.imageUrl.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      diagnosis.imageUrl,
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        width: 80,
                        height: 80,
                        color: Colors.grey.shade200,
                        child: const Icon(Icons.medical_information, color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "AI Initial Observation:",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        diagnosis.aiDiagnosis,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.3,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Medication Section (Locked / Unlocked based on ASHA Call Verification status)
            if (diagnosis.isPendingCall)
              _buildLockedMedicationBox(isDark)
            else if (diagnosis.isApproved)
              _buildUnlockedMedicationBox(isDark)
            else if (diagnosis.isRejected)
              _buildRejectedBox(isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg = AppColors.pendingYellow;
    String label = "Pending";

    if (status == DiagnosisStatus.approved) {
      bg = AppColors.approvedGreen;
      label = "Approved";
    } else if (status == DiagnosisStatus.rejected) {
      bg = AppColors.rejectedRed;
      label = "Follow-up";
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg.withAlpha(20),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: bg.withAlpha(50)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            status == DiagnosisStatus.approved
                ? Icons.check_circle
                : (status == DiagnosisStatus.rejected ? Icons.error : Icons.phone_callback),
            color: bg,
            size: 12,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: bg,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLockedMedicationBox(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.pendingYellow.withAlpha(10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.pendingYellow.withAlpha(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_outline, color: AppColors.pendingYellow, size: 16),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  "Treatment Info Locked",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.pendingYellow,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            "ASHA worker will verify your symptoms via call to unlock details.",
            style: TextStyle(
              fontSize: 11,
              height: 1.3,
              color: isDark ? Colors.white60 : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnlockedMedicationBox(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.approvedGreen.withAlpha(10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.approvedGreen.withAlpha(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_user_outlined, color: AppColors.approvedGreen, size: 16),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  "Medication (ASHA Approved)",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.approvedGreen,
                    fontSize: 12,
                  ),
                ),
              ),
              if (diagnosis.verificationMethod == VerificationMethod.call)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.approvedGreen.withAlpha(20),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.call, size: 8, color: AppColors.approvedGreen),
                      SizedBox(width: 4),
                      Text("Verified",
                          style: TextStyle(
                              fontSize: 9, color: AppColors.approvedGreen, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            diagnosis.medicationRecommendation ?? "Consult with ASHA worker for medication.",
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.3,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          if (diagnosis.ashaReviewNotes != null &&
              diagnosis.ashaReviewNotes!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              "Notes: ${diagnosis.ashaReviewNotes}",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: Colors.grey.shade500,
              ),
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildRejectedBox(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.rejectedRed.withAlpha(10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.rejectedRed.withAlpha(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.report_problem_outlined, color: AppColors.rejectedRed, size: 16),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  "Physical Check-up Required",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.rejectedRed,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            diagnosis.ashaReviewNotes ?? "Please visit the nearest clinic for a physical examination.",
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: isDark ? Colors.white60 : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  IconData _getScanIcon(String scanType) {
    switch (scanType.toLowerCase()) {
      case 'eye':
        return Icons.remove_red_eye;
      case 'skin':
        return Icons.grid_view_rounded;
      case 'oral':
        return Icons.face_retouching_natural;
      case 'ear':
        return Icons.hearing;
      default:
        return Icons.medical_services;
    }
  }

  String _formatDate(DateTime dt) {
    return "${dt.day}/${dt.month}/${dt.year} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
  }
}
