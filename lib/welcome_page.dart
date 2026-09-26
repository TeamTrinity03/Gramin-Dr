import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'language_provider.dart';
import 'core/responsive.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  String _t(String key) {
    return Provider.of<LanguageProvider>(context, listen: false).translate(key);
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xFF2C7A7B);
    final languageProvider = Provider.of<LanguageProvider>(context);
    final isDesktop = ResponsiveLayout.isDesktop(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFF),
      body: SafeArea(
        child: Stack(
          children: [
            // Language Toggle (Top Right)
            Positioned(
              top: 20,
              right: 24,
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
                    style: const TextStyle(color: Color(0xFF4A5568), fontSize: 13, fontWeight: FontWeight.w500),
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
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isDesktop ? 1000 : double.infinity),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: isDesktop ? _buildDesktopLayout(primaryColor) : _buildMobileLayout(primaryColor),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopLayout(Color primaryColor) {
    return Row(
      children: [
        Expanded(
          flex: 1,
          child: Image.asset(
            'assets/welcomelogo.png',
            height: 400,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Icon(Icons.health_and_safety, size: 200, color: Color(0xFF2C7A7B));
            },
          ),
        ),
        const SizedBox(width: 60),
        Expanded(
          flex: 1,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _t('Welcome To Gramin Dr.🩺'),
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF2D3748),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                "Bridging the Gap in Rural Healthcare with Advanced AI Diagnosis and Support.",
                style: TextStyle(fontSize: 18, color: Colors.grey, height: 1.6),
              ),
              const SizedBox(height: 50),
              SizedBox(
                width: 250,
                height: 60,
                child: ElevatedButton(
                  onPressed: () => Navigator.pushNamed(context, '/categories'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 10,
                    shadowColor: primaryColor.withValues(alpha: 0.4),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _t('Start'),
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      const Icon(Icons.arrow_forward, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(Color primaryColor) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Welcome Logo
        Image.asset(
          'assets/welcomelogo.png',
          height: 150,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return const Icon(Icons.health_and_safety, size: 100, color: Color(0xFF2C7A7B));
          },
        ),
        const SizedBox(height: 40),
        // Welcome Text
        Text(
          _t('Welcome To Gramin Dr.🩺'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D3748),
          ),
        ),
        const SizedBox(height: 60),
        // Get Started Button
        SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton(
            onPressed: () => Navigator.pushNamed(context, '/categories'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              _t('Start'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
