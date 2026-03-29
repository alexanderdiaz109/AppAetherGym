import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class WorkoutSessionScreen extends StatefulWidget {
  final Map<String, dynamic> workoutData;
  final List<dynamic> exercises;

  const WorkoutSessionScreen({super.key, required this.workoutData, required this.exercises});

  @override
  State<WorkoutSessionScreen> createState() => _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends State<WorkoutSessionScreen> {
  int _currentExerciseIndex = 0;
  Timer? _timer;
  int _seconds = 0; // Tiempo total de la sesión
  
  Timer? _restTimer;
  int _restSecondsRemaining = 0; // Cronómetro de descanso (90s)

  bool _isSaving = false;
  late DateTime _startTime;

  // Estructura para guardar las series: { exercise_id: [ {weight: 50, reps: 10}, ... ] }
  final Map<String, List<Map<String, dynamic>>> _allSets = {};

  // Controladores para la serie actual
  final TextEditingController _weightCtrl = TextEditingController();
  final TextEditingController _repsCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _startTime = DateTime.now(); // Registrar el inicio exacto
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showWarmupDialog());
  }

  void _startTimer() => _timer = Timer.periodic(const Duration(seconds: 1), (t) => setState(() => _seconds++));

  // --- DIÁLOGO INICIAL ---
  void _showWarmupDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF111111),
        title: const Text('🛡️ ¿LISTO PARA INICIAR?', style: TextStyle(color: Color(0xFF00E5FF))),
        content: const Text('¿Ya calentaste tus articulaciones? Evita lesiones, forja hierro con inteligencia.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('¡VAMOS A ELLO!', style: TextStyle(color: Color(0xFF00E676), fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  // --- AÑADIR SERIE AL EJERCICIO ACTUAL ---
  void _addSet() {
    if (_weightCtrl.text.isEmpty || _repsCtrl.text.isEmpty) return;

    final exId = widget.exercises[_currentExerciseIndex]['exercise_id'] ?? widget.exercises[_currentExerciseIndex]['exercises']['name'];
    setState(() {
      _allSets.putIfAbsent(exId, () => []);
      _allSets[exId]!.add({
        'weight': double.tryParse(_weightCtrl.text) ?? 0,
        'reps': int.tryParse(_repsCtrl.text) ?? 0,
      });
      _weightCtrl.clear();
      _repsCtrl.clear();
      
      // Iniciar o reiniciar cronómetro de descanso (90 segundos)
      _startRestTimer();
    });
  }

  void _startRestTimer() {
    _restTimer?.cancel();
    setState(() => _restSecondsRemaining = 90);
    _restTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        if (_restSecondsRemaining > 0) {
          _restSecondsRemaining--;
        } else {
          _restTimer?.cancel();
        }
      });
    });
  }

  // --- NAVEGACIÓN ENTRE EJERCICIOS ---
  void _nextExercise() {
    if (_currentExerciseIndex < widget.exercises.length - 1) {
      setState(() => _currentExerciseIndex++);
    } else {
      _finishWorkout();
    }
  }

  Future<void> _finishWorkout() async {
    if (_allSets.isEmpty) {
      Navigator.pop(context);
      return;
    }

    setState(() => _isSaving = true);

    try {
      final supabase = Supabase.instance.client;
      final userId = supabase.auth.currentUser!.id;

      // 1. CREAR LA SESIÓN (CABECERA)
      // Guardamos que hoy entrenaste y cuánto tiempo tardaste
      final logResponse = await supabase.from('workout_logs').insert({
        'user_id': userId,
        'routine_day_id': widget.workoutData['day_id'],
        'start_time': _startTime.toIso8601String(),
        'end_time': DateTime.now().toIso8601String(),
      }).select().single();

      final String logId = logResponse['log_id'];

      // 2. PREPARAR TODAS LAS SERIES PARA GUARDADO MASIVO
      List<Map<String, dynamic>> setsToInsert = [];

      _allSets.forEach((exId, sets) {
        for (var set in sets) {
          setsToInsert.add({
            'workout_log_id': logId,
            'exercise_id': exId,
            'weight_kg': set['weight'],
            'reps': set['reps'],
            'is_completed': true,
          });
        }
      });

      // 3. GUARDAR TODO DE UN SOLO GOLPE
      await supabase.from('workout_sets').insert(setsToInsert);

      // 4. ACTUALIZAR LA RACHA (STREAK) EN EL PERFIL
      // Esto es lo que hará que el calendario se ponga verde después
      await supabase.rpc('increment_streak', params: {'user_id_param': userId});

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🔥 ¡ENTRENAMIENTO GUARDADO EN LA NUBE!', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            backgroundColor: Color(0xFF00E676),
          ),
        );
      }
    } catch (e) {
      debugPrint("Error guardando sesión: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error guardando sesión: $e', style: const TextStyle(color: Colors.white)),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.exercises.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFF090A0F),
        appBar: AppBar(title: const Text('SESIÓN'), backgroundColor: Colors.transparent),
        body: const Center(child: Text('No hay ejercicios programados', style: TextStyle(color: Colors.white))),
      );
    }
    
    final currentEx = widget.exercises[_currentExerciseIndex];
    final exerciseName = currentEx['exercises']['name'];
    final exId = currentEx['exercise_id'] ?? exerciseName;
    final progress = (_currentExerciseIndex + 1) / widget.exercises.length;

    return Scaffold(
      backgroundColor: const Color(0xFF090A0F),
      appBar: AppBar(
        title: const Text('S E S I Ó N', style: TextStyle(fontSize: 16, letterSpacing: 3, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF090A0F),
        elevation: 0,
        centerTitle: true,
        actions: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 15),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFF13151E), borderRadius: BorderRadius.circular(10)),
              child: Row(
                children: [
                   const Icon(Icons.timer_outlined, color: Color(0xFF00E5FF), size: 14),
                   const SizedBox(width: 6),
                   Text(_formatTime(_seconds), style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(value: progress, backgroundColor: const Color(0xFF13151E), color: const Color(0xFF00E676), minHeight: 4),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(25),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('EJERCICIO ${_currentExerciseIndex + 1} DE ${widget.exercises.length}', style: const TextStyle(color: Colors.grey, fontSize: 13, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text(exerciseName, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 30),

                  // WIDGET CRONÓMETRO DE DESCANSO (SI ESTÁ ACTIVO)
                  if (_restSecondsRemaining > 0)
                    Container(
                      margin: const EdgeInsets.only(bottom: 25),
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: const Color(0xFF13151E),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFFD600).withOpacity(0.5)),
                        boxShadow: [BoxShadow(color: const Color(0xFFFFD600).withOpacity(0.1), blurRadius: 20)],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.nightlight_round, color: Color(0xFFFFD600), size: 24),
                          const SizedBox(width: 15),
                          const Text('DESCANSO:', style: TextStyle(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 10),
                          Text(
                            _formatTime(_restSecondsRemaining),
                            style: const TextStyle(color: Color(0xFFFFD600), fontSize: 24, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ),

                  // INPUT DE SERIES
                  _buildSetInputCard(),

                  const SizedBox(height: 30),
                  const Text('SERIES COMPLETADAS', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white54, letterSpacing: 1.5)),
                  const SizedBox(height: 10),
                  
                  // LISTA DE SERIES HECHAS
                  ...(_allSets[exId] ?? []).asMap().entries.map((entry) => _buildSetRow(entry.key + 1, entry.value)).toList(),
                ],
              ),
            ),
          ),
          _buildNavigationFooter(),
        ],
      ),
    );
  }

  Widget _buildSetInputCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF13151E), 
        borderRadius: BorderRadius.circular(24), 
        border: Border.all(color: const Color(0xFF1E1E2C))
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildField(_weightCtrl, 'Peso (kg)'),
              Container(height: 40, width: 2, color: const Color(0xFF1E1E2C)),
              _buildField(_repsCtrl, 'Reps'),
            ],
          ),
          const SizedBox(height: 25),
          ElevatedButton(
            onPressed: _addSet,
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8A2BE2), foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 55), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            child: const Text('GUARDAR SERIE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          )
        ],
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label) {
    return Expanded(
      child: TextField(
        controller: ctrl,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
        decoration: InputDecoration(labelText: label, labelStyle: const TextStyle(color: Colors.grey, fontSize: 12), border: InputBorder.none),
      ),
    );
  }

  Widget _buildSetRow(int index, Map<String, dynamic> setData) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: const Color(0xFF13151E), borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: const Color(0xFF00E676).withOpacity(0.2), shape: BoxShape.circle),
            child: Text('$index', style: const TextStyle(fontSize: 12, color: Color(0xFF00E676), fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 15),
          Text('${setData['weight']} kg', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          const Text('  x  ', style: TextStyle(color: Colors.grey)),
          Text('${setData['reps']} reps', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          const Spacer(),
          const Icon(Icons.check_circle, color: Color(0xFF00E676), size: 20),
        ],
      ),
    );
  }

  Widget _buildNavigationFooter() {
    bool isLast = _currentExerciseIndex == widget.exercises.length - 1;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: ElevatedButton(
        onPressed: _isSaving ? null : _nextExercise,
        style: ElevatedButton.styleFrom(
          backgroundColor: isLast ? const Color(0xFF00E676) : const Color(0xFF1E1E2C),
          foregroundColor: isLast ? Colors.black : Colors.white,
          minimumSize: const Size(double.infinity, 60),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        child: _isSaving
            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : Text(isLast ? 'FINALIZAR RUTINA 🔥' : 'SIGUIENTE EJERCICIO →', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.2)),
      ),
    );
  }

  String _formatTime(int seconds) {
    int mins = seconds ~/ 60;
    int secs = seconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _restTimer?.cancel();
    _weightCtrl.dispose();
    _repsCtrl.dispose();
    super.dispose();
  }
}
