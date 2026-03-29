import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aether_gym/features/routines/exercise_selector_screen.dart';
import 'routine_models.dart';

class CreateRoutineScreen extends StatefulWidget {
  const CreateRoutineScreen({super.key});

  @override
  State<CreateRoutineScreen> createState() => _CreateRoutineScreenState();
}

class _CreateRoutineScreenState extends State<CreateRoutineScreen> {
  final _nameController = TextEditingController();
  final List<TempDay> _days = []; // Aquí guardamos los días que el usuario va creando
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    for (var day in _days) {
      day.dispose();
    }
    super.dispose();
  }

  // Función para añadir un nuevo bloque de día
  void _addDay() {
    setState(() {
      _days.add(TempDay(dayName: 'Día ${_days.length + 1}', exercises: []));
    });
  }

  // LÓGICA DE GUARDADO EN SUPABASE
  Future<void> _saveRoutine() async {
    if (_nameController.text.isEmpty || _days.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Datos incompletos')));
      return;
    }

    setState(() => _isSaving = true);

    try {
      final userId = Supabase.instance.client.auth.currentUser!.id;

      // --- PASO 1: GUARDAR LA RUTINA PADRE ---
      final routineResponse = await Supabase.instance.client.from('routines').insert({
        'creator_id': userId,
        'name': _nameController.text.trim(),
        'days_per_week': _days.length,
      }).select().single();

      final routineId = routineResponse['id'];

      // --- PASO 2: GUARDAR LOS DÍAS Y EJERCICIOS ---
      for (int i = 0; i < _days.length; i++) {
        final day = _days[i];

        // Insertamos el día y obtenemos su ID
        final dayResponse = await Supabase.instance.client.from('routine_days').insert({
          'routine_id': routineId,
          'day_order': i + 1,
          'day_name': day.dayName,
        }).select().single();

        final dayId = dayResponse['day_id'];

        // Insertamos todos los ejercicios de ese día en bloque (Batch)
        if (day.exercises.isNotEmpty) {
          final exerciseMappings = day.exercises.map((ex) => {
            'day_id': dayId,
            'exercise_id': ex.exerciseId,
            'target_sets': ex.sets,
            'target_reps_min': ex.reps, // Aquí podrías diferenciar min/max después
            'target_reps_max': ex.reps,
          }).toList();

          await Supabase.instance.client.from('routine_exercises_mapping').insert(exerciseMappings);
        }
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Rutina forjada y sincronizada'), backgroundColor: Color(0xFF00E676)),
        );
      }
    } catch (e) {
      debugPrint('Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nueva Rutina'),
        backgroundColor: const Color(0xFF050505),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveRoutine,
            child: Text('GUARDAR', style: TextStyle(color: _isSaving ? Colors.grey : const Color(0xFF00E5FF), fontWeight: FontWeight.bold)),
          )
        ],
      ),
      body: Column(
        children: [
          // Input del nombre de la rutina
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: TextField(
              controller: _nameController,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              decoration: const InputDecoration(
                hintText: 'Nombre de la Rutina...',
                hintStyle: TextStyle(color: Colors.white24),
                border: InputBorder.none,
              ),
            ),
          ),
          
          Expanded(
            child: ListView.builder(
              itemCount: _days.length,
              itemBuilder: (context, dIndex) {
                return _buildDayCard(dIndex);
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addDay,
        backgroundColor: const Color(0xFF1E1E1E),
        icon: const Icon(Icons.calendar_today, color: Color(0xFF00E5FF)),
        label: const Text('Añadir Día', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  // Widget que dibuja cada "Caja" de día
  Widget _buildDayCard(int dIndex) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('DÍA ${dIndex + 1}', style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold)),
              IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20), onPressed: () => setState(() => _days.removeAt(dIndex))),
            ],
          ),
          TextField(
            controller: _days[dIndex].nameController,
            decoration: const InputDecoration(hintText: 'Ej: Empuje / Pecho y Tríceps', hintStyle: TextStyle(color: Colors.white24, fontSize: 14)),
          ),
          const SizedBox(height: 10),
          
          // Lista de ejercicios dentro del día
          ..._days[dIndex].exercises.asMap().entries.map((entry) {
            int eIndex = entry.key;
            var ex = _days[dIndex].exercises[eIndex];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(flex: 3, child: Text(ex.name, style: const TextStyle(fontSize: 14))),
                  const SizedBox(width: 10),
                  // Campo Series
                  Expanded(
                    flex: 1,
                    child: TextField(
                      controller: ex.setsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(hintText: 'S', isDense: true),
                    ),
                  ),
                  const Text(' x '),
                  // Campo Reps
                  Expanded(
                    flex: 1,
                    child: TextField(
                      controller: ex.repsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(hintText: 'R', isDense: true),
                    ),
                  ),
                ],
              ),
            );
          }),

          TextButton.icon(
            onPressed: () async {
              // 1. Abrimos el selector y esperamos el resultado
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ExerciseSelectorScreen()),
              );

              // 2. Si seleccionó un ejercicio, lo añadimos al día
              if (result != null && result is Exercise) {
                setState(() {
                  _days[dIndex].exercises.add(
                    TempExercise(exerciseId: result.id, name: result.name),
                  );
                });
              }
            },
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Añadir Ejercicio'),
          )
        ],
      ),
    );
  }
}
