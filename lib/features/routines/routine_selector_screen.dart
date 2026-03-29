import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aether_gym/features/routines/routine_models.dart';
import 'package:aether_gym/features/routines/routine_detail_screen.dart';

class RoutineSelectorScreen extends StatefulWidget {
  const RoutineSelectorScreen({super.key});

  @override
  State<RoutineSelectorScreen> createState() => _RoutineSelectorScreenState();
}

class _RoutineSelectorScreenState extends State<RoutineSelectorScreen> {
  bool _isLoading = true;
  List<RoutineTemplate> _routines = [];

  @override
  void initState() {
    super.initState();
    _loadRoutines();
  }

  Future<void> _loadRoutines() async {
    // Consultamos las rutinas (puedes filtrar por is_official = true si deseas solo las maestras)
    try {
      final data = await Supabase.instance.client
          .from('routines')
          .select()
          .eq('is_official', true);
          
      if (mounted) {
        setState(() {
          _routines = (data as List).map((e) => RoutineTemplate.fromMap(e)).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error loading routines: $e");
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("CATÁLOGO DE RUTINAS", style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.black,
        elevation: 0,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF)))
        : ListView.builder(
            padding: const EdgeInsets.all(15),
            itemCount: _routines.length,
            itemBuilder: (context, index) {
              final routine = _routines[index];
              return _buildRoutineCard(routine);
            },
          ),
    );
  }

  Widget _buildRoutineCard(RoutineTemplate routine) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.3)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(20),
        title: Text(routine.name.toUpperCase(), 
          style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold, fontSize: 18)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            Text(routine.description, style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 15),
            _buildDifficultyBadge(routine.difficulty),
          ],
        ),
        onTap: () {
          // Navegar a los detalles de la rutina seleccionada
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => RoutineDetailScreen(
                routineId: routine.id,
                routineName: routine.name,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDifficultyBadge(String level) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(level, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
    );
  }
}
