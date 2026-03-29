import 'package:supabase_flutter/supabase_flutter.dart';

class WorkoutService {
  final supabase = Supabase.instance.client;

  Future<String> startRoutineDay(String routineName, String dayId, List<dynamic> exercisesMapping) async {
    final String userId = supabase.auth.currentUser!.id;

    // 1. CREAR EL LOG DE ENTRENAMIENTO (La cabecera)
    final workoutLog = await supabase.from('workout_logs').insert({
      'user_id': userId,
      'routine_day_id': dayId,
      'start_time': DateTime.now().toIso8601String(),
    }).select().single();

    final String workoutId = workoutLog['log_id']; // En la base actual el ID es log_id

    // 2. CLONAR LOS EJERCICIOS A TU SESIÓN REAL
    if (exercisesMapping.isNotEmpty) {
      List<Map<String, dynamic>> exercisesToInsert = exercisesMapping.map((ex) {
        final exerciseData = ex['exercises'] ?? {};
        return {
          'workout_log_id': workoutId,
          'exercise_name': exerciseData['name'] ?? 'Ejercicio',
          'sets': ex['target_sets'] ?? 0,
          'reps': ex['target_reps_min'] ?? 0,
          'weight_kg': 0.0, // Peso base
        };
      }).toList();

      await supabase.from('exercise_logs').insert(exercisesToInsert);
    }

    return workoutId;
  }
}
