import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'profile_view.dart';
import 'language_provider.dart';
import 'theme_provider.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'core/responsive.dart';
import 'models/diagnosis.dart';
import 'services/diagnosis_service.dart';
import 'patient_report_review_page.dart';
import 'widgets/diagnosis_status_card.dart';
import 'ai_service.dart';
import 'ai_chat_widget.dart';
import 'ai_scan_progress_page.dart';
import 'widgets/chat_prompt_dialog.dart';
import 'package:gramin_vaidya/core/constants.dart';
import 'package:gramin_vaidya/settings_page.dart';
import 'package:gramin_vaidya/help_page.dart';
import 'package:gramin_vaidya/contact_page.dart';
import 'package:gramin_vaidya/faq_page.dart';
import 'package:gramin_vaidya/history_page.dart';
import 'package:gramin_vaidya/saved_items_page.dart';
import 'package:gramin_vaidya/language_selection_page.dart';
import 'package:flutter_tts/flutter_tts.dart';

class AshaHomeScreen extends StatefulWidget {
  const AshaHomeScreen({super.key});

  @override
  State<AshaHomeScreen> createState() => _AshaHomeScreenState();
}

class _AshaHomeScreenState extends State<AshaHomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;
  int _currentProfileStep = 1;
  bool _isProfileCompleted = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _symptomPromptController = TextEditingController();
  final TextEditingController _aiAssistantController = TextEditingController();
  final List<Map<String, String>> _aiConversationHistory = [];
  final SpeechToText _speechToText = SpeechToText();
  String? _selectedGender;


  String _t(String key) {
    return Provider.of<LanguageProvider>(context, listen: false).translate(key);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _mobileController.dispose();
    _addressController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _symptomPromptController.dispose();
    _aiAssistantController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _checkProfileStatus();
    _initSpeech();
  }

  void _initSpeech() async {
    await _speechToText.initialize(
      onError: (val) => debugPrint('Speech Error: $val'),
      onStatus: (val) => debugPrint('Speech Status: $val'),
    );
    setState(() {});
  }


  Future<void> _checkProfileStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        if (mounted) {
          setState(() {
            _isProfileCompleted = data['profileCompleted'] ?? false;
            _nameController.text = data['fullName'] ?? '';
            _ageController.text = data['age'] ?? '';
            _mobileController.text = data['mobile'] ?? '';
            _addressController.text = data['address'] ?? '';
            _heightController.text = data['height'] ?? '';
            _weightController.text = data['weight'] ?? '';
            _selectedGender = data['gender'];
          });
        }
      }
    } catch (e) { debugPrint("Error: $e"); }
  }

  Future<void> _saveProfileToFirestore() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'fullName': _nameController.text.trim(),
        'age': _ageController.text.trim(),
        'gender': _selectedGender ?? '',
        'mobile': _mobileController.text.trim(),
        'address': _addressController.text.trim(),
        'height': _heightController.text.trim(),
        'weight': _weightController.text.trim(),
        'profileCompleted': true,
      });
      setState(() { _isProfileCompleted = true; });
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"))); }
  }

  Future<void> _handleUpdateProfile() async {
    await _checkProfileStatus();
    setState(() { _isProfileCompleted = false; _currentProfileStep = 1; });
  }

  @override
  Widget build(BuildContext context) {
    final currentLang = Provider.of<LanguageProvider>(context).selectedLanguage;
    final isDesktop = ResponsiveLayout.isDesktop(context);
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;

    if (isDesktop) {
      return Scaffold(
        key: _scaffoldKey,
        backgroundColor: isDarkMode ? const Color(0xFF1A202C) : const Color(0xFFF0F7FF),
        body: Row(
          children: [
            _buildSidebar(currentLang),
            Expanded(
              child: Column(
                children: [
                  _buildTopBar(currentLang),
                  Expanded(child: _buildHomeView(currentLang)),
                ],
              ),
            ),
            _buildUrgentAlertsPanel(currentLang, isScrollable: true),
          ],
        ),
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: isDarkMode ? const Color(0xFF121212) : const Color(0xFFF8FAFF),
      drawer: _buildDrawer(currentLang),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Color(0xFF4A5568)),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text("Gramin Dr", style: TextStyle(color: Color(0xFF005696), fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(child: _buildBody(currentLang)),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF4FD1C5),
        unselectedItemColor: Colors.grey,
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.auto_graph_rounded), label: 'AI'),
          BottomNavigationBarItem(icon: Icon(Icons.assignment_outlined), label: 'Reports'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildSidebar(String currentLang) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final user = FirebaseAuth.instance.currentUser;

    return Container(
      width: 260,
      color: isDarkMode ? const Color(0xFF1E2633) : Colors.white,
      child: Column(
        children: [
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
            builder: (context, snapshot) {
              final userData = snapshot.data?.data() as Map<String, dynamic>?;
              final fullName = userData?['fullName'] ?? "ASHA Worker";
              final profilePic = userData?['profilePic'] as String?;
              return Padding(
                padding: const EdgeInsets.all(24.0),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundImage: profilePic != null ? NetworkImage(profilePic) : null,
                      child: profilePic == null ? const Icon(Icons.person, size: 20) : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(fullName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDarkMode ? Colors.white : Colors.black87), maxLines: 1, overflow: TextOverflow.ellipsis),
                          const Text("ASHA WORKER", style: TextStyle(color: Color(0xFF38A899), fontWeight: FontWeight.bold, fontSize: 10)),
                        ],
                      ),
                    ),
                    const Icon(Icons.close, size: 16, color: Colors.grey),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildSidebarSectionTitle(_t('menu_account')),
                _buildSidebarItem(Icons.person_outline, _t('menu_profile'), () => setState(() => _selectedIndex = 3)),
                _buildSidebarItem(Icons.edit_note, _t('menu_edit_profile'), () => setState(() { _isProfileCompleted = false; _currentProfileStep = 1; _selectedIndex = 3; })),
                _buildSidebarItem(Icons.settings_outlined, _t('menu_settings'), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsPage()))),
                _buildSidebarSectionTitle(_t('menu_personalization')),
                _buildSidebarItem(Icons.language, _t('menu_language'), () => _showLanguagePicker(context, Provider.of<LanguageProvider>(context, listen: false))),
                _buildSidebarItem(
                  themeProvider.isDarkMode ? Icons.dark_mode_outlined : Icons.light_mode_outlined, _t('menu_theme'), 
                  () => themeProvider.toggleTheme(!themeProvider.isDarkMode),
                  trailing: Switch(
                    value: themeProvider.isDarkMode,
                    onChanged: (v) => themeProvider.toggleTheme(v),
                    activeThumbColor: Colors.white,
                    activeTrackColor: const Color(0xFF4FD1C5),
                  ),
                ),
                _buildSidebarSectionTitle(_t('menu_user_content')),
                _buildSidebarItem(Icons.bookmark_border, _t('menu_saved'), () => setState(() => _selectedIndex = 7)),
                _buildSidebarItem(Icons.history, _t('menu_history'), () => setState(() => _selectedIndex = 6)),
                _buildSidebarSectionTitle(_t('menu_support')),
                _buildSidebarItem(Icons.help_outline, _t('menu_help'), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const HelpPage()))),
                _buildSidebarItem(Icons.mail_outline, _t('menu_contact'), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ContactPage()))),
                _buildSidebarItem(Icons.description_outlined, _t('menu_faq'), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const FAQPage()))),
                _buildSidebarItem(Icons.privacy_tip_outlined, "Privacy Policy", () {}),
                _buildSidebarItem(Icons.info_outline, "About Gramin Dr", () {}),
                _buildSidebarItem(Icons.gavel_outlined, "Terms & Conditions", () {}),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Container(
              width: double.infinity,
              height: 48,
              decoration: BoxDecoration(color: const Color(0xFFFFE8E8), borderRadius: BorderRadius.circular(12)),
              child: TextButton.icon(
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.clear();
                  if (mounted) {
                    Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
                  }
                },
                icon: const Icon(Icons.logout, color: Colors.redAccent, size: 18),
                label: Text(_t('logout'), style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 6, top: 16),
      child: Text(title, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 1)),
    );
  }

  Widget _buildSidebarItem(IconData icon, String label, VoidCallback onTap, {Widget? trailing, Color? iconColor}) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    return Material(
      color: Colors.transparent,
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: iconColor ?? Colors.grey, size: 20),
        title: Text(label, style: TextStyle(color: isDarkMode ? Colors.white70 : Colors.black87, fontSize: 13, fontWeight: FontWeight.w500)),
        trailing: trailing ?? const Icon(Icons.chevron_right, color: Colors.grey, size: 14),
        dense: true,
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _buildTopBar(String lang) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_t('village_overview'), 
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : Colors.black87),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(_t('real_time_monitoring'), 
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          IconButton(
            icon: Icon(Icons.notifications_none, color: isDarkMode ? Colors.white70 : AppColors.primaryBlue),
            onPressed: () {},
          ),
          const SizedBox(width: 24),
          _buildNavButton(0, _t('nav_home'), Icons.home_outlined),
          _buildNavButton(1, _t('nav_ai'), Icons.psychology_outlined),
          _buildNavButton(2, _t('nav_reports'), Icons.description_outlined),
          _buildNavButton(3, _t('nav_profile'), Icons.person_outline),
          const SizedBox(width: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: const Color(0xFFE6FFFA), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFB2F5EA))),
            child: const Row(children: [Icon(Icons.circle, color: Color(0xFF38A169), size: 6), SizedBox(width: 8), Text("System Online", style: TextStyle(color: Color(0xFF2C7A7B), fontWeight: FontWeight.bold, fontSize: 11))]),
          ),
        ],
      ),
    );
  }

  Widget _buildNavButton(int index, String label, IconData icon) {
    final isSelected = _selectedIndex == index;
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    final activeColor = const Color(0xFF4FD1C5);
    final inactiveColor = isDarkMode ? Colors.white70 : Colors.grey;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0),
      child: InkWell(
        onTap: () => setState(() => _selectedIndex = index),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: isSelected ? activeColor : inactiveColor, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? activeColor : inactiveColor,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUrgentAlertsPanel(String lang, {bool isScrollable = true}) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('diagnoses')
          .where('isEmergency', isEqualTo: true)
          .where('status', isEqualTo: DiagnosisStatus.pendingCall)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint("Urgent Alerts Error: ${snapshot.error}");
          return Container(
            padding: const EdgeInsets.all(16),
            child: const Text("Error loading emergency alerts.", style: TextStyle(color: Colors.red, fontSize: 11)),
          );
        }
        final List<Widget> alertCards = [];
        
        if (snapshot.hasData) {
          final docs = snapshot.data!.docs.toList();
          // Sort in-memory to avoid index requirement
          docs.sort((a, b) {
            final aTime = (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp? ?? Timestamp.now();
            final bTime = (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp? ?? Timestamp.now();
            return bTime.compareTo(aTime);
          });

          for (var doc in docs) {
            final d = Diagnosis.fromFirestore(doc);
            final info = d.patientInfo ?? {};
            alertCards.add(_buildAlertCard(
              type: "${d.scanType.toUpperCase()} ALERT",
              patient: info['name'] ?? "Unknown",
              desc: d.aiDiagnosis,
              time: _formatTimeAgo(d.createdAt),
              color: Colors.red,
              showAction: true,
              diagnosis: d,
            ));
            alertCards.add(const SizedBox(height: 16));
          }
        }

        if (alertCards.isEmpty) {
          alertCards.add(Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text("No active emergency alerts.", style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
          ));
        }

        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 18), const SizedBox(width: 8), Text(_t('urgent_alerts'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDarkMode ? Colors.white : Colors.black87))]),
            const SizedBox(height: 20),
            ...alertCards,
            const SizedBox(height: 20),
            _buildCommunityInsights(),
          ],
        );

        return Container(
          width: isScrollable ? 300 : double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: isDarkMode ? const Color(0xFF1E2633) : const Color(0xFFF7FAFC), border: Border(left: BorderSide(color: Colors.grey.withAlpha(30)))),
          child: isScrollable ? SingleChildScrollView(child: content) : content,
        );
      }
    );
  }

  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return "${diff.inMinutes} mins ago";
    if (diff.inHours < 24) return "${diff.inHours} hours ago";
    return "${diff.inDays} days ago";
  }

  Widget _buildAlertCard({required String type, required String patient, required String desc, required String time, required Color color, bool showAction = false, Diagnosis? diagnosis}) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: isDarkMode ? const Color(0xFF2D3748) : Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withAlpha(5), blurRadius: 10, offset: const Offset(0, 4))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(type, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 9, letterSpacing: 0.5)), Text(time, style: const TextStyle(color: Colors.grey, fontSize: 9))]),
          const SizedBox(height: 8),
          Text(patient, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDarkMode ? Colors.white : Colors.black87)),
          const SizedBox(height: 6),
          Text(desc, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(color: isDarkMode ? Colors.white70 : Colors.grey.shade700, fontSize: 11, height: 1.4)),
          const SizedBox(height: 12),
          if (showAction && diagnosis != null)
            ElevatedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => PatientReportReviewPage(diagnosis: diagnosis))),
              icon: const Icon(Icons.rate_review_outlined, size: 14, color: Colors.white),
              label: Text(_t('start_review'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10)),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, minimumSize: const Size(double.infinity, 36), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            )
          else
             Row(children: [
               Expanded(child: OutlinedButton(onPressed: () {}, style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFFE2E8F0)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), padding: EdgeInsets.zero, minimumSize: const Size(0, 32)), child: Text(_t('action'), style: const TextStyle(fontSize: 10, color: Color(0xFF2C7A7B))))),
               const SizedBox(width: 8),
               Expanded(child: ElevatedButton(onPressed: () {}, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF38A899), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), padding: EdgeInsets.zero, elevation: 0, minimumSize: const Size(0, 32)), child: const Text("Consult", style: TextStyle(fontSize: 10, color: Colors.white)))),
             ])
        ],
      ),
    );
  }

  Widget _buildCommunityInsights() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF38A899), Color(0xFF2C7A7B)]), borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_t('community_insights'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 6),
          Text(_t('impact_text'), style: const TextStyle(color: Colors.white70, fontSize: 10, height: 1.4)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _generateVillageReport,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.white, minimumSize: const Size(double.infinity, 32), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            child: Text(_t('generate_report'), style: const TextStyle(color: Color(0xFF2C7A7B), fontWeight: FontWeight.bold, fontSize: 10)),
          ),
        ],
      ),
    );
  }

  void _generateVillageReport() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final snapshot = await FirebaseFirestore.instance.collection('diagnoses').get();
      final Map<String, int> villageCounts = {};
      final Map<String, Map<String, int>> diseaseFrequency = {};

      for (var doc in snapshot.docs) {
        final d = Diagnosis.fromFirestore(doc);
        final village = d.patientInfo?['village'] ?? "Unknown";
        final disease = d.scanType;

        villageCounts[village] = (villageCounts[village] ?? 0) + 1;
        
        if (!diseaseFrequency.containsKey(village)) {
          diseaseFrequency[village] = {};
        }
        diseaseFrequency[village]![disease] = (diseaseFrequency[village]![disease] ?? 0) + 1;
      }

      if (!mounted) return;
      Navigator.pop(context); // Close loading

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(_t('generate_report')),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: villageCounts.length,
              itemBuilder: (context, index) {
                final village = villageCounts.keys.elementAt(index);
                final count = villageCounts[village];
                
                // Find major disease for this village
                String majorDisease = "N/A";
                int maxFreq = 0;
                diseaseFrequency[village]?.forEach((disease, freq) {
                  if (freq > maxFreq) {
                    maxFreq = freq;
                    majorDisease = disease;
                  }
                });

                return ListTile(
                  title: Text(village, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text("${_t('total_scans')}: $count | Major Issue: $majorDisease"),
                );
              },
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(_t('back'))),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Report Generation Error: $e")));
      }
    }
  }

  Widget _wrapWithMaxWidth(Widget child) {
    if (!ResponsiveLayout.isDesktop(context)) return child;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: child,
      ),
    );
  }

  Widget _buildAIAnalysisView(String lang) {
    final isDarkMode = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    final isDesktop = ResponsiveLayout.isDesktop(context);

    return Container(
      width: double.infinity,
      color: isDarkMode ? const Color(0xFF1A202C) : const Color(0xFFF8FAFF),
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: isDesktop ? 60 : 24, vertical: 30),
        child: _wrapWithMaxWidth(
          Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: isDarkMode ? const Color(0xFF2D3748) : Colors.white,
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [BoxShadow(color: Colors.black.withAlpha(15), blurRadius: 30, offset: const Offset(0, 15))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(color: Color(0xFF005696), shape: BoxShape.circle),
                          child: const Icon(Icons.psychology, color: Colors.white, size: 28),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("AI Health Assistant", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : const Color(0xFF2D3748))),
                              const Text("Online and ready to help", style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDarkMode ? const Color(0xFF1A202C) : const Color(0xFFF0F4FF),
                        borderRadius: const BorderRadius.only(topLeft: Radius.circular(4), topRight: Radius.circular(24), bottomLeft: Radius.circular(24), bottomRight: Radius.circular(24)),
                      ),
                      child: Text(
                        "Hello! Describe your symptoms or upload a photo for instant analysis. I'm trained on global medical data and rural health conditions.",
                        style: TextStyle(fontSize: 16, color: isDarkMode ? Colors.white70 : const Color(0xFF4A5568), height: 1.6),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: ["Headache", "Fever", "Skin Rash", "Cough", "Eye Irritation", "Dental Pain"].map((label) {
                        return GestureDetector(
                          onTap: () => setState(() => _aiAssistantController.text = label),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5)),
                            child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF005696))),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 32),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(color: isDarkMode ? Colors.black26 : const Color(0xFFF7FAFC), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE2E8F0))),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _aiAssistantController,
                              style: const TextStyle(fontSize: 16),
                              decoration: const InputDecoration(hintText: "Ask about symptoms...", hintStyle: TextStyle(color: Colors.grey), border: InputBorder.none),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () async {
                              final query = _aiAssistantController.text.trim();
                              if (query.isEmpty) return;
                              setState(() => _aiAssistantController.clear());
                              Navigator.push(context, MaterialPageRoute(builder: (context) => AiScanProgressPage(onCancel: () => Navigator.pop(context))));
                              try {
                                final diagnosis = await AIService.processAndSubmitScan(scanType: "Chat Assessment", queryText: query, language: lang);
                                if (!mounted) return;
                                Navigator.pop(context);
                                if (diagnosis != null) {
                                  setState(() => _aiConversationHistory.add({'role': 'user', 'text': query}));
                                  _showAIResponse(context, diagnosis.aiDiagnosis, diagnosis.isEmergency, history: List.from(_aiConversationHistory), diagnosis: diagnosis, lockMedication: false);
                                  setState(() => _aiConversationHistory.add({'role': 'assistant', 'text': diagnosis.aiDiagnosis}));
                                }
                              } catch (e) {
                                if (mounted) {
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
                                }
                              }
                            },
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF005696), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
                            child: const Text("Send", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              Row(
                children: [
                  Expanded(child: _buildActionCard(icon: Icons.note_add_outlined, title: "Upload Report", subtitle: "Analyze PDFs and Images", color: const Color(0xFF3182CE), onTap: () => _handleImageSource(context, ImageSource.gallery, lang))),
                  const SizedBox(width: 24),
                  Expanded(child: _buildActionCard(icon: Icons.camera_alt_outlined, title: "Capture Live Scan", subtitle: "Real-time AI Vision", color: const Color(0xFF4FD1C5), onTap: () => _handleImageSource(context, ImageSource.camera, lang))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportsView(String lang) {
    final isDarkMode = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    final user = FirebaseAuth.instance.currentUser;
    final isDesktop = ResponsiveLayout.isDesktop(context);
    if (user == null) return const Center(child: CircularProgressIndicator());

    return _wrapWithMaxWidth(
      Padding(
        padding: EdgeInsets.symmetric(horizontal: isDesktop ? 40 : 0),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: isDarkMode ? const Color(0xFF1E2633) : const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.withAlpha(20))),
                child: TextField(
                  style: TextStyle(color: isDarkMode ? Colors.white : Colors.black),
                  decoration: InputDecoration(hintText: "Search reports...", hintStyle: const TextStyle(color: Colors.grey), prefixIcon: const Icon(Icons.search, color: Colors.grey), border: InputBorder.none),
                ),
              ),
              const SizedBox(height: 32),
              Text("My Assessments", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : Colors.black)),
            ]),
          ),
          Expanded(
            child: StreamBuilder<List<Diagnosis>>(
              stream: DiagnosisService.getUserDiagnosesStream(user.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final diagnoses = snapshot.data ?? [];
                if (diagnoses.isEmpty) return ListView(padding: const EdgeInsets.symmetric(horizontal: 24), children: [_buildInsightActionCard(lang), const SizedBox(height: 40), const Center(child: Text("No reports found.", style: TextStyle(color: Colors.grey)))]);
                
                if (!isDesktop) {
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    itemCount: diagnoses.length,
                    itemBuilder: (context, index) => DiagnosisStatusCard(diagnosis: diagnoses[index]),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, 
                    mainAxisSpacing: 16, 
                    crossAxisSpacing: 16, 
                    childAspectRatio: 1.4,
                  ),
                  itemCount: diagnoses.length,
                  itemBuilder: (context, index) => DiagnosisStatusCard(diagnosis: diagnoses[index]),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildInsightActionCard(String lang) {
    final isDarkMode = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: isDarkMode ? const Color(0xFF1E2633) : const Color(0xFFEBF8FF), borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Icon(Icons.psychology_alt, color: isDarkMode ? const Color(0xFF4FD1C5) : const Color(0xFF005696), size: 24), const SizedBox(width: 12), const Text("AI Insight", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold))]),
        const SizedBox(height: 16),
        const Text("Unlock deeper health insights.", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        InkWell(onTap: () => setState(() => _selectedIndex = 1), child: const Row(children: [Text("Try AI Analysis", style: TextStyle(color: Color(0xFF4FD1C5), fontWeight: FontWeight.bold)), SizedBox(width: 6), Icon(Icons.arrow_forward, size: 18, color: Color(0xFF4FD1C5))])),
      ]),
    );
  }

  Widget _buildActionCard({required IconData icon, required String title, required String subtitle, required Color color, required VoidCallback onTap}) {
    final isDarkMode = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(color: isDarkMode ? const Color(0xFF2D3748) : Colors.white, borderRadius: BorderRadius.circular(32), boxShadow: [BoxShadow(color: Colors.black.withAlpha(5), blurRadius: 15, offset: const Offset(0, 8))]),
        child: Column(children: [
          Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: color.withAlpha(20), shape: BoxShape.circle), child: Icon(icon, color: color, size: 40)),
          const SizedBox(height: 20),
          Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : const Color(0xFF2D3748))),
          const SizedBox(height: 6),
          Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Colors.grey)),
        ]),
      ),
    );
  }

  Future<void> _handleImageSource(BuildContext context, ImageSource source, String lang) async {
    final picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(source: source, imageQuality: 85);
      if (image == null) return;
      final Uint8List imageBytes = await image.readAsBytes();
      
      if (!mounted) return;
      
      // 1. Show Chat Prompt View first
      final String? userPrompt = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (context) => ChatPromptDialog(
          imageBytes: imageBytes,
          title: source == ImageSource.camera ? "Live Scan Prompt" : "Upload Prompt",
        ),
      );

      // If user dismissed without choosing (though we set barrierDismissible: false)
      if (userPrompt == null) return;

      if (context.mounted) Navigator.push(context, MaterialPageRoute(builder: (context) => AiScanProgressPage(onCancel: () => Navigator.pop(context))));
      try {
        final diagnosis = await AIService.processAndSubmitScan(
          scanType: "Image Scan", 
          queryText: "Please analyze this image for any health issues.", 
          customPrompt: userPrompt,
          imageBytes: imageBytes, 
          language: lang,
        );
        if (context.mounted) {
          Navigator.pop(context);
          if (diagnosis != null) _showAIResponse(context, diagnosis.aiDiagnosis, diagnosis.isEmergency, imagePath: image.path, diagnosis: diagnosis, lockMedication: false);
        }
      } catch (e) {
        if (context.mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
        }
      }
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  void _showAIResponse(BuildContext context, String response, bool isEmergency, {List<Map<String, String>>? history, String? imagePath, bool lockMedication = false, Diagnosis? diagnosis}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AiChatWidget(initialResponse: response, isEmergency: isEmergency, initialHistory: history ?? [], imagePath: imagePath, scanTitle: "AI Analysis", lockMedication: lockMedication, diagnosis: diagnosis),
    );
  }

  Widget _buildBody(String lang) {
    switch (_selectedIndex) {
      case 0: return _buildHomeView(lang);
      case 1: return _buildAIAnalysisView(lang);
      case 2: return _buildReportsView(lang);
      case 3: return _buildProfileView(lang);
      case 4: return const Center(child: Text("Community Module"));
      case 5: return LanguageSelectionPage();
      case 6: return const HistoryPage();
      case 7: return const SavedItemsPage();
      default: return _buildHomeView(lang);
    }
  }

  Widget _buildHomeView(String lang) {
    final isDesktop = ResponsiveLayout.isDesktop(context);

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 40 : 20, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStatsOverview(),
          const SizedBox(height: 32),
          _buildRequestsTable(lang),
          if (!isDesktop) ...[
            const SizedBox(height: 32),
            _buildUrgentAlertsPanel(lang, isScrollable: false),
          ]
        ],
      ),
    );
  }

  Widget _buildStatsOverview() {
    final isDesktop = ResponsiveLayout.isDesktop(context);
    
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('diagnoses').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint("Asha Dashboard Stats Error: ${snapshot.error}");
          return Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text("Error loading stats: Check connection or indexes", 
                 style: TextStyle(color: Colors.red, fontSize: 12)),
          );
        }

        int pendingCount = 0;
        int approvedCount = 0;
        int emergencyCount = 0;

        if (snapshot.hasData) {
          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final status = data['status'];
            final isEmergency = data['isEmergency'] ?? false;

            if (status == DiagnosisStatus.pendingCall) {
              pendingCount++;
              if (isEmergency) emergencyCount++;
            } else if (status == DiagnosisStatus.approved) {
              approvedCount++;
            }
          }
        }

        final stats = [
          _buildStatCardNew(pendingCount.toString(), "Pending Reviews", Icons.description_outlined, const Color(0xFF3182CE), "TODAY"),
          _buildStatCardNew(approvedCount.toString(), "Approved Cases", Icons.check_circle_outline, const Color(0xFF38A169), "+15%"),
          _buildStatCardNew(emergencyCount.toString().padLeft(2, '0'), "Emergency Alerts", Icons.error_outline, const Color(0xFFE53E3E), "CRITICAL"),
        ];

        return isDesktop 
          ? Row(children: stats.map((s) => Expanded(child: Padding(padding: const EdgeInsets.only(right: 20), child: s))).toList())
          : Column(children: stats.map((s) => Padding(padding: const EdgeInsets.only(bottom: 16), child: s)).toList());
      }
    );
  }

  Widget _buildStatCardNew(String value, String label, IconData icon, Color color, String badge) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: isDarkMode ? const Color(0xFF2D3748) : Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withAlpha(5), blurRadius: 10, offset: const Offset(0, 4))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle), child: Icon(icon, color: color, size: 24)),
            Text(badge, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 10)),
          ]),
          const SizedBox(height: 20),
          Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : Colors.black87)),
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildRequestsTable(String lang) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    final isDesktop = ResponsiveLayout.isDesktop(context);
    return Container(
      padding: EdgeInsets.all(isDesktop ? 32 : 20),
      decoration: BoxDecoration(color: isDarkMode ? const Color(0xFF2D3748) : Colors.white, borderRadius: BorderRadius.circular(32), boxShadow: [BoxShadow(color: Colors.black.withAlpha(5), blurRadius: 20, offset: const Offset(0, 10))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text("Incoming Consultation Requests", style: TextStyle(fontSize: isDesktop ? 18 : 16, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : Colors.black87)),
              const SizedBox(height: 4),
              const Text("Real-time list of AI flagged patient scans", style: TextStyle(color: Colors.grey, fontSize: 11)),
            ]),
            if (isDesktop) Row(children: [const Icon(Icons.search, color: Colors.grey, size: 20), const SizedBox(width: 8), Text("Search patients...", style: TextStyle(color: Colors.grey.shade400, fontSize: 13)), const SizedBox(width: 24), const Icon(Icons.filter_list, color: Colors.grey, size: 20)]),
          ]),
          const SizedBox(height: 32),
          if (isDesktop) ...[
            Row(children: const [
              Expanded(flex: 3, child: Text("PATIENT NAME", style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold))),
              Expanded(flex: 2, child: Text("VILLAGE", style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold))),
              Expanded(flex: 2, child: Text("PRIORITY", style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold))),
              Expanded(flex: 3, child: Text("AI CONFIDENCE", style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold))),
              Expanded(flex: 2, child: Text("ACTION", style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold))),
            ]),
            const SizedBox(height: 16), const Divider(), const SizedBox(height: 16),
          ],
          StreamBuilder<List<Diagnosis>>(
            stream: DiagnosisService.getCallVerificationQueueStream(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red, size: 32),
                        const SizedBox(height: 12),
                        Text("Firestore Error: ${snapshot.error}", 
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.red, fontSize: 12)),
                        const SizedBox(height: 8),
                        const Text("This usually means a composite index is missing. Please check the debug console for a link to create it.",
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey, fontSize: 11)),
                      ],
                    ),
                  ),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              final requests = snapshot.data ?? [];
              if (requests.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(40), child: Text("No incoming requests", style: TextStyle(color: Colors.grey))));
              return Column(children: requests.map((d) => isDesktop ? _buildRequestRow(d) : _buildRequestMobileCard(d)).toList());
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRequestRow(Diagnosis d) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    final info = d.patientInfo ?? {};
    final priorityColor = d.isEmergency ? Colors.red : Colors.blue;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Expanded(flex: 3, child: Row(children: [
          CircleAvatar(radius: 18, backgroundColor: priorityColor.withValues(alpha: 0.1), child: Text((info['name'] ?? "P")[0].toUpperCase(), style: TextStyle(color: priorityColor, fontWeight: FontWeight.bold, fontSize: 12))),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(info['name'] ?? "Patient", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDarkMode ? Colors.white : Colors.black87)), Text("ID: #${d.id.substring(0, 4)} • ${info['age'] ?? 'N/A'}", style: const TextStyle(color: Colors.grey, fontSize: 11))]),
        ])),
        Expanded(flex: 2, child: Text(info['village'] ?? "N/A", style: TextStyle(color: isDarkMode ? Colors.white70 : Colors.black54, fontSize: 13))),
        Expanded(flex: 2, child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: priorityColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Text(d.isEmergency ? "High" : "Medium", textAlign: TextAlign.center, style: TextStyle(color: priorityColor, fontWeight: FontWeight.bold, fontSize: 10)))),
        Expanded(flex: 3, child: Padding(padding: const EdgeInsets.only(right: 24.0), child: Row(children: [
          Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: d.aiConfidence ?? 0.0, minHeight: 4, backgroundColor: Colors.grey.withAlpha(20), valueColor: AlwaysStoppedAnimation<Color>(d.aiConfidence != null && d.aiConfidence! > 0.8 ? const Color(0xFF38A169) : Colors.orange)))),
          const SizedBox(width: 12), Text("${((d.aiConfidence ?? 0) * 100).toInt()}%", style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
        ]))),
        Expanded(flex: 2, child: ElevatedButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => PatientReportReviewPage(diagnosis: d))), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF38A899), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), padding: const EdgeInsets.symmetric(vertical: 8), elevation: 0), child: const Text("Start Review", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)))),
      ]),
    );
  }

  Widget _buildRequestMobileCard(Diagnosis d) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    final info = d.patientInfo ?? {};
    return Container(
      margin: const EdgeInsets.only(bottom: 16), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: isDarkMode ? Colors.black12 : const Color(0xFFF7FAFC), borderRadius: BorderRadius.circular(16)),
      child: Column(children: [
        Row(children: [
          CircleAvatar(child: Text((info['name'] ?? "P")[0])), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(info['name'] ?? "Patient", style: const TextStyle(fontWeight: FontWeight.bold)), Text("${info['village'] ?? 'N/A'} • ID: #${d.id.substring(0, 4)}", style: const TextStyle(color: Colors.grey, fontSize: 12))])),
          ElevatedButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => PatientReportReviewPage(diagnosis: d))), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF38A899), elevation: 0), child: const Text("Review", style: TextStyle(color: Colors.white, fontSize: 12))),
        ]),
        const SizedBox(height: 12),
        Row(children: [Text("AI Confidence: ${((d.aiConfidence ?? 0) * 100).toInt()}%", style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)), const Spacer(), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)), child: const Text("Medium", style: TextStyle(color: Colors.blue, fontSize: 10, fontWeight: FontWeight.bold)))]),
      ]),
    );
  }

  Widget _buildProfileView(String lang) {
    if (_isProfileCompleted) return ProfileView(onBack: () => setState(() => _selectedIndex = 0), currentLang: lang, localizedValues: Provider.of<LanguageProvider>(context, listen: false).localizedValues, onUpdate: _handleUpdateProfile);
    return _buildProfileFlow(lang);
  }

  Widget _buildProfileFlow(String lang) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    const Color primaryBlue = Color(0xFF005696);
    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : const Color(0xFFF3F7FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 20),
          Row(children: [
            IconButton(
                icon: Icon(Icons.arrow_back, size: 22, color: primaryBlue),
                onPressed: () {
                  if (_currentProfileStep == 2) {
                    setState(() => _currentProfileStep = 1);
                  } else {
                    setState(() => _selectedIndex = 0);
                  }
                }),
            Text(_t('create_profile'), style: TextStyle(color: isDarkMode ? Colors.white : primaryBlue, fontWeight: FontWeight.bold, fontSize: 18))
          ]),
          const SizedBox(height: 30),
          Container(width: double.infinity, padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: isDarkMode ? const Color(0xFF2D3748) : Colors.white, borderRadius: BorderRadius.circular(32), boxShadow: isDarkMode ? [] : [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 20, offset: const Offset(0, 10))]), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Icon(_currentProfileStep == 1 ? Icons.person_outline : Icons.medical_services_outlined, color: primaryBlue, size: 22), const SizedBox(width: 12), Text(_currentProfileStep == 1 ? _t('basic_details') : _t('medical_details'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryBlue))]), const SizedBox(height: 30), _currentProfileStep == 1 ? _buildBasicDetailsStep(lang) : _buildMedicalInfoStep(lang)])),
          const SizedBox(height: 40),
          Container(width: double.infinity, height: 55, decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), color: const Color(0xFF38A899)), child: ElevatedButton(onPressed: () { 
            if (_currentProfileStep == 1) {
              setState(() => _currentProfileStep = 2);
            } else {
              _saveProfileToFirestore();
            }
          }, style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Text(_currentProfileStep == 1 ? _t('continue') : _t('complete'), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)), const SizedBox(width: 8), const Icon(Icons.arrow_forward, color: Colors.white, size: 18)]))),
          const SizedBox(height: 40),
        ]),
      ),
    );
  }

  Widget _buildBasicDetailsStep(String lang) {
    return Column(children: [
      _buildProfileInputField(_t('full_name'), "Enter your full name", _nameController),
      const SizedBox(height: 20),
      _buildProfileInputField(_t('age'), "Years", _ageController, keyboardType: TextInputType.number),
      const SizedBox(height: 20),
      _buildProfileInputField(_t('mobile'), "Enter 10 digit number", _mobileController, keyboardType: TextInputType.phone),
      const SizedBox(height: 20),
      _buildProfileInputField(_t('address'), "Enter your current address", _addressController, maxLines: 3),
    ]);
  }

  Widget _buildMedicalInfoStep(String lang) {
    return Column(children: [
      _buildProfileInputField("Height", "cm", _heightController, keyboardType: TextInputType.number),
      const SizedBox(height: 20),
      _buildProfileInputField("Weight", "kg", _weightController, keyboardType: TextInputType.number),
    ]);
  }

  Widget _buildProfileInputField(String label, String hint, TextEditingController controller, {TextInputType keyboardType = TextInputType.text, int maxLines = 1}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF2D3748))), const SizedBox(height: 8), TextField(controller: controller, keyboardType: keyboardType, maxLines: maxLines, decoration: InputDecoration(hintText: hint, hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15), border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade300)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade300)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF005696), width: 1.5))))]);
  }

  Widget _buildDrawer(String currentLang) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    return Drawer(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.all(20), child: Row(children: [const CircleAvatar(radius: 26, child: Icon(Icons.person)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text("ASHA Worker", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), const Text("CHIEF HEALTH WORKER", style: TextStyle(fontSize: 10, color: Color(0xFF3182CE)))]))])),
        Expanded(child: ListView(padding: const EdgeInsets.symmetric(horizontal: 20), children: [
          _buildSidebarItem(Icons.person_outline, "Profile", () { Navigator.pop(context); setState(() => _selectedIndex = 3); }),
          _buildSidebarItem(Icons.bookmark_border, "Saved", () { Navigator.pop(context); setState(() => _selectedIndex = 7); }),
          _buildSidebarItem(Icons.history, "History", () { Navigator.pop(context); setState(() => _selectedIndex = 6); }),
          _buildSidebarItem(Icons.settings_outlined, "Settings", () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsPage())); }),
          ListTile(leading: Icon(isDarkMode ? Icons.dark_mode : Icons.light_mode), title: const Text("Theme"), trailing: Switch(value: isDarkMode, onChanged: (v) => themeProvider.toggleTheme(v))),
          _buildSidebarItem(Icons.logout, "Logout", () async { 
            final prefs = await SharedPreferences.getInstance(); 
            await prefs.clear(); 
            if (mounted) {
              Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
            }
          }, iconColor: Colors.redAccent),
        ])),
      ])),
    );
  }

  void _showLanguagePicker(BuildContext context, LanguageProvider provider) {
    showModalBottomSheet(context: context, builder: (context) => SizedBox(height: 300, child: ListView(children: provider.languages.map((l) => ListTile(title: Text(l), onTap: () { provider.changeLanguage(l); Navigator.pop(context); })).toList())));
  }

}

class AshaHistoryView extends StatelessWidget {
  const AshaHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(24.0),
          child: Row(
            children: [
              const Icon(Icons.history, color: AppColors.primaryBlue),
              const SizedBox(width: 12),
              const Text("Patient Assessment History", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Diagnosis>>(
            stream: DiagnosisService.getAllDiagnosesStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              final list = snapshot.data ?? [];
              if (list.isEmpty) return const Center(child: Text("No history records found."));

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: list.length,
                itemBuilder: (context, index) => ReportActionCard(diagnosis: list[index]),
              );
            },
          ),
        ),
      ],
    );
  }
}

class AshaSavedView extends StatelessWidget {
  const AshaSavedView({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(24.0),
          child: Row(
            children: [
              const Icon(Icons.bookmark, color: AppColors.primaryBlue),
              const SizedBox(width: 12),
              const Text("Bookmarked Reports", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Diagnosis>>(
            stream: DiagnosisService.getBookmarkedDiagnosesStream(user?.uid ?? ''),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              final list = snapshot.data ?? [];
              if (list.isEmpty) return const Center(child: Text("No bookmarked reports yet."));

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: list.length,
                itemBuilder: (context, index) => ReportActionCard(diagnosis: list[index]),
              );
            },
          ),
        ),
      ],
    );
  }
}

class ReportActionCard extends StatefulWidget {
  final Diagnosis diagnosis;
  const ReportActionCard({super.key, required this.diagnosis});

  @override
  State<ReportActionCard> createState() => _ReportActionCardState();
}

class _ReportActionCardState extends State<ReportActionCard> {
  late FlutterTts _flutterTts;
  String _currentDiagnosisText = '';
  bool _isTranslating = false;
  String _selectedLang = 'English';

  @override
  void initState() {
    super.initState();
    _currentDiagnosisText = widget.diagnosis.aiDiagnosis;
    _initTts();
  }

  void _initTts() {
    _flutterTts = FlutterTts();
    _flutterTts.setSpeechRate(0.5);
  }

  Future<void> _speak(String text) async {
    String langCode = "en-US";
    if (_selectedLang == 'Hindi') langCode = "hi-IN";
    if (_selectedLang == 'Marathi') langCode = "mr-IN";
    // ... add more as needed
    await _flutterTts.setLanguage(langCode);
    await _flutterTts.speak(text);
  }

  Future<void> _translate(String lang) async {
    if (lang == _selectedLang) return;
    setState(() { _isTranslating = true; _selectedLang = lang; });
    
    if (lang == 'English') {
      setState(() { _currentDiagnosisText = widget.diagnosis.aiDiagnosis; _isTranslating = false; });
      return;
    }

    try {
      final res = await AIService.translateText(widget.diagnosis.aiDiagnosis, lang);
      setState(() { _currentDiagnosisText = res; });
    } catch (e) {
      debugPrint("Translation error: $e");
    } finally {
      setState(() => _isTranslating = false);
    }
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final user = FirebaseAuth.instance.currentUser;
    final isBookmarked = widget.diagnosis.bookmarkedBy.contains(user?.uid);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => PatientReportReviewPage(diagnosis: widget.diagnosis))),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.primaryBlue.withValues(alpha: 0.05), shape: BoxShape.circle),
                    child: Icon(_getScanIcon(widget.diagnosis.scanType), color: AppColors.primaryBlue, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.diagnosis.patientInfo?['name'] ?? "Patient", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text("${widget.diagnosis.scanType.toUpperCase()} ASSESSMENT • ${_formatDate(widget.diagnosis.createdAt)}", style: const TextStyle(color: Colors.grey, fontSize: 11)),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.translate, size: 20, color: Colors.grey),
                    onSelected: _translate,
                    itemBuilder: (context) => langProvider.languages.map((l) => PopupMenuItem(value: l, child: Text(l))).toList(),
                  ),
                  IconButton(
                    icon: const Icon(Icons.volume_up, size: 20, color: Colors.grey),
                    onPressed: () => _speak(_currentDiagnosisText),
                  ),
                  IconButton(
                    icon: Icon(isBookmarked ? Icons.bookmark : Icons.bookmark_border, color: isBookmarked ? Colors.amber : Colors.grey),
                    onPressed: () => DiagnosisService.toggleBookmark(widget.diagnosis.id, user?.uid ?? ''),
                  ),
                  const Icon(Icons.chevron_right, color: Colors.grey),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: isDarkMode ? Colors.white10 : Colors.grey.shade50, borderRadius: BorderRadius.circular(12)),
                child: _isTranslating 
                  ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
                  : Text(_currentDiagnosisText, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: isDarkMode ? Colors.white70 : Colors.black54, fontSize: 13)),
              )
            ],
          ),
        ),
      ),
    );
  }

  IconData _getScanIcon(String type) {
    switch (type.toLowerCase()) {
      case 'eye': return Icons.remove_red_eye_outlined;
      case 'skin': return Icons.grid_view_rounded;
      case 'oral': return Icons.face_retouching_natural;
      case 'chat assessment': return Icons.chat_bubble_outline;
      default: return Icons.assignment_outlined;
    }
  }

  String _formatDate(DateTime dt) {
    return "${dt.day}/${dt.month}/${dt.year}";
  }
}
