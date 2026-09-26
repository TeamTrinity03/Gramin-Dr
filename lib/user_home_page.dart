import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'profile_view.dart';
import 'language_provider.dart';
import 'theme_provider.dart';
import 'package:gramin_vaidya/settings_page.dart';
import 'history_page.dart';
import 'saved_items_page.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:permission_handler/permission_handler.dart';
import 'scan_options_page.dart';
import 'ai_service.dart';
import 'ai_chat_widget.dart';
import 'ai_scan_progress_page.dart';
import 'widgets/chat_prompt_dialog.dart';
import 'help_page.dart';
import 'contact_page.dart';
import 'faq_page.dart';
import 'privacy_page.dart';
import 'language_selection_page.dart';
import 'core/platform_utils.dart';
import 'core/responsive.dart';
import 'models/diagnosis.dart';
import 'services/diagnosis_service.dart';
import 'widgets/diagnosis_status_card.dart';
import 'core/constants.dart';

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;
  String _selectedReportCategory = 'All';
  final List<String> _reportCategories = ['All', 'Eye', 'Skin', 'Oral', 'Other'];
  int _currentProfileStep = 1;
  bool _isProfileCompleted = false;
  bool _isSavingProfile = false;
  bool _showAllScans = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _medicalIssuesController = TextEditingController();
  final TextEditingController _allergiesController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _aiAssistantController = TextEditingController();
  final List<Map<String, String>> _aiConversationHistory = [];
  final SpeechToText _speechToText = SpeechToText();
  bool _isSpeechAvailable = false;
  bool _isListening = false;
  String? _selectedGender;
  String? _selectedBloodGroup;
  String _heightUnit = 'cm';

  String _t(String key) {
    return Provider.of<LanguageProvider>(context, listen: false).translate(key);
  }

  @override
  void initState() {
    super.initState();
    _checkProfileStatus();
    _initSpeech();
  }

  void _initSpeech() async {
    _isSpeechAvailable = await _speechToText.initialize(
      onError: (val) => debugPrint('Speech Error: $val'),
      onStatus: (val) {
        if (mounted) {
          setState(() {
            _isListening = _speechToText.isListening;
          });
        }
      },
    );
    if (mounted) setState(() {});
  }

  void _startListening() async {
    if (!_isSpeechAvailable) {
      _initSpeech();
      if (!_isSpeechAvailable) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Speech recognition is not initialized. Please restart the app."))
          );
        }
        return;
      }
    }
    
    bool canProceed = kIsWeb;
    if (!kIsWeb) {
      var status = await Permission.microphone.status;
      if (status.isDenied) {
        status = await Permission.microphone.request();
      }
      canProceed = status.isGranted;
    }
    
    if (canProceed) {
      await _speechToText.listen(
        onResult: (val) {
          setState(() {
            _aiAssistantController.text = val.recognizedWords;
          });
        },
        listenOptions: SpeechListenOptions(
          listenFor: const Duration(minutes: 2),
          pauseFor: const Duration(seconds: 15),
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
        ),
      );
      setState(() => _isListening = true);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Microphone permission is required for voice input"))
        );
      }
    }
  }

  void _stopListening() async {
    await _speechToText.stop();
    setState(() => _isListening = false);
  }

  Future<void> _checkProfileStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        if (mounted) {
          setState(() {
            _isProfileCompleted = data['profileCompleted'] ?? false;
            if (!_isProfileCompleted) {
              _selectedIndex = 3;
            }
            _nameController.text = data['fullName'] ?? '';
            _ageController.text = data['age'] ?? '';
            _mobileController.text = data['mobile'] ?? '';
            _addressController.text = data['address'] ?? '';
            _heightController.text = data['height'] ?? '';
            _weightController.text = data['weight'] ?? '';
            _medicalIssuesController.text = data['medicalIssues'] ?? '';
            _allergiesController.text = data['allergies'] ?? '';
            _selectedGender = data['gender'];
            _selectedBloodGroup = data['bloodGroup'];
          });
        }
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  Future<void> _saveProfileToFirestore() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }
    setState(() => _isSavingProfile = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'fullName': _nameController.text.trim(),
        'age': _ageController.text.trim(),
        'gender': _selectedGender ?? '',
        'mobile': _mobileController.text.trim(),
        'address': _addressController.text.trim(),
        'bloodGroup': _selectedBloodGroup ?? '',
        'height': _heightController.text.trim(),
        'heightUnit': _heightUnit,
        'weight': _weightController.text.trim(),
        'medicalIssues': _medicalIssuesController.text.trim(),
        'allergies': _allergiesController.text.trim(),
        'profileCompleted': true,
      });
      setState(() => _isProfileCompleted = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    } finally {
      if (mounted) {
        setState(() => _isSavingProfile = false);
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

  @override
  Widget build(BuildContext context) {
    const Color primaryBlue = Color(0xFF005696);
    final currentLang = Provider.of<LanguageProvider>(context).selectedLanguage;
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final isDesktop = ResponsiveLayout.isDesktop(context);
    
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      drawer: isDesktop ? null : _buildDrawer(currentLang),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: isDesktop ? null : IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.white.withAlpha(25) : primaryBlue.withAlpha(25),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.menu, color: isDarkMode ? Colors.white : primaryBlue, size: 20),
          ),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: !isDesktop ? Text(
          _selectedIndex == 1 ? _t('nav_ai') : _t('app_title'),
          style: TextStyle(
            color: isDarkMode ? Colors.white : primaryBlue, 
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ) : null,
        centerTitle: false,
        actions: [
          if (isDesktop) 
            _buildDesktopNav(currentLang, isDarkMode)
          else
            IconButton(
              icon: Icon(Icons.notifications_none, color: isDarkMode ? Colors.white : primaryBlue), 
              onPressed: () {},
            ),
          const SizedBox(width: 20),
        ],
      ),
      body: Row(
        children: [
          if (isDesktop && _selectedIndex != 3) // Side Nav for desktop
            _buildSideNav(currentLang),
          Expanded(child: _buildBody(currentLang)),
        ],
      ),
      bottomNavigationBar: isDesktop ? null : BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF4FD1C5),
        unselectedItemColor: Colors.grey,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: [
          BottomNavigationBarItem(
            icon: _buildNavIcon(Icons.grid_view_outlined, _selectedIndex == 0),
            activeIcon: _buildNavIcon(Icons.grid_view_outlined, true),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: _buildNavIcon(Icons.psychology_outlined, _selectedIndex == 1),
            activeIcon: _buildNavIcon(Icons.psychology_outlined, true),
            label: 'Analysis',
          ),
          BottomNavigationBarItem(
            icon: _buildNavIcon(Icons.description_outlined, _selectedIndex == 2),
            activeIcon: _buildNavIcon(Icons.description_outlined, true),
            label: 'Reports',
          ),
          BottomNavigationBarItem(
            icon: _buildNavIcon(Icons.person_outline, _selectedIndex == 3),
            activeIcon: _buildNavIcon(Icons.person_outline, true),
            label: 'Profile',
          ),
        ],
      ),
      floatingActionButton: (_selectedIndex == 0 && !isDesktop)
          ? FloatingActionButton(
              onPressed: () => _showScanBottomSheet(context, currentLang),
              backgroundColor: primaryBlue,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: const Icon(Icons.view_headline, color: Colors.white),
            )
          : null,
    );
  }


  Widget _buildDesktopNav(String currentLang, bool isDarkMode) {
    return Row(
      children: [
        IconButton(
          icon: Icon(Icons.notifications_none, color: isDarkMode ? Colors.white70 : AppColors.primaryBlue),
          onPressed: () {},
        ),
        const SizedBox(width: 24),
        _buildNavButton(0, _t('nav_home'), Icons.home_outlined),
        _buildNavButton(1, _t('nav_ai'), Icons.psychology_outlined),
        _buildNavButton(2, _t('nav_reports'), Icons.description_outlined),
        _buildNavButton(3, _t('nav_profile'), Icons.person_outline),
      ],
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

  Widget _buildSideNav(String currentLang) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    final user = FirebaseAuth.instance.currentUser;
    
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
      builder: (context, snapshot) {
        final userData = snapshot.data?.data() as Map<String, dynamic>?;
        final fullName = userData?['fullName'] ?? "User";
        final role = (userData?['role'] ?? "General User").toString().toUpperCase();
        final profilePic = userData?['profilePic'] as String?;

        return Container(
          width: 260,
          color: isDarkMode ? AppColors.darkCardBg : Colors.white,
          child: Column(
            children: [
              Padding(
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
                          Text(fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          Text(role, style: const TextStyle(color: Colors.teal, fontSize: 9, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _buildSideNavSection(_t('menu_account'), [
                      _buildSideNavItem(3, _t('nav_profile'), Icons.person_outline),
                      _buildSideNavItem(3, _t('menu_edit_profile'), Icons.edit_note_outlined),
                      _buildSideNavItem(4, _t('menu_settings'), Icons.settings_outlined),
                    ]),
                    _buildSideNavSection(_t('menu_personalization'), [
                      _buildSideNavItem(5, _t('menu_language'), Icons.translate, subtitle: currentLang),
                      _buildSideNavItem(-4, _t('menu_theme'), Icons.dark_mode_outlined, trailing: Transform.scale(scale: 0.7, child: Switch(value: isDarkMode, onChanged: (v) => Provider.of<ThemeProvider>(context, listen: false).toggleTheme(v)))),
                    ]),
                    _buildSideNavSection(_t('menu_user_content'), [
                      _buildSideNavItem(6, _t('menu_saved'), Icons.bookmark_border),
                      _buildSideNavItem(7, _t('menu_history'), Icons.history),
                    ]),
                    _buildSideNavSection(_t('menu_support'), [
                      _buildSideNavItem(8, _t('menu_help'), Icons.help_outline),
                      _buildSideNavItem(9, _t('menu_contact'), Icons.mail_outline),
                      _buildSideNavItem(10, _t('privacy_settings'), Icons.privacy_tip_outlined),
                      _buildSideNavItem(11, _t('menu_faq'), Icons.info_outline),
                      _buildSideNavItem(11, _t('menu_faq'), Icons.description_outlined),
                    ]),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false),
                  icon: const Icon(Icons.logout, color: Colors.redAccent, size: 18),
                  label: Text(_t('logout'), style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent.withOpacity(0.05),
                    elevation: 0,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        );
      }
    );
  }

  Widget _buildSideNavSection(String title, List<Widget> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 12, top: 20, bottom: 8),
          child: Text(title, style: TextStyle(color: Colors.grey.shade500, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        ),
        ...items,
      ],
    );
  }

  Widget _buildSideNavItem(int index, String label, IconData icon, {String? subtitle, Widget? trailing, Color? color}) {
    final isSelected = _selectedIndex == index;
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    return Material(
      color: Colors.transparent,
      child: ListTile(
        onTap: () {
          if (index >= 0) {
            setState(() => _selectedIndex = index);
          }
        },
        dense: true,
        leading: Icon(icon, color: color ?? (isSelected ? AppColors.primaryBlue : Colors.grey), size: 18),
        title: Text(label, style: TextStyle(fontSize: 13, color: color ?? (isSelected ? AppColors.primaryBlue : (isDarkMode ? Colors.white70 : Colors.black87)), fontWeight: isSelected ? FontWeight.bold : FontWeight.w500)),
        subtitle: subtitle != null ? Text(subtitle, style: const TextStyle(fontSize: 9, color: Colors.grey)) : null,
        trailing: trailing ?? (isSelected ? null : const Icon(Icons.chevron_right, size: 14, color: Colors.grey)),
        selected: isSelected,
        selectedTileColor: AppColors.primaryBlue.withOpacity(0.05),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showScanBottomSheet(BuildContext context, String currentLang) {
    final isDarkMode = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    const Color primaryBlue = Color(0xFF005696);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1A202C) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              _buildBottomSheetOption(
                icon: Icons.upload_file,
                title: _t('upload_report'),
                color: primaryBlue,
                onTap: () {
                  Navigator.pop(context);
                  _handleImageSource(context, ImageSource.gallery, currentLang);
                },
              ),
              const SizedBox(height: 16),
              _buildBottomSheetOption(
                icon: Icons.camera_alt,
                title: _t('capture_live'),
                color: const Color(0xFF4FD1C5),
                onTap: () {
                  Navigator.pop(context);
                  _handleImageSource(context, ImageSource.camera, currentLang);
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomSheetOption({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDarkMode = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 20),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDarkMode ? Colors.white : const Color(0xFF2D3748),
              ),
            ),
            const Spacer(),
            const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(String currentLang) {
    switch (_selectedIndex) {
      case 0: return _buildHomeView(currentLang);
      case 1: return _buildAIAnalysisView(currentLang);
      case 2: return _buildReportsView(currentLang);
      case 3: return _buildProfileTab(currentLang);
      case 4: return const SettingsPage();
      case 5: return LanguageSelectionPage();
      case 6: return const SavedItemsPage();
      case 7: return const HistoryPage();
      case 8: return const HelpPage();
      case 9: return const ContactPage();
      case 10: return const PrivacyPage();
      case 11: return const FAQPage();
      default: return _buildHomeView(currentLang);
    }
  }

  Widget _buildHomeView(String currentLang) {
    final user = FirebaseAuth.instance.currentUser;
    final isDarkMode = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    final isDesktop = ResponsiveLayout.isDesktop(context);

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
      builder: (context, snapshot) {
        final userData = snapshot.data?.data() as Map<String, dynamic>? ?? {};
        final firstName = (userData['fullName'] ?? "User").toString().split(' ').first;

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 40 : 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Text("Hello, $firstName", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : Colors.black87)),
            const SizedBox(height: 4),
            Text(_t('analyze_symptoms'), style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
              const SizedBox(height: 32),
              
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: isDesktop ? 7 : 10,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHealthSnapshotSection(userData, isDarkMode),
                        const SizedBox(height: 40),
                        _buildTimelineSection(isDarkMode),
                        if (!isDesktop) ...[
                          const SizedBox(height: 30),
                          _buildRightPanel(isDarkMode, currentLang),
                        ]
                      ],
                    ),
                  ),
                  if (isDesktop) ...[
                    const SizedBox(width: 32),
                    Expanded(
                      flex: 3,
                      child: _buildRightPanel(isDarkMode, currentLang),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 30),
            ],
          ),
        );
      }
    );
  }

  Widget _buildHealthSnapshotSection(Map<String, dynamic> userData, bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.favorite_border, color: AppColors.tealGreen, size: 20),
                const SizedBox(width: 8),
                Text(_t('health_trends'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            TextButton(
              onPressed: () {},
              child: Row(
                children: [
                  Text(_t('view_all'), style: const TextStyle(color: AppColors.primaryBlue, fontWeight: FontWeight.bold, fontSize: 12)),
                  const Icon(Icons.arrow_forward, size: 14, color: AppColors.primaryBlue),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _buildExactVitalCard(_t('blood_pressure_label'), userData['bp'] ?? "----", _t('optimal_status'), Colors.redAccent, isDarkMode),
            const SizedBox(width: 16),
            _buildExactVitalCard(_t('sugar_fasting_label'), "${userData['sugar'] ?? "--"}", "mg/dL", AppColors.tealGreen, isDarkMode),
            const SizedBox(width: 16),
            _buildExactVitalCard(_t('current_weight_label'), "${userData['weight'] ?? "74.2"}", "kg", Colors.teal, isDarkMode),
          ],
        ),
      ],
    );
  }

  Widget _buildExactVitalCard(String title, String value, String unit, Color color, bool isDarkMode) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDarkMode ? AppColors.darkCardBg : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color.withOpacity(0.1), width: 1),
          boxShadow: isDarkMode ? [] : [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                const SizedBox(width: 4),
                Text(unit, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(height: 30, width: double.infinity, child: CustomPaint(painter: SparklinePainter(color))),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineSection(bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.calendar_today_outlined, color: AppColors.primaryBlue, size: 20),
            const SizedBox(width: 8),
            Text(_t('history'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 16),
        StreamBuilder<List<Diagnosis>>(
          stream: DiagnosisService.getUserDiagnosesStream(FirebaseAuth.instance.currentUser?.uid ?? ''),
          builder: (context, snapshot) {
            final diagnoses = snapshot.data ?? [];
            if (diagnoses.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(
                  color: isDarkMode ? AppColors.darkCardBg : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Center(child: Text("No consultation history yet.", style: TextStyle(color: Colors.grey))),
              );
            }
            return Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDarkMode ? AppColors.darkCardBg : Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: isDarkMode ? [] : [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
              ),
              child: Column(
                children: diagnoses.take(3).map((d) {
                  final isLast = diagnoses.indexOf(d) == (diagnoses.length < 3 ? diagnoses.length - 1 : 2);
                  return Column(
                    children: [
                      _buildTimelineRowItem(
                        _getScanIcon(d.scanType),
                        d.scanType.toUpperCase().contains("CHAT") ? "AI CHAT" : d.scanType.toUpperCase(),
                        d.aiDiagnosis,
                        _formatShortDate(d.createdAt),
                        d.status.toUpperCase(),
                        d.isApproved ? Colors.green : (d.isRejected ? Colors.red : Colors.orange),
                        isDarkMode,
                        onTap: () => _showAIResponse(context, d.aiDiagnosis, d.isEmergency, diagnosis: d),
                      ),
                      if (!isLast) const Divider(height: 40),
                    ],
                  );
                }).toList(),
              ),
            );
          }
        ),
      ],
    );
  }

  IconData _getScanIcon(String scanType) {
    switch (scanType.toLowerCase()) {
      case 'eye': return Icons.remove_red_eye_outlined;
      case 'skin': return Icons.grid_view_rounded;
      case 'oral': return Icons.face_retouching_natural;
      case 'chat assessment': return Icons.chat_bubble_outline;
      default: return Icons.assignment_outlined;
    }
  }

  String _formatShortDate(DateTime dt) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return "${months[dt.month - 1]} ${dt.day}";
  }

  Widget _buildTimelineRowItem(IconData icon, String title, String desc, String date, String status, Color statusColor, bool isDarkMode, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.primaryBlue.withOpacity(0.05), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: AppColors.primaryBlue, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Text(desc, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(date, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                child: Text(status.replaceAll('_', ' '), style: TextStyle(color: statusColor, fontSize: 9, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRightPanel(bool isDarkMode, String currentLang) {
    return Column(
      children: [
        _buildMedicalVisionExact(isDarkMode, currentLang),
        const SizedBox(height: 24),
        _buildUploadReportExact(isDarkMode, currentLang),
        const SizedBox(height: 24),
        _buildAiInsightsExact(isDarkMode),
        const SizedBox(height: 24),
        _buildNeedAssistanceExact(isDarkMode),
      ],
    );
  }

  Widget _buildMedicalVisionExact(bool isDarkMode, String currentLang) {
    return GestureDetector(
      onTap: () => _handleImageSource(context, ImageSource.camera, currentLang),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFFE6FFFA),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Medical Vision", style: TextStyle(color: Color(0xFF2C7A7B), fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 16),
            AspectRatio(
              aspectRatio: 1.5,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Image.network(
                      "https://images.unsplash.com/photo-1551076805-e1869033e561?q=80&w=2070&auto=format&fit=crop",
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: Colors.grey.shade200,
                        child: const Icon(Icons.medical_information, color: Color(0xFF38A899), size: 40),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(color: Color(0xFF38A899), shape: BoxShape.circle),
                      child: const Icon(Icons.play_arrow, color: Colors.white, size: 24),
                    ),
                    Positioned(
                      bottom: 12,
                      left: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                              Text(_t('live_ai_scan'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                          Text(_t('analyze_symptoms'), style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 10)),
                        ],
                      ),
                    )
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadReportExact(bool isDarkMode, String currentLang) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.teal.shade50, width: 2),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.teal.shade50, shape: BoxShape.circle),
            child: const Icon(Icons.drive_folder_upload_outlined, color: Color(0xFF38A899)),
          ),
          const SizedBox(height: 16),
          Text(_t('upload_report'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 4),
          const Text("PDF, JPG, or PNG (Max 10MB)", style: TextStyle(color: Colors.grey, fontSize: 10)),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => _handleImageSource(context, ImageSource.gallery, currentLang),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4FD1C5),
              elevation: 0,
              minimumSize: const Size(double.infinity, 45),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(_t('select_file'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildAiInsightsExact(bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_t('ai_insights_label'), style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
        const SizedBox(height: 16),
        _buildInsightItemExact(Icons.lightbulb_outline, "Your hydration levels seem slightly low. AI recommends increasing water intake by 500ml.", Colors.teal),
        const SizedBox(height: 16),
        _buildInsightItemExact(Icons.stars_outlined, "Success: You've maintained stable blood sugar for 14 consecutive days!", Colors.teal),
      ],
    );
  }

  Widget _buildInsightItemExact(IconData icon, String text, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 11, height: 1.5, fontWeight: FontWeight.w500)),
        ),
      ],
    );
  }

  Widget _buildNeedAssistanceExact(bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5F5),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          const Icon(Icons.emergency_outlined, color: Colors.redAccent, size: 22),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_t('need_assistance_label'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.redAccent)),
                Text(_t('quick_contact_text'), style: const TextStyle(color: Colors.grey, fontSize: 9)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
            child: const Icon(Icons.phone, color: Colors.white, size: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildAIAnalysisView(String currentLang) {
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
              // AI Health Assistant Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: isDarkMode ? const Color(0xFF2D3748) : Colors.white,
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(15),
                      blurRadius: 30,
                      offset: const Offset(0, 15),
                    )
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(
                            color: Color(0xFF005696),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.psychology, color: Colors.white, size: 28),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _t('ai_assistant_greeting'),
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: isDarkMode ? Colors.white : const Color(0xFF2D3748),
                                ),
                              ),
                              Text(_t('ai_assistant_status'), style: const TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Message Bubble
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDarkMode ? const Color(0xFF1A202C) : const Color(0xFFF0F4FF),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(24),
                          bottomLeft: Radius.circular(24),
                          bottomRight: Radius.circular(24),
                        ),
                      ),
                      child: Text(
                        _t('ai_assistant_intro'),
                        style: TextStyle(
                          fontSize: 16,
                          color: isDarkMode ? Colors.white70 : const Color(0xFF4A5568),
                          height: 1.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Suggestion Chips
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: ["Headache", "Fever", "Skin Rash", "Cough", "Eye Irritation", "Dental Pain"].map((label) {
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _aiAssistantController.text = label;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
                            ),
                            child: Text(
                              label,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF005696),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 32),

                    // Input Bar
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: isDarkMode ? Colors.black26 : const Color(0xFFF7FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _aiAssistantController,
                              style: const TextStyle(fontSize: 16),
                              decoration: const InputDecoration(
                                hintText: "Ask about symptoms...",
                                hintStyle: TextStyle(color: Colors.grey),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              if (!_isSpeechAvailable) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text("Speech recognition is not available"))
                                );
                                return;
                              }
                              _isListening ? _stopListening() : _startListening();
                            },
                            icon: Icon(
                                _isListening ? Icons.stop_circle : Icons.mic_none_outlined,
                                color: _isListening ? Colors.red : const Color(0xFF4FD1C5),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () async {
                              final query = _aiAssistantController.text.trim();
                              if (query.isEmpty) return;

                              setState(() => _aiAssistantController.clear());

                              // Show progress page
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => AiScanProgressPage(
                                    onCancel: () => Navigator.pop(context),
                                  ),
                                ),
                              );

                              try {
                                final diagnosis = await AIService.processAndSubmitScan(
                                  scanType: "Chat Assessment",
                                  queryText: query,
                                  language: currentLang,
                                );

                                if (!mounted) return;
                                Navigator.pop(context); // Dismiss progress page

                                if (diagnosis != null) {
                                  setState(() {
                                    _aiConversationHistory.add({'role': 'user', 'text': query});
                                  });
                                  _showAIResponse(
                                    context, 
                                    diagnosis.aiDiagnosis, 
                                    diagnosis.isEmergency, 
                                    history: List.from(_aiConversationHistory),
                                    diagnosis: diagnosis,
                                    lockMedication: true,
                                  );
                                  
                                  setState(() {
                                    _aiConversationHistory.add({'role': 'assistant', 'text': diagnosis.aiDiagnosis});
                                  });
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("AI assessment failed. Please check your connection and try again.")));
                                }
                              } catch (e) {
                                debugPrint("AI Assistant Error: $e");
                                if (mounted) {
                                  Navigator.pop(context); // Ensure progress page is dismissed on error
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: ${e.toString()}")));
                                }
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF005696),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            ),
                            child: const Text("Send", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 40),
              
              // Bottom Action Cards
              Row(
                children: [
                  Expanded(
                    child: _buildActionCard(
                      icon: Icons.note_add_outlined,
                      title: "Upload Report",
                      subtitle: "Analyze PDFs and Images",
                      color: const Color(0xFF3182CE),
                      onTap: () => _handleImageSource(context, ImageSource.gallery, currentLang),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: _buildActionCard(
                      icon: Icons.camera_alt_outlined,
                      title: "Capture Live Scan",
                      subtitle: "Real-time AI Vision",
                      color: const Color(0xFF4FD1C5),
                      onTap: () => _handleImageSource(context, ImageSource.camera, currentLang),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDarkMode = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF2D3748) : Colors.white,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(5),
              blurRadius: 15,
              offset: const Offset(0, 8),
            )
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 40),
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
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleImageSource(BuildContext context, ImageSource source, String currentLang) async {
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

      if (userPrompt == null) return;

      if (context.mounted) {
        // Show progress page
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AiScanProgressPage(
              onCancel: () => Navigator.pop(context),
            ),
          ),
        );
      }
      
      try {
        final diagnosis = await AIService.processAndSubmitScan(
          scanType: "Image Scan",
          queryText: "Please analyze this image for any health issues.",
          customPrompt: userPrompt,
          imageBytes: imageBytes,
          language: currentLang,
        );

        if (context.mounted) {
          Navigator.pop(context); // Dismiss progress page
          
          if (diagnosis != null) {
            _showAIResponse(
              context, 
              diagnosis.aiDiagnosis, 
              diagnosis.isEmergency, 
              imagePath: image.path,
              diagnosis: diagnosis,
              lockMedication: true,
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("AI image analysis failed.")));
          }
        }
      } catch (innerError) {
        if (context.mounted) {
          Navigator.pop(context); // Dismiss progress page on internal error
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Analysis Error: ${innerError.toString()}")));
        }
      }
    } catch (e) {
      debugPrint("Image Picker Error: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Could not access camera/gallery: $e")));
      }
    }
  }

  void _showAIResponse(BuildContext context, String response, bool isEmergency, {List<Map<String, String>>? history, String? imagePath, bool lockMedication = false, Diagnosis? diagnosis}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AiChatWidget(
        initialResponse: response,
        isEmergency: isEmergency,
        initialHistory: history ?? [],
        imagePath: imagePath,
        scanTitle: "AI Analysis",
        lockMedication: lockMedication,
        diagnosis: diagnosis,
      ),
    );
  }

  Widget _buildReportsView(String currentLang) {
    final isDarkMode = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    final user = FirebaseAuth.instance.currentUser;
    final isDesktop = ResponsiveLayout.isDesktop(context);

    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return _wrapWithMaxWidth(
      Padding(
        padding: EdgeInsets.symmetric(horizontal: isDesktop ? 40 : 0),
        child: Column(children: [
          Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: isDarkMode ? const Color(0xFF1E2633) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.withAlpha(20)),
                    ),
                    child: TextField(
                        style: TextStyle(color: isDarkMode ? Colors.white : Colors.black),
                        decoration: InputDecoration(
                          hintText: _t('search'),
                          hintStyle: const TextStyle(color: Colors.grey),
                          prefixIcon: const Icon(Icons.search, color: Colors.grey),
                          border: InputBorder.none
                        ))),
                const SizedBox(height: 24),
                SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                        children: _reportCategories.map((cat) {
                      bool isSel = _selectedReportCategory == cat;
                      return GestureDetector(
                          onTap: () => setState(() => _selectedReportCategory = cat),
                          child: Container(
                              margin: const EdgeInsets.only(right: 12),
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                              decoration: BoxDecoration(
                                  color: isSel ? (isDarkMode ? const Color(0xFF4FD1C5) : const Color(0xFF005696)) : (isDarkMode ? const Color(0xFF1E2633) : Colors.white),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: isSel ? (isDarkMode ? const Color(0xFF4FD1C5) : const Color(0xFF005696)) : Colors.grey.withAlpha(50))),
                              child: Text(cat, style: TextStyle(color: isSel ? (isDarkMode ? Colors.black : Colors.white) : Colors.grey, fontWeight: FontWeight.w700))));
                    }).toList())),
                const SizedBox(height: 32),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(_t('history'), style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : Colors.black)),
                  TextButton.icon(
                    onPressed: () {},
                    icon: Text(_t('sort_by'), style: TextStyle(color: isDarkMode ? const Color(0xFF4FD1C5) : const Color(0xFF005696))),
                    label: Icon(Icons.keyboard_arrow_down, size: 16, color: isDarkMode ? const Color(0xFF4FD1C5) : const Color(0xFF005696))
                  )
                ]),
              ])),
          Expanded(
            child: StreamBuilder<List<Diagnosis>>(
              stream: DiagnosisService.getUserDiagnosesStream(user.uid),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
                if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) return const Center(child: CircularProgressIndicator());

                final diagnoses = snapshot.data ?? [];
                final filtered = _selectedReportCategory == 'All' ? diagnoses : diagnoses.where((d) => d.scanType.toLowerCase() == _selectedReportCategory.toLowerCase()).toList();

                if (filtered.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    children: [
                      _buildInsightActionCard(currentLang),
                      const SizedBox(height: 40),
                      const Center(child: Text("No reports found.", style: TextStyle(color: Colors.grey))),
                    ],
                  );
                }

                if (!isDesktop) {
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) => DiagnosisStatusCard(diagnosis: filtered[index]),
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
                  itemCount: filtered.length,
                  itemBuilder: (context, index) => DiagnosisStatusCard(diagnosis: filtered[index]),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildInsightActionCard(String currentLang) {
    final isDarkMode = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E2633) : const Color(0xFFEBF8FF),
        borderRadius: BorderRadius.circular(24)
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.psychology_alt, color: isDarkMode ? const Color(0xFF4FD1C5) : const Color(0xFF005696), size: 24),
          const SizedBox(width: 12),
          Text(_t('ai_insight'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white70 : Colors.black))
        ]),
        const SizedBox(height: 16),
        Text(_t('unlock_insights'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : Colors.black)),
        const SizedBox(height: 20),
        InkWell(
            onTap: () => setState(() => _selectedIndex = 1),
            child: Row(children: [
              Text(_t('try_ai'), style: TextStyle(color: isDarkMode ? const Color(0xFF4FD1C5) : const Color(0xFF005696), fontWeight: FontWeight.bold)),
              const SizedBox(width: 6),
              Icon(Icons.arrow_forward, size: 18, color: isDarkMode ? const Color(0xFF4FD1C5) : const Color(0xFF005696))
            ]))
      ]),
    );
  }

  Widget _buildProfileTab(String currentLang) {
    if (_isProfileCompleted) {
      return ProfileView(
          onBack: () => setState(() => _selectedIndex = 0),
          currentLang: currentLang,
          localizedValues: Provider.of<LanguageProvider>(context, listen: false).localizedValues,
          onUpdate: () => setState(() {
                _isProfileCompleted = false;
                _currentProfileStep = 1;
              }));
    }
    return _buildProfileCreationFlow(currentLang);
  }

  Widget _buildProfileCreationFlow(String currentLang) {
    final isDarkMode = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    const Color primaryBlue = Color(0xFF005696);
    const Color tealGreen = Color(0xFF2C7A7B);
    final isDesktop = ResponsiveLayout.isDesktop(context);

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : const Color(0xFFF8FAFF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, size: 20, color: isDarkMode ? Colors.white : primaryBlue),
          onPressed: () {
            if (_currentProfileStep == 2) {
              setState(() => _currentProfileStep = 1);
            } else {
              setState(() => _selectedIndex = 0);
            }
          },
        ),
        title: Text(
          _t('create_profile'),
          style: TextStyle(color: isDarkMode ? Colors.white : primaryBlue, fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 60 : 24, vertical: 20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Progress Bar
                Container(
                  height: 6,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey.withAlpha(30),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: (MediaQuery.of(context).size.width > 800 ? 800 : MediaQuery.of(context).size.width) * (_currentProfileStep / 2) * 0.9,
                        decoration: BoxDecoration(
                          color: primaryBlue,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  "Step $_currentProfileStep of 2: ${_currentProfileStep == 1 ? "Basic Details" : "Medical Info"}",
                  style: const TextStyle(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 32),
                
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(40),
                  decoration: BoxDecoration(
                    color: isDarkMode ? const Color(0xFF2D3748) : Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: isDarkMode ? [] : [BoxShadow(color: Colors.black.withAlpha(5), blurRadius: 30, offset: const Offset(0, 15))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(_currentProfileStep == 1 ? Icons.person_outline : Icons.medical_services_outlined, color: primaryBlue, size: 28),
                          const SizedBox(width: 16),
                          Text(
                            _currentProfileStep == 1 ? "Personal Information" : "Health Overview",
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: primaryBlue),
                          ),
                        ],
                      ),
                      const SizedBox(height: 40),
                      _currentProfileStep == 1 ? _buildBasicInfoForm(currentLang) : _buildMedicalInfoForm(currentLang),
                    ],
                  ),
                ),
                
                const SizedBox(height: 40),
                
                // Continue Button
                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton(
                    onPressed: _isSavingProfile ? null : () {
                      if (_currentProfileStep == 1) {
                        setState(() => _currentProfileStep = 2);
                      } else {
                        _saveProfileToFirestore();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: tealGreen,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 8,
                    ),
                    child: _isSavingProfile ? const CircularProgressIndicator(color: Colors.white) : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _currentProfileStep == 1 ? "Continue to Medical Info" : "Complete Profile Setup",
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 12),
                        const Icon(Icons.arrow_forward, color: Colors.white),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 60),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBasicInfoForm(String currentLang) {
    return Column(
      children: [
        _buildProfileInputField("Full Name", "Enter your full name", _nameController),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: _buildProfileInputField("Age", "Years", _ageController, keyboardType: TextInputType.number)),
            const SizedBox(width: 20),
            Expanded(child: _buildProfileDropdownField("Gender", ['Male', 'Female', 'Other'], _selectedGender, (v) => setState(() => _selectedGender = v))),
          ],
        ),
        const SizedBox(height: 24),
        _buildProfileInputField("Mobile Number", "10-digit mobile", _mobileController, keyboardType: TextInputType.phone),
        const SizedBox(height: 24),
        _buildProfileInputField("Full Address", "Your current residential address", _addressController, maxLines: 2),
      ],
    );
  }

  Widget _buildMedicalInfoForm(String currentLang) {
    return Column(
      children: [
        _buildProfileDropdownField("Blood Group", ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'], _selectedBloodGroup, (v) => setState(() => _selectedBloodGroup = v)),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: _buildProfileInputField("Height (cm)", "e.g. 170", _heightController, keyboardType: TextInputType.number)),
            const SizedBox(width: 20),
            Expanded(child: _buildProfileInputField("Weight (kg)", "e.g. 70", _weightController, keyboardType: TextInputType.number)),
          ],
        ),
        const SizedBox(height: 24),
        _buildProfileInputField("Known Medical Issues", "e.g. Diabetes, Asthma", _medicalIssuesController),
        const SizedBox(height: 24),
        _buildProfileInputField("Allergies", "e.g. Penicillin, Pollen", _allergiesController),
      ],
    );
  }

  Widget _buildProfileInputField(String label, String hint, TextEditingController controller, {TextInputType keyboardType = TextInputType.text, int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF4A5568))),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15),
            filled: true,
            fillColor: const Color(0xFFF8FAFF),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade200)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade200)),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileDropdownField(String label, List<String> items, String? value, Function(String?) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF4A5568))),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              hint: Text("Select", style: TextStyle(color: Colors.grey.shade400, fontSize: 15)),
              value: (value != null && items.contains(value)) ? value : null,
              items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNavIcon(IconData icon, bool isSelected) {
    if (!isSelected) return Icon(icon, size: 24);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(color: const Color(0xFF4FD1C5), borderRadius: BorderRadius.circular(20)),
      child: Icon(icon, color: Colors.white, size: 24),
    );
  }

  Widget _buildVitalItem(IconData icon, String label, String value, String unit, Color color) {
    final isDarkMode = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    return Column(children: [
      Row(children: [Icon(icon, color: color, size: 20), const SizedBox(width: 8), Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.bold))]),
      const SizedBox(height: 12),
      RichText(
          text: TextSpan(children: [
        TextSpan(text: value, style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: isDarkMode ? Colors.white : Colors.black)),
        TextSpan(text: " $unit", style: const TextStyle(fontSize: 14, color: Colors.grey))
      ]))
    ]);
  }

  Widget _buildScanOption({required IconData icon, required String label, required Color bgColor, required Color iconColor, required VoidCallback onTap}) {
    final isDarkMode = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: isDarkMode ? [] : [BoxShadow(color: Colors.black.withAlpha(5), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: iconColor, size: 24)),
            const SizedBox(height: 8),
            Flexible(
              child: Text(
                label, 
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : Colors.black),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer(String currentLang) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);
    final user = FirebaseAuth.instance.currentUser;
    const Color primaryBlue = Color(0xFF005696);
    const Color sectionTitleColor = Color(0xFF718096);

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
      builder: (context, snapshot) {
        final userData = snapshot.data?.data() as Map<String, dynamic>?;
        final fullName = userData?['fullName'] ?? "User";
        final role = (userData?['role'] ?? "CHIEF HEALTH WORKER").toString().toUpperCase();
        final profilePic = userData?['profilePic'] as String?;

        return Drawer(
          backgroundColor: themeProvider.isDarkMode ? const Color(0xFF1A202C) : const Color(0xFFF3F5F9),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: primaryBlue.withValues(alpha: 0.3), width: 1.5),
                        ),
                        child: CircleAvatar(
                          radius: 26,
                          backgroundColor: Colors.white,
                          backgroundImage: profilePic != null ? NetworkImage(profilePic) : null,
                          child: profilePic == null ? const Icon(Icons.person, color: primaryBlue, size: 30) : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(fullName, style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: themeProvider.isDarkMode ? Colors.white : const Color(0xFF2D3748))),
                            Text(role, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF3182CE), letterSpacing: 0.8)),
                          ],
                        ),
                      ),
                      IconButton(icon: const Icon(Icons.close, color: Color(0xFF4A5568), size: 24), onPressed: () => Navigator.pop(context))
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      _buildSectionTitle(_t('menu_account'), sectionTitleColor),
                      _buildDrawerSection([
                        _buildDrawerItem(title: _t('menu_profile'), icon: Icons.person_outline, onTap: () { Navigator.pop(context); setState(() => _selectedIndex = 3); }),
                        _buildDrawerItem(title: _t('menu_edit_profile'), icon: Icons.edit_note_outlined, onTap: () { Navigator.pop(context); setState(() { _isProfileCompleted = false; _currentProfileStep = 1; _selectedIndex = 3; }); }),
                        _buildDrawerItem(title: _t('menu_settings'), icon: Icons.settings_outlined, onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsPage())); }),
                      ], themeProvider.isDarkMode),
                      const SizedBox(height: 20),
                      _buildSectionTitle(_t('menu_personalization'), sectionTitleColor),
                      _buildDrawerSection([
                        _buildDrawerItem(title: _t('menu_language'), icon: Icons.translate, subtitle: languageProvider.selectedLanguage, onTap: () { _showLanguagePicker(context, languageProvider); }),
                        _buildDrawerItem(title: _t('menu_theme'), icon: themeProvider.isDarkMode ? Icons.dark_mode_outlined : Icons.light_mode_outlined, trailing: Switch(value: themeProvider.isDarkMode, onChanged: (v) => themeProvider.toggleTheme(v), activeThumbColor: Colors.white, activeTrackColor: const Color(0xFF48BB78))),
                      ], themeProvider.isDarkMode),
                      const SizedBox(height: 20),
                      _buildSectionTitle(_t('menu_user_content'), sectionTitleColor),
                      _buildDrawerSection([
                        _buildDrawerItem(title: _t('menu_saved'), icon: Icons.bookmark_border, onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const SavedItemsPage())); }),
                        _buildDrawerItem(title: _t('menu_history'), icon: Icons.history, onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const HistoryPage())); }),
                      ], themeProvider.isDarkMode),
                      const SizedBox(height: 20),
                      _buildSectionTitle(_t('menu_support'), sectionTitleColor),
                      _buildDrawerSection([
                        _buildDrawerItem(title: _t('menu_help'), icon: Icons.help_outline, showArrow: false, onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const HelpPage())); }),
                        _buildDrawerItem(title: _t('menu_contact'), icon: Icons.mail_outline, showArrow: false, onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const ContactPage())); }),
                        _buildDrawerItem(title: _t('menu_faq'), icon: Icons.description_outlined, showArrow: false, onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const FAQPage())); }),
                        _buildDrawerItem(title: _t('logout'), icon: Icons.logout, showArrow: false, iconColor: Colors.redAccent, onTap: () async { final prefs = await SharedPreferences.getInstance(); await prefs.clear(); if (context.mounted) Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false); }),
                      ], themeProvider.isDarkMode),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionTitle(String title, Color color) {
    return Padding(padding: const EdgeInsets.only(left: 4, bottom: 8), child: Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color, letterSpacing: 1)));
  }

  Widget _buildDrawerSection(List<Widget> items, bool isDarkMode) {
    return Container(decoration: BoxDecoration(color: isDarkMode ? const Color(0xFF2D3748) : Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [if (!isDarkMode) BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))]), child: Column(children: items));
  }

  Widget _buildDrawerItem({required String title, required IconData icon, String? subtitle, Widget? trailing, bool showArrow = true, Color? iconColor, VoidCallback? onTap}) {
    final isDarkMode = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(20), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: Row(children: [Icon(icon, color: iconColor ?? const Color(0xFF005696), size: 22), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: isDarkMode ? Colors.white : const Color(0xFF2D3748))), if (subtitle != null) Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.grey))])), if (trailing != null) trailing else if (showArrow) const Icon(Icons.chevron_right, color: Colors.grey, size: 18)]))),
    );
  }

  void _showLanguagePicker(BuildContext context, LanguageProvider provider) {
    String tempSelected = provider.selectedLanguage;
    final Map<String, String> nativeNames = {
      'English': 'English',
      'Hindi': 'हिन्दी',
      'Hinglish': 'Hinglish',
      'Telugu': 'తెలుగు',
      'Tamil': 'தமிழ்',
      'Marathi': 'मराठी',
      'Bengali': 'বাংলা',
      'Gujarati': 'ગુજરાતી',
      'Kannada': 'ಕನ್ನಡ',
      'Malayalam': 'മലയാളം',
      'Punjabi': 'ਪੰਜਾਬੀ'
    };
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.9,
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFF),
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Color(0xFF005696)),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const Expanded(
                          child: Text(
                            "Language",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF005696),
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      itemCount: provider.languages.length,
                      itemBuilder: (context, index) {
                        final lang = provider.languages[index];
                        final isSelected = tempSelected == lang;
                        return GestureDetector(
                          onTap: () => setModalState(() => tempSelected = lang),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFEBF8FF) : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF005696) : Colors.transparent,
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.02),
                                  blurRadius: 5,
                                )
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 45,
                                  height: 45,
                                  decoration: BoxDecoration(
                                    color: isSelected ? const Color(0xFF005696) : const Color(0xFFF1F5F9),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: lang == 'English'
                                        ? Text(
                                            "US",
                                            style: TextStyle(
                                              color: isSelected ? Colors.white : Colors.grey,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          )
                                        : Icon(
                                            Icons.translate,
                                            color: isSelected ? Colors.white : const Color(0xFF005696),
                                            size: 20,
                                          ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        lang,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      Text(
                                        nativeNames[lang] ?? lang,
                                        style: const TextStyle(
                                          color: Colors.grey,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected ? const Color(0xFF2F855A) : Colors.grey[300]!,
                                      width: 2,
                                    ),
                                    color: isSelected ? const Color(0xFF2F855A) : Colors.transparent,
                                  ),
                                  child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 16) : null,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Container(
                      width: double.infinity,
                      height: 55,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF005696), Color(0xFF2C7A7B)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                      ),
                      child: ElevatedButton(
                        onPressed: () {
                          provider.changeLanguage(tempSelected);
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: const Text(
                          "Apply Selection",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class SimpleLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF005696)..strokeWidth = 3..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    final path = Path();
    path.moveTo(0, size.height * 0.8);
    path.quadraticBezierTo(size.width * 0.25, size.height * 0.7, size.width * 0.5, size.height * 0.9);
    path.quadraticBezierTo(size.width * 0.75, size.height * 0.1, size.width, size.height * 0.5);
    canvas.drawPath(path, paint);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class SparklinePainter extends CustomPainter {
  final Color color;
  SparklinePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(0, size.height * 0.7);
    path.lineTo(size.width * 0.15, size.height * 0.7);
    path.lineTo(size.width * 0.2, size.height * 0.4);
    path.lineTo(size.width * 0.25, size.height * 0.8);
    path.lineTo(size.width * 0.3, size.height * 0.2);
    path.lineTo(size.width * 0.35, size.height * 0.7);
    path.lineTo(size.width * 0.6, size.height * 0.7);
    path.lineTo(size.width * 0.65, size.height * 0.1);
    path.lineTo(size.width * 0.7, size.height * 0.9);
    path.lineTo(size.width * 0.75, size.height * 0.7);
    path.lineTo(size.width, size.height * 0.7);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
