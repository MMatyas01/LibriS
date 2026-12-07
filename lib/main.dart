import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/splash_screen.dart';
import 'services/preferences_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LibriS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final PreferencesService _preferencesService = PreferencesService();

  bool _isLoading = true;
  Widget? _destination;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // 1. Elindítjuk az adatok betöltését a háttérben
    final bool rememberMe = await _preferencesService.getRememberMe();

    if (!rememberMe && FirebaseAuth.instance.currentUser != null) {
      await FirebaseAuth.instance.signOut();
    }

    final User? currentUser = FirebaseAuth.instance.currentUser;
    final Widget nextScreen = (currentUser != null && rememberMe)
        ? const MainNavigationScreen()
        : const LoginScreen();

    // 2. Megvárjuk, amíg a splash screen animáció lejátszódik (5.2 másodperc)
    // Ezt az időt az AnimatedLibrisLogo animációjának hosszához igazítottuk.
    await Future.delayed(const Duration(milliseconds: 5200));

    if (!mounted) return;

    // 3. Beállítjuk a célképernyőt
    setState(() {
      _destination = nextScreen;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SplashScreen();
    }

    return _destination!;
  }
}