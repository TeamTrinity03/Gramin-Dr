import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'theme_provider.dart';
import 'settings_page.dart';
import 'core/responsive.dart';
import 'core/constants.dart';
import 'core/platform_utils.dart';

class ProfileView extends StatefulWidget {
  final VoidCallback? onBack;
  final VoidCallback? onUpdate;
  final String currentLang;
  final Map<String, Map<String, String>> localizedValues;

  const ProfileView({
    super.key,
    this.onBack,
    this.onUpdate,
    required this.currentLang,
    required this.localizedValues,
  });

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  bool _isUploading = false;

  String _t(String key) {
    return widget.localizedValues[widget.currentLang]?[key] ??
        widget.localizedValues['English']?[key] ??
        key;
  }

  Future<void> _pickAndUploadImage() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final Uint8List? imageBytes = await PlatformUtils.pickImageCrossplatform(
      source: ImageSource.gallery,
      maxWidth: 400,
      quality: 50,
    );

    if (imageBytes == null) return;

    setState(() => _isUploading = true);

    try {
      final storagePath = 'user_profiles/${user.uid}.jpg';
      final downloadUrl = await PlatformUtils.uploadBytesToStorage(
        storagePath: storagePath,
        bytes: imageBytes,
      );

      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({'profilePic': downloadUrl});
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text("Profile picture updated successfully!"), backgroundColor: AppColors.tealGreen)
        );
      }
    } catch (e) {
      debugPrint("Upload Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to upload image: $e"), backgroundColor: Colors.redAccent)
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    final isDesktop = ResponsiveLayout.isDesktop(context);
    final bgColor = isDarkMode ? AppColors.darkBg : const Color(0xFFF8FAFF);

    if (user == null) {
      return Scaffold(backgroundColor: bgColor, body: const Center(child: CircularProgressIndicator()));
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data?.data() == null) {
          return Scaffold(backgroundColor: bgColor, body: const Center(child: CircularProgressIndicator()));
        }
        final userData = snapshot.data!.data() as Map<String, dynamic>;
        final fullName = userData['fullName'] ?? "Ramesh Kumar";
        final profilePic = userData['profilePic'] as String?;
        final role = userData['role']?.toString().toUpperCase() == 'ASHA' ? "Chief Health Worker" : "General Health User";
        final age = userData['age'] ?? "34";
        final gender = userData['gender'] ?? "Male";
        final bloodGroup = userData['bloodGroup'] ?? "O+";
        
        return Scaffold(
          backgroundColor: bgColor,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new, size: 20, color: AppColors.primaryBlue),
              onPressed: widget.onBack,
            ),
            title: Text(_t('menu_profile'), style: TextStyle(color: AppColors.primaryBlue, fontWeight: FontWeight.bold, fontSize: 18)),
            centerTitle: true,
            actions: [
              IconButton(
                icon: Icon(Icons.notifications_none, color: AppColors.primaryBlue),
                onPressed: () {},
              ),
            ],
          ),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isDesktop ? 1000 : 600),
                child: isDesktop 
                  ? _buildDesktopLayout(fullName, role, profilePic, age, gender, bloodGroup, isDarkMode)
                  : _buildMobileLayout(fullName, role, profilePic, age, gender, bloodGroup, isDarkMode),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDesktopLayout(String fullName, String role, String? profilePic, String age, String gender, String bloodGroup, bool isDarkMode) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Column: Summary
        Expanded(
          flex: 4,
          child: Column(
            children: [
              _buildAvatarCard(fullName, role, profilePic),
              const SizedBox(height: 24),
              _buildStatsRow(isDarkMode),
            ],
          ),
        ),
        const SizedBox(width: 32),
        // Right Column: Details & Actions
        Expanded(
          flex: 6,
          child: Column(
            children: [
              _buildDetailsSection(age, gender, bloodGroup, isDarkMode),
              const SizedBox(height: 24),
              _buildMedicalOverviewSection(isDarkMode),
              const SizedBox(height: 32),
              _buildActionButtons(isDarkMode),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(String fullName, String role, String? profilePic, String age, String gender, String bloodGroup, bool isDarkMode) {
    return Column(
      children: [
        _buildAvatarCard(fullName, role, profilePic),
        const SizedBox(height: 32),
        _buildStatsRow(isDarkMode),
        const SizedBox(height: 32),
        _buildDetailsSection(age, gender, bloodGroup, isDarkMode),
        const SizedBox(height: 24),
        _buildMedicalOverviewSection(isDarkMode),
        const SizedBox(height: 32),
        _buildActionButtons(isDarkMode),
      ],
    );
  }

  Widget _buildAvatarCard(String fullName, String role, String? profilePic) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF38A899), width: 2),
              ),
              child: CircleAvatar(
                radius: 70,
                backgroundColor: Colors.grey.shade200,
                backgroundImage: profilePic != null ? NetworkImage(profilePic) : null,
                child: profilePic == null ? const Icon(Icons.person, size: 70, color: Colors.grey) : null,
              ),
            ),
            Positioned(
              bottom: 0,
              right: 4,
              child: GestureDetector(
                onTap: _pickAndUploadImage,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppColors.primaryBlue, shape: BoxShape.circle),
                  child: _isUploading 
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.edit, size: 18, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(fullName, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.verified_user_outlined, size: 16, color: Colors.grey),
            const SizedBox(width: 8),
            Text(role, style: const TextStyle(fontSize: 15, color: Colors.grey, fontWeight: FontWeight.w500)),
          ],
        ),
      ],
    );
  }

  Widget _buildStatsRow(bool isDarkMode) {
    return Row(
      children: [
        _buildStatCardExact("42", "TOTAL SCANS", isDarkMode),
        const SizedBox(width: 12),
        _buildStatCardExact("88", "HEALTH SCORE", isDarkMode),
        const SizedBox(width: 12),
        _buildStatCardExact("2d", "CHECKUP", isDarkMode),
      ],
    );
  }

  Widget _buildDetailsSection(String age, String gender, String bloodGroup, bool isDarkMode) {
    return Column(
      children: [
        _buildSectionTitle("PERSONAL DETAILS"),
        _buildDetailsBox([
          _buildDetailItem(Icons.calendar_today_outlined, "Age", age, isDarkMode),
          const Divider(height: 1, indent: 45),
          _buildDetailItem(Icons.people_outline, "Gender", gender, isDarkMode),
          const Divider(height: 1, indent: 45),
          _buildDetailItem(Icons.opacity, "Blood Group", bloodGroup, isDarkMode, valueColor: Colors.redAccent),
        ], isDarkMode),
      ],
    );
  }

  Widget _buildMedicalOverviewSection(bool isDarkMode) {
    return Column(
      children: [
        _buildSectionTitle("MEDICAL OVERVIEW"),
        _buildDetailsBox([
          _buildDetailItem(Icons.flag_outlined, "Primary Goal", "Prevention", isDarkMode, isBadge: true),
          const Divider(height: 1, indent: 45),
          _buildDetailItem(Icons.watch_outlined, "Linked Devices", "Apple Watch", isDarkMode),
        ], isDarkMode),
      ],
    );
  }

  Widget _buildActionButtons(bool isDarkMode) {
    return Column(
      children: [
        ElevatedButton.icon(
          onPressed: widget.onUpdate,
          icon: const Icon(Icons.edit_note, color: Colors.white),
          label: const Text("Edit Medical Profile", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            minimumSize: const Size(double.infinity, 60),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 4,
          ),
        ),
        const SizedBox(height: 24),
        _buildActionCard("Privacy Settings", Icons.settings_outlined, isDarkMode, showArrow: true, onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsPage()));
        }),
        const SizedBox(height: 16),
        _buildActionCard("Logout", Icons.logout, isDarkMode, titleColor: Colors.redAccent, iconColor: Colors.redAccent, onTap: () {
          Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
        }),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildStatCardExact(String value, String label, bool isDarkMode) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          color: isDarkMode ? AppColors.darkCardBg : Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: isDarkMode ? [] : [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15)],
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primaryBlue)),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 0.8)),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2)),
    );
  }

  Widget _buildDetailsBox(List<Widget> children, bool isDarkMode) {
    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? AppColors.darkCardBg : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: isDarkMode ? [] : [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15)],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDetailItem(IconData icon, String label, String value, bool isDarkMode, {Color? valueColor, bool isBadge = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.primaryBlue.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, size: 22, color: AppColors.primaryBlue),
          ),
          const SizedBox(width: 16),
          Text(label, style: const TextStyle(fontSize: 15, color: Colors.grey, fontWeight: FontWeight.w500)),
          const Spacer(),
          if (isBadge)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: const Color(0xFFC6F6D5), borderRadius: BorderRadius.circular(20)),
              child: Text(value, style: const TextStyle(fontSize: 13, color: Color(0xFF22543D), fontWeight: FontWeight.bold)),
            )
          else
            Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: valueColor ?? (isDarkMode ? Colors.white : Colors.black87))),
        ],
      ),
    );
  }

  Widget _buildActionCard(String title, IconData icon, bool isDarkMode, {Color? titleColor, Color? iconColor, bool showArrow = false, VoidCallback? onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          decoration: BoxDecoration(
            color: isDarkMode ? AppColors.darkCardBg : Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: isDarkMode ? [] : [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15)],
          ),
          child: Row(
            children: [
              Icon(icon, color: iconColor ?? (isDarkMode ? Colors.white70 : Colors.black54), size: 24),
              const SizedBox(width: 16),
              Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: titleColor ?? (isDarkMode ? Colors.white : Colors.black87))),
              const Spacer(),
              if (showArrow) const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
