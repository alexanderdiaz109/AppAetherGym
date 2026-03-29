import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aether_gym/features/routines/create_routine_screen.dart';
import 'package:aether_gym/features/routines/routine_detail_screen.dart';
import 'package:aether_gym/features/routines/exercise_browser_screen.dart';

class RoutinesScreen extends StatefulWidget {
  const RoutinesScreen({super.key});

  @override
  State<RoutinesScreen> createState() => _RoutinesScreenState();
}

class _RoutinesScreenState extends State<RoutinesScreen> {
  // Lista donde guardaremos tus rutinas reales
  List<Map<String, dynamic>> _aetherCatalog = [];
  List<Map<String, dynamic>> _myRoutines = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchRoutines();
  }

  // --- LÓGICA: TRAER RUTINAS DE SUPABASE ---
  Future<void> _fetchRoutines() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser!.id;
      
      // Traer las del Catálogo (is_official = true)
      final catalogData = await Supabase.instance.client
          .from('routines')
          .select()
          .eq('is_official', true);

      // Traer las tuyas (creator_id = mi id)
      final myData = await Supabase.instance.client
          .from('routines')
          .select()
          .eq('creator_id', userId);

      if (mounted) {
        setState(() {
          _aetherCatalog = List<Map<String, dynamic>>.from(catalogData);
          _myRoutines = List<Map<String, dynamic>>.from(myData);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const PreferredSize(
          preferredSize: Size.fromHeight(50),
          child: TabBar(
            indicatorColor: Color(0xFF00E5FF),
            labelColor: Color(0xFF00E5FF),
            unselectedLabelColor: Colors.grey,
            dividerColor: Colors.transparent,
            tabs: [
              Tab(text: 'CATÁLOGO AETHER'),
              Tab(text: 'MIS RUTINAS'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildAetherCatalog(),
            _buildMyRoutinesList(), // <-- Aquí mostraremos tus datos
          ],
        ),
        floatingActionButton: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Botón secundario: Biblioteca de ejercicios
            FloatingActionButton.extended(
              heroTag: 'biblioteca',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ExerciseBrowserScreen(),
                  ),
                );
              },
              backgroundColor: const Color(0xFF1E1E1E),
              foregroundColor: const Color(0xFF00E5FF),
              elevation: 2,
              icon: const Icon(Icons.fitness_center),
              label: const Text('Biblioteca', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 10),
            // Botón principal: Crear Rutina
            FloatingActionButton.extended(
              heroTag: 'crear',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CreateRoutineScreen()),
                ).then((_) => _fetchRoutines());
              },
              backgroundColor: const Color(0xFF00E5FF),
              foregroundColor: Colors.black,
              icon: const Icon(Icons.add),
              label: const Text('Crear Rutina', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  // --- UI: LISTADO DE MIS RUTINAS REALES ---
  Widget _buildMyRoutinesList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF)));
    }

    if (_errorMessage != null) {
      return Center(child: Text('Error: $_errorMessage', style: const TextStyle(color: Colors.red), textAlign: TextAlign.center));
    }

    if (_myRoutines.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _myRoutines.length,
      itemBuilder: (context, index) {
        final routine = _myRoutines[index];
        return _buildRoutineCard(
          routineId: routine['id'],
          title: routine['name'],
          focus: 'Personalizada',
          days: routine['days_per_week'] ?? 0,
          color: const Color(0xFF00E5FF),
          icon: Icons.person_pin_circle_outlined,
          isCustom: true,
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.library_add_outlined, size: 80, color: Colors.grey.withOpacity(0.3)),
          const SizedBox(height: 20),
          const Text('Aún no tienes rutinas propias', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
        ],
      ),
    );
  }

  Widget _buildAetherCatalog() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF)));
    }

    if (_errorMessage != null) {
      return Center(child: Text('Error: $_errorMessage', style: const TextStyle(color: Colors.red), textAlign: TextAlign.center));
    }

    if (_aetherCatalog.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bolt, size: 80, color: Colors.grey.withOpacity(0.3)),
            const SizedBox(height: 20),
            const Text('El Catálogo aún se está forjando', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _aetherCatalog.length,
      itemBuilder: (context, index) {
        final routine = _aetherCatalog[index];
        return _buildRoutineCard(
          routineId: routine['id'],
          title: routine['name'],
          focus: 'Oficial',
          days: routine['days_per_week'] ?? 0,
          color: const Color(0xFFFFD600),
          icon: Icons.sports_gymnastics,
        );
      },
    );
  }

  Widget _buildRoutineCard({
    required String routineId, 
    required String title, 
    required String focus, 
    required int days, 
    required Color color, 
    required IconData icon,
    bool isCustom = false,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RoutineDetailScreen(routineId: routineId, routineName: title, isCustom: isCustom),
          ),
        ).then((_) => _fetchRoutines());
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        height: 130,
        decoration: BoxDecoration(
          color: const Color(0xFF111111), // Fondo oscuro intenso
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.12),
              blurRadius: 20,
              offset: const Offset(0, 8),
            )
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              // 1. Degradado de fondo vibrante
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        color.withOpacity(0.35),
                        const Color(0xFF111111),
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                  ),
                ),
              ),
              // 2. Icono gigante de fondo (estilo marca de agua/silueta)
              Positioned(
                left: -20,
                bottom: -30,
                top: 0,
                child: Center(
                  child: Icon(
                    icon,
                    size: 160,
                    color: Colors.white.withOpacity(0.04),
                  ),
                ),
              ),
              // 3. Resplandor / Borde Izquierdo iluminado
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: color,
                    boxShadow: [
                      BoxShadow(color: color, blurRadius: 12, spreadRadius: 1)
                    ],
                  ),
                ),
              ),
              // 4. Contenido Real de la Tarjeta
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
                  child: Row(
                    children: [
                      // Circulo con icono central
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.15),
                          shape: BoxShape.circle,
                          border: Border.all(color: color.withOpacity(0.4), width: 1.5),
                        ),
                        child: Icon(icon, color: color, size: 32),
                      ),
                      const SizedBox(width: 20),
                      // Textos principales
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.flash_on, color: color, size: 14),
                                const SizedBox(width: 4),
                                Text(
                                  '$focus • $days días/sem',
                                  style: TextStyle(
                                    color: Colors.grey[400],
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Flecha indicadora flotante
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 18),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
