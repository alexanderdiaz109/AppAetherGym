import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aether_gym/core/services/notification_service.dart';
import 'package:aether_gym/features/auth/login_screen.dart';
import 'package:aether_gym/features/home/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aether_gym/features/onboarding/onboarding_screen.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://fwbxtmyrurfufytdhmkm.supabase.co',
    anonKey: 'sb_publishable_G6GYGTETg1uprqxpOljezQ_NgeR6kHJ',
  );

  await NotificationService.init();

  runApp(const AetherGymApp());
}

// La raíz de la interfaz de Aether Gym
class AetherGymApp extends StatelessWidget {
  const AetherGymApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aether Gym',
      debugShowCheckedModeBanner:
          false, // Quita la molesta etiqueta roja de "DEBUG"
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(
          0xFF050505,
        ), // Fondo ultra oscuro OLED
        primaryColor: const Color(
          0xFF00E5FF,
        ), // Cian Neón para botones primarios
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00E5FF),
          secondary: Color(0xFFFF3D00), // Rojo Acento para músculos y fallos
          surface: Color(0xFF1E1E1E), // Color base para las tarjetas (Cards)
        ),
        fontFamily: 'Roboto', // Puedes cambiarlo a tu fuente preferida después
      ),
      home: const SplashScreen(),
    );
  }
}

// Pantalla inicial de carga (Splash Screen)
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _redirect();
  }

  Future<void> _redirect() async {
    // Simulamos una carga de 2.5 segundos para que aprecies el diseño inicial
    await Future.delayed(const Duration(milliseconds: 2500));
    
    // El cliente de Supabase revisa automáticamente si hay una sesión guardada en el dispositivo
    final session = Supabase.instance.client.auth.currentSession;

    if (!mounted) return;

    if (session != null) {
      // SI HAY SESIÓN: Revisar si ya vio el tutorial
      final prefs = await SharedPreferences.getInstance();
      final hasSeenTutorial = prefs.getBool('has_seen_tutorial') ?? false;

      if (!mounted) return;

      if (hasSeenTutorial) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const OnboardingScreen()),
        );
      }
    } else {
      // SI NO HAY SESIÓN: Redirige a la pantalla de Login
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'AETHER',
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.bold,
                color: Color(0xFF00E5FF),
                letterSpacing: 8,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'La Fórmula de la Disciplina',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
                letterSpacing: 2,
              ),
            ),
            SizedBox(height: 60),
            CircularProgressIndicator(color: Color(0xFF00E5FF)),
          ],
        ),
      ),
    );
  }
}
