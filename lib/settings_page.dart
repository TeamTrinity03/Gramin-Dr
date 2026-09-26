import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'theme_provider.dart';
import 'core/responsive.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _patientAlerts = true;
  bool _dailyReports = true;
  bool _profileVisibility = true;
  bool _anonymousSharing = false;

  @override
  Widget build(BuildContext context) {
    const Color primaryBlue = Color(0xFF005696);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final user = FirebaseAuth.instance.currentUser;
    final isDark = themeProvider.isDarkMode;
    final isDesktop = ResponsiveLayout.isDesktop(context);

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data?.data() == null) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final userData = snapshot.data!.data() as Map<String, dynamic>;
        final fullName = userData['fullName'] ?? "User";
        final role = userData['role'] ?? "General User";
        final profilePic = userData['profilePic'];

        return Scaffold(
          backgroundColor: isDark ? const Color(0xFF1A202C) : const Color(0xFFF8FAFF),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new, color: primaryBlue, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              "Settings",
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF2D3748),
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: isDesktop ? 800 : double.infinity),
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: isDesktop ? 40 : 20, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    // Profile Card
                    _buildProfileCard(fullName, role, profilePic, isDark),
                    const SizedBox(height: 40),

                    if (isDesktop)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSectionHeader("NOTIFICATIONS"),
                                _buildSettingsGroup(isDark, [
                                  _buildToggleItem(
                                    Icons.notifications_none_outlined,
                                    "Patient Alerts",
                                    "Real-time AI diagnosis alerts",
                                    _patientAlerts,
                                    (v) => setState(() => _patientAlerts = v),
                                    isDark,
                                  ),
                                  _buildToggleItem(
                                    Icons.access_time,
                                    "Daily Reports",
                                    "Summarized community health stats",
                                    _dailyReports,
                                    (v) => setState(() => _dailyReports = v),
                                    isDark,
                                  ),
                                ]),
                                const SizedBox(height: 30),
                                _buildSectionHeader("SECURITY"),
                                _buildSettingsGroup(isDark, [
                                  _buildLinkItem(Icons.fingerprint, "Biometric Unlock", "Use FaceID or Fingerprint", isDark),
                                  _buildLinkItem(Icons.lock_reset, "Change Password", "Last changed 3 months ago", isDark),
                                  _buildLinkItem(Icons.verified_user_outlined, "Two-Factor Auth", "Enabled", isDark, showTrailingText: true),
                                ]),
                              ],
                            ),
                          ),
                          const SizedBox(width: 40),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSectionHeader("PRIVACY & VISIBILITY"),
                                _buildSettingsGroup(isDark, [
                                  _buildToggleItem(
                                    Icons.visibility_outlined,
                                    "Profile Visibility",
                                    "Visible to local hospital networks",
                                    _profileVisibility,
                                    (v) => setState(() => _profileVisibility = v),
                                    isDark,
                                  ),
                                  _buildToggleItem(
                                    Icons.share_outlined,
                                    "Anonymous Data Sharing",
                                    "Contribute to regional health AI",
                                    _anonymousSharing,
                                    (v) => setState(() => _anonymousSharing = v),
                                    isDark,
                                  ),
                                ]),
                                const SizedBox(height: 40),
                                _buildFooterActions(primaryBlue),
                              ],
                            ),
                          ),
                        ],
                      )
                    else ...[
                      _buildSectionHeader("NOTIFICATIONS"),
                      _buildSettingsGroup(isDark, [
                        _buildToggleItem(Icons.notifications_none_outlined, "Patient Alerts", "Real-time AI diagnosis alerts", _patientAlerts, (v) => setState(() => _patientAlerts = v), isDark),
                        _buildToggleItem(Icons.access_time, "Daily Reports", "Summarized community health stats", _dailyReports, (v) => setState(() => _dailyReports = v), isDark),
                      ]),
                      const SizedBox(height: 25),
                      _buildSectionHeader("PRIVACY & VISIBILITY"),
                      _buildSettingsGroup(isDark, [
                        _buildToggleItem(Icons.visibility_outlined, "Profile Visibility", "Visible to local hospital networks", _profileVisibility, (v) => setState(() => _profileVisibility = v), isDark),
                        _buildToggleItem(Icons.share_outlined, "Anonymous Data Sharing", "Contribute to regional health AI", _anonymousSharing, (v) => setState(() => _anonymousSharing = v), isDark),
                      ]),
                      const SizedBox(height: 25),
                      _buildSectionHeader("SECURITY"),
                      _buildSettingsGroup(isDark, [
                        _buildLinkItem(Icons.fingerprint, "Biometric Unlock", "Use FaceID or Fingerprint", isDark),
                        _buildLinkItem(Icons.lock_reset, "Change Password", "Last changed 3 months ago", isDark),
                        _buildLinkItem(Icons.verified_user_outlined, "Two-Factor Auth", "Enabled", isDark, showTrailingText: true),
                      ]),
                      const SizedBox(height: 40),
                      _buildFooterActions(primaryBlue),
                    ],

                    const SizedBox(height: 60),
                    const Center(child: Text("GRAMIN VAIDYA V2.0.0 (STABLE)", style: TextStyle(color: Colors.grey, fontSize: 10, letterSpacing: 2))),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFooterActions(Color primaryBlue) {
    return Column(
      children: [
        OutlinedButton.icon(
          onPressed: () {},
          icon: const Icon(Icons.help_outline, size: 20),
          label: const Text("Support Center", style: TextStyle(fontWeight: FontWeight.bold)),
          style: OutlinedButton.styleFrom(
            foregroundColor: primaryBlue,
            side: const BorderSide(color: Color(0xFFE2E8F0)),
            minimumSize: const Size(double.infinity, 55),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false),
          icon: const Icon(Icons.logout, color: Colors.white, size: 20),
          label: const Text("Sign Out", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFED7D7).withValues(alpha: 0.8),
            foregroundColor: const Color(0xFFC53030),
            elevation: 0,
            minimumSize: const Size(double.infinity, 55),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileCard(String name, String role, String? profilePic, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2D3748) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: Colors.grey.shade200,
                backgroundImage: profilePic != null ? NetworkImage(profilePic) : null,
                onBackgroundImageError: profilePic != null ? (e, s) => debugPrint("Profile Image Error") : null,
                child: profilePic == null ? const Icon(Icons.person, size: 30, color: Colors.grey) : null,
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
                  child: const Icon(Icons.check, size: 10, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF2D3748),
                  ),
                ),
                Text(
                  role,
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const Text(
                  "• UP-23",
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.blue),
            onPressed: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 5, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _buildSettingsGroup(bool isDark, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2D3748) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildToggleItem(IconData icon, String title, String subtitle, bool value, Function(bool) onChanged, bool isDark) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF005696), size: 22),
      title: Text(
        title,
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isDark ? Colors.white : const Color(0xFF2D3748)),
      ),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: const Color(0xFF38A899),
      ),
    );
  }

  Widget _buildLinkItem(IconData icon, String title, String subtitle, bool isDark, {bool showTrailingText = false}) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF005696), size: 22),
      title: Text(
        title,
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isDark ? Colors.white : const Color(0xFF2D3748)),
      ),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 11, color: showTrailingText ? Colors.green : Colors.grey)),
      trailing: const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
      onTap: () {},
    );
  }
}
