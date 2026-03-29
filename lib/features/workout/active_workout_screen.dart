import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ActiveWorkoutScreen extends StatefulWidget {
  final String workoutId;
  final String routineName;

  const ActiveWorkoutScreen({super.key, required this.workoutId, required this.routineName});

  @override
  State<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends State<ActiveWorkoutScreen> {
  Timer? _timer;
  int _seconds = 0;
  List<dynamic> _exercises = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _startTimer();
    _fetchSessionExercises();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() => _seconds++);
      }
    });
  }

  Future<void> _fetchSessionExercises() async {
    try {
      final data = await Supabase.instance.client
          .from('exercise_logs')
          .select()
          .eq('workout_log_id', widget.workoutId);
      if (mounted) {
        setState(() {
          _exercises = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching exercise_logs: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatTime(int sec) {
    final mins = (sec ~/ 60).toString().padLeft(2, '0');
    final secs = (sec % 60).toString().padLeft(2, '0');
    return "$mins:$secs";
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(widget.routineName.toUpperCase(), style: const TextStyle(letterSpacing: 2)),
        centerTitle: true,
        actions: [
          Center(child: Text(_formatTime(_seconds), style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold, fontSize: 18))),
          const SizedBox(width: 20),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF)))
        : Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(15),
                  itemCount: _exercises.length,
                  itemBuilder: (context, index) => _buildExerciseCard(_exercises[index]),
                ),
              ),
              _buildFinishButton(),
            ],
          ),
    );
  }

  Widget _buildExerciseCard(dynamic ex) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(ex['exercise_name'] ?? 'Ejercicio', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("${ex['sets']} Series x ${ex['reps']} Reps", style: const TextStyle(color: Colors.white54)),
              Text("${ex['weight_kg']} KG", style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold)),
              const Icon(Icons.check_circle_outline, color: Colors.greenAccent),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFinishButton() {
    return Padding(
      padding: const EdgeInsets.all(25),
      child: ElevatedButton(
        onPressed: () async {
          try {
            await Supabase.instance.client.rpc('finish_workout', params: {'workout_id': widget.workoutId});
          } catch (e) {
            debugPrint("Error finalizando workout: $e");
          }
          _timer?.cancel();
          if (mounted) {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('🔥 Entrenamiento finalizado con éxito', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)), backgroundColor: Color(0xFF00E676))
            );
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.redAccent,
          minimumSize: const Size(double.infinity, 60),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        child: const Text("TERMINAR ENTRENAMIENTO", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
