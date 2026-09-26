import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'login_screen.dart';
import 'language_provider.dart';
import 'core/responsive.dart';

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  // Translation Map for Categories Page
  final Map<String, Map<String, String>> _localizedValues = {
    'English': {
      'title': 'Who is using the app?',
      'subtitle': 'Select your role to personalize your experience.',
      'asha_title': 'ASHA Worker',
      'asha_desc': 'Government-trained community healthcare professional managing rural health records.',
      'user_title': 'General User',
      'user_desc': 'Access healthcare services, teleconsultations, and AI medical assistance.',
    },
    'Hinglish': {
      'title': 'App kaun use kar raha hai?',
      'subtitle': 'Personalized experience ke liye apni role select karein.',
      'asha_title': 'ASHA Worker',
      'asha_desc': 'Government-trained healthcare professional jo rural records manage karte hain.',
      'user_title': 'General User',
      'user_desc': 'Healthcare services, teleconsultations aur AI medical help access karein.',
    },
    'Hindi': {
      'title': 'ऐप का उपयोग कौन कर रहा है?',
      'subtitle': 'अपने अनुभव को निजीकृत करने के लिए अपनी भूमिका चुनें।',
      'asha_title': 'आशा कार्यकर्ता',
      'asha_desc': 'ग्रामीण स्वास्थ्य रिकॉर्ड का प्रबंधन करने वाले सरकारी प्रशिक्षित सामुदायिक स्वास्थ्य पेशेवर।',
      'user_title': 'सामान्य उपयोगकर्ता',
      'user_desc': 'स्वास्थ्य सेवाओं, टेलीपरामर्श और एआई चिकित्सा सहायता तक पहुंचें।',
    },
    'Marathi': {
      'title': 'अॅप कोण वापरत आहे?',
      'subtitle': 'तुमचा अनुभव वैयक्तिकृत करण्यासाठी तुमची भूमिका निवडा.',
      'asha_title': 'आशा सेविका',
      'asha_desc': 'ग्रामीण आरोग्य नोंदी व्यवस्थापित करणारे सरकारी प्रशिक्षित समुदाय आरोग्य व्यावसायिक.',
      'user_title': 'सामान्य वापरकर्ता',
      'user_desc': 'आरोग्य सेवा, टेलिकन्सल्टेशन आणि एआय वैद्यकीय मदतीचा लाभ घ्या.',
    },
    'Bengali': {
      'title': 'কে অ্যাপটি ব্যবহার করছেন?',
      'subtitle': 'আপনার অভিজ্ঞতা ব্যক্তিগতকৃত করতে আপনার ভূমিকা নির্বাচন করুন।',
      'asha_title': 'আশা কর্মী',
      'asha_desc': 'পল্লী স্বাস্থ্য রেকর্ড পরিচালনাকারী সরকারি-প্রশিক্ষিত কমিউনিটি স্বাস্থ্যসেবা পেশাদার।',
      'user_title': 'সাধারণ ব্যবহারকারী',
      'user_desc': 'স্বাস্থ্যসেবা, টেলি-পরামর্শ এবং এআই চিকিৎসা সহায়তা গ্রহণ করুন।',
    },
    'Telugu': {
      'title': 'యాప్‌ను ఎవరు ఉపయోగిస్తున్నారు?',
      'subtitle': 'మీ అనుభవాన్ని వ్యక్తిగతీకరించడానికి మీ పాత్రను ఎంచుకోండి.',
      'asha_title': 'ఆశా కార్యకర్త',
      'asha_desc': 'గ్రామీణ ఆరోగ్య రికార్డులను నిర్వహించే ప్రభుత్వ శిక్షణ పొందిన కమ్యూనిటీ హెల్త్‌కేర్ ప్రొఫెషనల్.',
      'user_title': 'సాధారణ వినియోగదారు',
      'user_desc': 'ఆరోగ్య సేవలు, టెలికన్సల్టేషన్లు మరియు AI వైద్య సహాయాన్ని పొందండి.',
    },
    'Tamil': {
      'title': 'செயலியை யார் பயன்படுத்துகிறார்கள்?',
      'subtitle': 'உங்கள் அனுபவத்தைத் தனிப்பயனாக்க உங்கள் பாத்திரத்தைத் தேர்ந்தெடுக்கவும்.',
      'asha_title': 'ஆஷா பணியாளர்',
      'asha_desc': 'கிராமப்புற சுகாதார பதிவுகளை நிர்வகிக்கும் அரசு பயிற்சி பெற்ற சமூக சுகாதார நிபுணர்.',
      'user_title': 'பொது பயனர்',
      'user_desc': 'சுகாதார சேவைகள், தொலைத்தொடர்பு ஆலோசனைகள் மற்றும் AI மருத்துவ உதவியைப் பெறுங்கள்.',
    },
    'Gujarati': {
      'title': 'એપનો ઉપયોગ કોણ કરી રહ્યું છે?',
      'subtitle': 'તમારા અનુભવને વ્યક્તિગત કરવા માટે તમારી ભૂમિકા પસંદ કરો.',
      'asha_title': 'આશા કાર્યકર',
      'asha_desc': 'ગ્રામીણ આરોગ્ય રેકોર્ડનું સંચાલન કરતા સરકારી તાલીમ પામેલા સમુદાય આરોગ્ય સંભાળ વ્યવસાયિક.',
      'user_title': 'સામાન્ય વપરાશકર્તા',
      'user_desc': 'ਆਰੋਗਿਆ ਸੇਵਾਵਾਂ, ਟੈਲੀ-ਕੰਸલਟેਸ਼ਨ ਅਤੇ AI ਮੈਡੀਕਲ ਸਹਾਇਤਾ ਤੱਕ ਪਹੁੰਚ ਕਰੋ।',
    },
    'Kannada': {
      'title': 'ಅಪ್ಲಿಕೇಶನ್ ಅನ್ನು ಯಾರು ಬಳಸುತ್ತಿದ್ದಾರೆ?',
      'subtitle': 'ನಿಮ್ಮ ಅನುಭವವನ್ನು ವೈಯಕ್ತೀಕರಿಸಲು ನಿಮ್ಮ ಪಾತ್ರವನ್ನು ಆರಿಸಿ.',
      'asha_title': 'ಆಶಾ ಕಾರ್ಯಕರ್ತೆ',
      'asha_desc': 'ಗ್ರಾಮೀಣ आरोग्य ದಾಖಲೆಗಳನ್ನು ನಿರ್ವಹಿಸುವ ಸರ್ಕಾರಿ ತರಬೇತಿ ಪಡೆದ ಸಮುದಾಯ ಆರೋಗ್ಯ ವೃತ್ತಿಪರರು.',
      'user_title': 'ಸಾಮಾನ್ಯ ಬಳಕೆದಾರ',
      'user_desc': 'ಆರೋಗ್ಯ ಸೇವೆಗಳು, ಟೆಲಿಕನ್ಸಲ್ಟೇಶನ್‌ಗಳು ಮತ್ತು AI ವೈದ್ಯಕೀಯ ಸಹಾಯವನ್ನು ಪಡೆಯಿರಿ.',
    },
    'Malayalam': {
      'title': 'ആരാണ് ആപ്പ് ഉപയോഗിക്കുന്നത്?',
      'subtitle': 'നിങ്ങളുടെ അനുഭവം വ്യക്തിഗതമാക്കുന്നതിന് നിങ്ങളുടെ റോൾ തിരഞ്ഞെടുക്കുക.',
      'asha_title': 'ആശ വർക്കർ',
      'asha_desc': 'ഗ്രാമീണ ആരോഗ്യ രേഖകൾ കൈകാര്യം ചെയ്യുന്ന സർക്കാർ പരിശീലനം ലഭിച്ച കമ്മ്യൂണിటీ ഹെల్ത്ത് കെയർ പ്രൊഫഷണൽ.',
      'user_title': 'സാധാരണ ഉപയോക്താവ്',
      'user_desc': 'ಆരോഗ്യ സേവനങ്ങൾ, ടെലികൺസൾട്ടേഷനുകൾ, AI മെഡിക്കల్ സഹായം എന്നിവ നേടുക.',
    },
    'Punjabi': {
      'title': 'ਐਪ ਕੌਣ ਵਰਤ ਰਿਹਾ ਹੈ?',
      'subtitle': 'ਆਪਣੇ ਤਜ਼ਰਬੇ ਨੂੰ ਨਿਜੀ ਬਣਾਉਣ ਲਈ ਆਪਣੀ ਭੂਮਿਕਾ ਚੁਣੋ।',
      'asha_title': 'ਆਸ਼ਾ ਵਰਕਰ',
      'asha_desc': 'ਪੇਂਡੂ ਸਿਹਤ ਰਿਕਾਰਡਾਂ ਦਾ ਪ੍ਰਬੰਧਨ ਕਰਨ ਵਾਲੇ ਸਰਕਾਰੀ ਸਿਖਲਾਈ ਪ੍ਰਾਪਤ ਕਮਿਊਨਿਟੀ ਹੈਲਥਕੇਅਰ ਪੇਸ਼ੇਵਰ।',
      'user_title': 'ਆਮ ਉਪਭੋਗਤਾ',
      'user_desc': 'ਸਿਹਤ ਸੇਵਾਵਾਂ, ਟੈਲੀ-ਕੰਸਲਟੇਸ਼ਨ ਅਤੇ AI ਮੈਡੀਕલ ਸਹਾਇਤਾ ਤੱਕ ਪਹੁੰਚ ਕਰੋ।',
    },
  };

  String _t(String key, String lang) {
    return _localizedValues[lang]?[key] ?? _localizedValues['English']?[key] ?? key;
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xFF2C7A7B);
    const Color secondaryColor = Color(0xFF4A5568);
    const Color bgColor = Color(0xFFF8FAFF);
    final languageProvider = Provider.of<LanguageProvider>(context);
    final isDesktop = ResponsiveLayout.isDesktop(context);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    
                    // 1. Language Picker Dropdown (Top Right)
                    Align(
                      alignment: Alignment.topRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: languageProvider.selectedLanguage,
                            icon: const Icon(Icons.keyboard_arrow_down, size: 18, color: Colors.grey),
                            style: const TextStyle(color: secondaryColor, fontSize: 13, fontWeight: FontWeight.w500),
                            onChanged: (String? newValue) {
                              if (newValue != null) {
                                languageProvider.changeLanguage(newValue);
                              }
                            },
                            items: languageProvider.languages.map<DropdownMenuItem<String>>((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Row(
                                  children: [
                                    const Icon(Icons.language, size: 14, color: Colors.grey),
                                    const SizedBox(width: 6),
                                    Text(value),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),
                    
                    // Header: Logo
                    Image.asset(
                      'assets/logo 2.png',
                      height: isDesktop ? 180 : 140,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.add_box_outlined, color: Color(0xFF4FD1C5), size: 32),
                            const SizedBox(width: 10),
                            Text(
                              "Gramin Vaidya",
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: primaryColor.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 1),
                    // Title
                    Text(
                      _t('title', languageProvider.selectedLanguage),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: isDesktop ? 36 : 28,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF2D3748),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Subtitle
                    Text(
                      _t('subtitle', languageProvider.selectedLanguage),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: secondaryColor.withValues(alpha: 0.7),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 50),
                    
                    // Cards Grid or Column
                    if (isDesktop)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _roleCard(
                              context,
                              title: _t('asha_title', languageProvider.selectedLanguage),
                              description: _t('asha_desc', languageProvider.selectedLanguage),
                              icon: Icons.medical_services,
                              iconColor: const Color(0xFF3182CE),
                              iconBgColor: const Color(0xFFEBF8FF),
                              role: UserRole.asha,
                            ),
                          ),
                          const SizedBox(width: 32),
                          Expanded(
                            child: _roleCard(
                              context,
                              title: _t('user_title', languageProvider.selectedLanguage),
                              description: _t('user_desc', languageProvider.selectedLanguage),
                              icon: Icons.people_alt,
                              iconColor: primaryColor,
                              iconBgColor: const Color(0xFFE6FFFA),
                              role: UserRole.user,
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        children: [
                          _roleCard(
                            context,
                            title: _t('asha_title', languageProvider.selectedLanguage),
                            description: _t('asha_desc', languageProvider.selectedLanguage),
                            icon: Icons.medical_services,
                            iconColor: const Color(0xFF3182CE),
                            iconBgColor: const Color(0xFFEBF8FF),
                            role: UserRole.asha,
                          ),
                          const SizedBox(height: 24),
                          _roleCard(
                            context,
                            title: _t('user_title', languageProvider.selectedLanguage),
                            description: _t('user_desc', languageProvider.selectedLanguage),
                            icon: Icons.people_alt,
                            iconColor: primaryColor,
                            iconBgColor: const Color(0xFFE6FFFA),
                            role: UserRole.user,
                          ),
                        ],
                      ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _roleCard(
    BuildContext context, {
    required String title,
    required String description,
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required UserRole role,
  }) {
    final isDesktop = ResponsiveLayout.isDesktop(context);
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(context, '/login', arguments: role);
      },
      child: Container(
        height: isDesktop ? 300 : null,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: isDesktop ? MainAxisAlignment.center : MainAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: iconColor, size: 40),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D3748),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                color: const Color(0xFF4A5568).withValues(alpha: 0.8),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
