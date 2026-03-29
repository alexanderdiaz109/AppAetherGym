import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aether_gym/features/home/home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, String>> _tutorialData = [
    {
      "title": "BIENVENIDO A AETHER",
      "subtitle": "La fórmula de la disciplina.",
      "desc": "Esta no es una app de notas común. Es tu centro de mando para forjar un físico de élite. Desliza para entender tus herramientas.",
      "icon": "⚡"
    },
    {
      "title": "MODO HIERRO VS GUARDIÁN",
      "subtitle": "Tu pestaña de Inicio",
      "desc": "• Modo Hierro: Aquí verás tu rutina del día y activarás el cronómetro para entrenar.\n• Modo Guardián: Protege tu racha de días entrenados. Si faltas mucho, el Guardián se duerme.",
      "icon": "🛡️"
    },
    {
      "title": "EL PLAN Y EL CATÁLOGO",
      "subtitle": "Tu pestaña de Plan",
      "desc": "Ve al 'Catálogo Aether' para elegir rutinas probadas por la ciencia (como PPL o Weider). Al darle 'Comenzar', se asignarán automáticamente a tu Inicio.",
      "icon": "📋"
    },
    {
      "title": "CONFIGURA TU SEMANA",
      "subtitle": "Tu pestaña de Perfil",
      "desc": "El sistema necesita saber qué días planeas ir al gym. Ve a Perfil > Toca el ícono de calendario en tu Flujo de Disciplina y selecciona tus días (Ej: Lunes a Viernes).",
      "icon": "📅"
    }
  ];

  Future<void> _completeTutorial() async {
    // Guardamos en memoria que ya vio el tutorial para no molestar de nuevo
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_tutorial', true);

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090A0F), // V1.0 Dark Background
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemCount: _tutorialData.length,
                itemBuilder: (context, index) {
                  final data = _tutorialData[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 30),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.all(35),
                        decoration: BoxDecoration(
                          color: const Color(0xFF13151E),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.2)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF00E5FF).withOpacity(0.08),
                              blurRadius: 40,
                              spreadRadius: 5,
                            )
                          ]
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(25),
                              decoration: BoxDecoration(
                                color: const Color(0xFF00E5FF).withOpacity(0.1),
                                shape: BoxShape.circle,
                                border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.3), width: 2),
                              ),
                              child: Text(data["icon"]!, style: const TextStyle(fontSize: 65, shadows: [Shadow(color: Color(0xFF00E5FF), blurRadius: 20)])),
                            ),
                            const SizedBox(height: 40),
                            Text(
                              data["title"]!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFF00E5FF),
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 2.5,
                              ),
                            ),
                            const SizedBox(height: 15),
                            Text(
                              data["subtitle"]!,
                              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1),
                            ),
                            const SizedBox(height: 25),
                            Text(
                              data["desc"]!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey[400], fontSize: 14, height: 1.6),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            
            // Indicadores de puntitos
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _tutorialData.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  height: 10,
                  width: _currentPage == index ? 25 : 10,
                  decoration: BoxDecoration(
                    color: _currentPage == index ? const Color(0xFF00E5FF) : Colors.white24,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 40),
            
            // Botón de acción
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
              child: ElevatedButton(
                onPressed: () {
                  if (_currentPage == _tutorialData.length - 1) {
                    _completeTutorial();
                  } else {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _currentPage == _tutorialData.length - 1 
                      ? const Color(0xFF00E676) 
                      : const Color(0xFF13151E),
                  foregroundColor: _currentPage == _tutorialData.length - 1 ? Colors.black : const Color(0xFF00E5FF),
                  minimumSize: const Size(double.infinity, 60),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  side: _currentPage == _tutorialData.length - 1 
                      ? BorderSide.none 
                      : const BorderSide(color: Color(0xFF1E1E2C), width: 2),
                ),
                child: Text(
                  _currentPage == _tutorialData.length - 1 ? "ENTRAR AL TEMPLO" : "SIGUIENTE",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
