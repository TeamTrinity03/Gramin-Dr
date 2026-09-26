import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'login_screen.dart';
import 'categories_page.dart';
import 'user_home_page.dart';
import 'asha_home_page.dart';
import 'welcome_page.dart';
import 'language_provider.dart';
import 'theme_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint("Firebase initialization warning (safe fallback): $e");
  }
  
  SharedPreferences? prefs;
  bool isLoggedIn = false;
  String? userRole;

  try {
    prefs = await SharedPreferences.getInstance();
    isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    userRole = prefs.getString('userRole');
  } catch (e) {
    debugPrint("SharedPreferences error: $e");
  }

  String initialRoute = '/';
  if (isLoggedIn && userRole != null) {
    if (userRole == 'user') {
      initialRoute = '/user_home';
    } else if (userRole == 'asha') {
      initialRoute = '/asha_home';
    } else {
      initialRoute = '/home';
    }
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => LanguageProvider()),
        ChangeNotifierProvider(create: (context) => ThemeProvider()),
      ],
      child: MyApp(initialRoute: initialRoute),
    ),
  );
}

class MyApp extends StatelessWidget {
  final String initialRoute;
  const MyApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'Gramin Vaidya',
          debugShowCheckedModeBanner: false,
          themeMode: themeProvider.themeMode,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2C7A7B)),
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFFF8FAFF),
            cardColor: Colors.white,
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF2C7A7B),
              brightness: Brightness.dark,
              surface: const Color(0xFF1A202C),
            ),
            useMaterial3: true,
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF121212),
            cardColor: const Color(0xFF1E2633),
          ),
          initialRoute: initialRoute,
          routes: {
            '/': (context) => const WelcomePage(),
            '/categories': (context) => const CategoriesPage(),
            '/home': (context) => const HomePage(),
            '/user_home': (context) => const UserHomeScreen(),
            '/asha_home': (context) => const _AshaRouteGuard(child: AshaHomeScreen()),
          },
          onGenerateRoute: (settings) {
            if (settings.name == '/login') {
              final role = (settings.arguments as UserRole?) ?? UserRole.user;
              return MaterialPageRoute(
                builder: (context) => LoginScreen(role: role),
              );
            }
            return null;
          },
        );
      },
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Home Dashboard"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              if (context.mounted) {
                Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
              }
            },
          )
        ],
      ),
      body: const Center(
        child: Text("Successfully Logged In!", style: TextStyle(fontSize: 20)),
      ),
    );
  }
}

class _AshaRouteGuard extends StatefulWidget {
  final Widget child;
  const _AshaRouteGuard({required this.child});

  @override
  State<_AshaRouteGuard> createState() => _AshaRouteGuardState();
}

class _AshaRouteGuardState extends State<_AshaRouteGuard> {
  bool? _isAuthorized;

  @override
  void initState() {
    super.initState();
    _checkAuthorization();
  }

  Future<void> _checkAuthorization() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString('userRole');
    if (mounted) {
      setState(() {
        _isAuthorized = (role == 'asha');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isAuthorized == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!_isAuthorized!) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacementNamed(context, '/');
      });
      return const SizedBox.shrink();
    }
    return widget.child;
  }
}

