import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';


class RoutineDetailScreen extends StatefulWidget {
  final String routineId;
  final String routineName;
  final bool isCustom;

  const RoutineDetailScreen({super.key, required this.routineId, required this.routineName, this.isCustom = false});

  @override
  State<RoutineDetailScreen> createState() => _RoutineDetailScreenState();
}

class _RoutineDetailScreenState extends State<RoutineDetailScreen> {
  bool _isLoading = true;
  List<dynamic> _days = [];

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    final data = await Supabase.instance.client
        .from('routine_days')
        .select('''
          day_id,
          day_name,
          routine_exercises_mapping(
            target_sets,
            target_reps_min,
            exercises(name, muscle_group)
          )
        ''')
        .eq('routine_id', widget.routineId);

    setState(() {
      _days = data;
      _isLoading = false;
    });
  }

  // --- FUNCIÓN PARA ACTIVAR RUTINA (Y MOSTRAR EN INICIO) ---
  Future<void> _activateRoutine() async {
    final userId = Supabase.instance.client.auth.currentUser!.id;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF))),
    );

    try {
      // 1. Desactivar todas las rutinas propias
      await Supabase.instance.client.from('routines').update({'is_active': false}).eq('creator_id', userId);

      // 2. Verificar si la rutina es mía o del catálogo
      final routine = await Supabase.instance.client.from('routines').select().eq('id', widget.routineId).single();

      if (routine['creator_id'] != userId) {
        // Es del catálogo: clonarla a mi perfil y activarla
        final newRoutineResponse = await Supabase.instance.client.from('routines').insert({
          'creator_id': userId,
          'name': routine['name'],
          'days_per_week': routine['days_per_week'],
          'description': routine['description'],
          'difficulty': routine['difficulty'],
          'is_official': false,
          'is_active': true,
        }).select().single();
        final newRoutineId = newRoutineResponse['id'];

        final daysResponse = await Supabase.instance.client.from('routine_days').select().eq('routine_id', widget.routineId);
        for (var day in daysResponse) {
          final newDayResponse = await Supabase.instance.client.from('routine_days').insert({
            'routine_id': newRoutineId,
            'day_order': day['day_order'],
            'day_name': day['day_name'],
          }).select().single();

          final exercisesResponse = await Supabase.instance.client.from('routine_exercises_mapping').select().eq('day_id', day['day_id']);
          if (exercisesResponse.isNotEmpty) {
            final newExercises = exercisesResponse.map((ex) => {
              'day_id': newDayResponse['day_id'],
              'exercise_id': ex['exercise_id'],
              'target_sets': ex['target_sets'],
              'target_reps_min': ex['target_reps_min'],
              'target_reps_max': ex['target_reps_max'],
            }).toList();
            await Supabase.instance.client.from('routine_exercises_mapping').insert(newExercises);
          }
        }
      } else {
        // Es mía: simplemente activarla
        await Supabase.instance.client.from('routines').update({'is_active': true}).eq('id', widget.routineId);
      }

      // 3. Éxito: cerrar y regresar al inicio
      if (mounted) {
        Navigator.pop(context); // Cerrar dialog de carga
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('¡RUTINA ASIGNADA! Ve al Inicio para entrenar.', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          backgroundColor: Color(0xFF00E5FF),
        ));
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Cerrar dialog de carga
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error al asignar rutina: $e', style: const TextStyle(color: Colors.white)),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  // --- LÓGICA: ELIMINAR RUTINA ---
  void _confirmDeleteRoutine() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF13151E),
        title: const Text('⚠️ DESTRUIR RUTINA', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, letterSpacing: 1)),
        content: const Text('¿Estás seguro de que deseas eliminar esta rutina de tu biblioteca? Esta acción no se puede deshacer.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR', style: TextStyle(color: Colors.white))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(context);
              _deleteRoutineNow();
            }, 
            child: const Text('ELIMINAR', style: TextStyle(fontWeight: FontWeight.bold))
          ),
        ],
      )
    );
  }

  Future<void> _deleteRoutineNow() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: Colors.redAccent)),
    );

    try {
      // Utilizamos .select() para que Supabase nos devuelva las filas borradas.
      // Si RLS bloquea el borrado, .select() regresará una lista vacía de forma silenciosa.
      final response = await Supabase.instance.client
          .from('routines')
          .delete()
          .eq('id', widget.routineId)
          .select();

      if (mounted) Navigator.pop(context); // Cerrar loader
      
      if (response.isEmpty) {
        throw 'Falta la Política "DELETE" en la tabla routines de Supabase. El sistema la protegió.';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rutina destruida con éxito.'), backgroundColor: Colors.redAccent));
        Navigator.pop(context, true); // Regresar indicando recarga
      }
    } catch (e) {
      if (mounted) {
        // En caso de que el Pop no se haya ejecutado
        if (Navigator.canPop(context)) Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error borrando rutina: $e', style: const TextStyle(color: Colors.white)), backgroundColor: Colors.red, duration: const Duration(seconds: 5)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.routineName), 
        backgroundColor: const Color(0xFF050505),
        actions: widget.isCustom ? [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: _confirmDeleteRoutine,
            tooltip: 'Destruir Rutina',
          )
        ] : null,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF))) 
        : ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: _days.length,
            itemBuilder: (context, index) {
              final day = _days[index];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(day['day_name'].toString().toUpperCase(), 
                    style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 2)),
                  const SizedBox(height: 15),
                  ... (day['routine_exercises_mapping'] as List).map((ex) {
                    final exData = ex['exercises'] ?? {};
                    final name = exData['name'] ?? 'Ejercicio';
                    final muscleGroup = exData['muscle_group'] ?? 'General';
                    final sets = ex['target_sets'];
                    final reps = ex['target_reps_min'];

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(muscleGroup.toString().toUpperCase(), style: const TextStyle(color: Colors.white54, fontSize: 12, letterSpacing: 1)),
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00E5FF).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.3)),
                          ),
                          child: Text("$sets x $reps", 
                            style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold, fontSize: 14)),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 20),
                ],
              );
            },
          ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(20.0),
        child: ElevatedButton(
          onPressed: _activateRoutine,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00E5FF), 
            foregroundColor: Colors.black,
            minimumSize: const Size(double.infinity, 60),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            elevation: 10,
            shadowColor: const Color(0xFF00E5FF).withOpacity(0.5),
          ),
          child: const Text('COMENZAR ESTA RUTINA', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1)),
        ),
      ),
    );
  }
}
