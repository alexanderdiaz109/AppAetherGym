import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aether_gym/models/exercise_model.dart';

class ExerciseBrowserScreen extends StatefulWidget {
  // Si se pasa [onSelect], la pantalla actúa como selector (devuelve el ejercicio).
  // Si es null, actúa como biblioteca de solo lectura.
  final void Function(Exercise)? onSelect;

  const ExerciseBrowserScreen({super.key, this.onSelect});

  @override
  State<ExerciseBrowserScreen> createState() => _ExerciseBrowserScreenState();
}

class _ExerciseBrowserScreenState extends State<ExerciseBrowserScreen> {
  List<Exercise> _allExercises = [];
  List<Exercise> _filteredExercises = [];
  bool _isLoading = true;
  String _searchQuery = '';

  // Mapa de icono por grupo muscular
  static const Map<String, String> _muscleIcons = {
    'pecho': '🫀',
    'chest': '🫀',
    'espalda': '🔙',
    'back': '🔙',
    'hombros': '🤷',
    'shoulders': '🤷',
    'bíceps': '💪',
    'biceps': '💪',
    'tríceps': '💪',
    'triceps': '💪',
    'piernas': '🦵',
    'legs': '🦵',
    'glúteos': '🍑',
    'glutes': '🍑',
    'abdomen': '⚡',
    'core': '⚡',
    'abs': '⚡',
    'cardio': '❤️',
  };

  @override
  void initState() {
    super.initState();
    _fetchExercises();
  }

  Future<void> _fetchExercises() async {
    try {
      final data = await Supabase.instance.client
          .from('exercises')
          .select()
          .order('muscle_group', ascending: true);

      final List<Exercise> exercises =
          (data as List).map((e) => Exercise.fromMap(e)).toList();

      if (mounted) {
        setState(() {
          _allExercises = exercises;
          _filteredExercises = exercises;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error cargando ejercicios: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _filterSearch(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredExercises = _allExercises;
      } else {
        _filteredExercises = _allExercises.where((ex) {
          return ex.name.toLowerCase().contains(query.toLowerCase()) ||
              ex.muscleGroup.toLowerCase().contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  String _getMuscleIcon(String muscle) {
    final key = muscle.toLowerCase();
    for (final entry in _muscleIcons.entries) {
      if (key.contains(entry.key)) return entry.value;
    }
    return '🏋️';
  }

  /// Agrupa los ejercicios filtrados por grupo muscular
  Map<String, List<Exercise>> _groupByMuscle(List<Exercise> exercises) {
    final Map<String, List<Exercise>> grouped = {};
    for (final ex in exercises) {
      grouped.putIfAbsent(ex.muscleGroup, () => []).add(ex);
    }
    return grouped;
  }

  /// Bottom Sheet con campos de texto para Peso y Reps
  void _showAddExerciseSheet(Exercise ex) {
    final weightCtrl = TextEditingController(text: '0');
    final setsCtrl   = TextEditingController(text: '4');
    final repsCtrl   = TextEditingController(text: '12');

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF121212),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 22, right: 22, top: 20,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40, height: 4,
              margin: const EdgeInsets.only(bottom: 18),
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Músculo + nombre
            Text(
              ex.muscleGroup.toUpperCase(),
              style: const TextStyle(color: Colors.white38, fontSize: 11, letterSpacing: 2),
            ),
            const SizedBox(height: 4),
            Text(
              ex.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF00E5FF),
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 22),

            // Campos: Series | Peso | Reps
            Row(
              children: [
                Expanded(child: _inputField('SERIES', setsCtrl, Icons.layers_outlined)),
                const SizedBox(width: 12),
                Expanded(child: _inputField('PESO (KG)', weightCtrl, Icons.fitness_center)),
                const SizedBox(width: 12),
                Expanded(child: _inputField('REPS', repsCtrl, Icons.repeat)),
              ],
            ),
            const SizedBox(height: 24),

            // Botón principal
            ElevatedButton(
              onPressed: () {
                final sets   = int.tryParse(setsCtrl.text) ?? 4;
                final peso   = double.tryParse(weightCtrl.text) ?? 0;
                final reps   = int.tryParse(repsCtrl.text) ?? 12;
                Navigator.pop(sheetContext);
                if (widget.onSelect != null) {
                  widget.onSelect!(ex);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '${ex.name}  •  ${sets}x${reps}  @  ${peso}kg',
                        style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                      ),
                      backgroundColor: const Color(0xFF00E5FF),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E5FF),
                foregroundColor: Colors.black,
                minimumSize: const Size(double.infinity, 54),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text(
                'USAR EN RUTINA ⚔️',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: 1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Campo de texto neón reutilizable
  Widget _inputField(String label, TextEditingController ctrl, IconData icon) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.center,
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white38, fontSize: 11, letterSpacing: 1),
        prefixIcon: Icon(icon, color: const Color(0xFF00E5FF), size: 18),
        filled: true,
        fillColor: const Color(0xFF1A1A1A),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.white12),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFF00E5FF), width: 1.5),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSelector = widget.onSelect != null;
    final grouped = _groupByMuscle(_filteredExercises);
    final muscles = grouped.keys.toList();

    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(
        backgroundColor: const Color(0xFF050505),
        elevation: 0,
        title: const Text(
          'BIBLIOTECA AETHER',
          style: TextStyle(
            color: Color(0xFF00E5FF),
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
            fontSize: 16,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(68),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              onChanged: _filterSearch,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Buscar ejercicio o músculo...',
                hintStyle: const TextStyle(color: Colors.white38),
                prefixIcon: const Icon(Icons.search, color: Color(0xFF00E5FF)),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.white38),
                        onPressed: () {
                          _filterSearch('');
                          FocusScope.of(context).unfocus();
                        },
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFF111111),
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF222222)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF222222)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF00E5FF), width: 1.5),
                ),
              ),
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF)))
          : _filteredExercises.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 20),
                  itemCount: muscles.length,
                  itemBuilder: (context, index) {
                    final muscle = muscles[index];
                    final exercises = grouped[muscle]!;
                    return _buildMuscleGroup(muscle, exercises, isSelector);
                  },
                ),
    );
  }

  Widget _buildMuscleGroup(String muscle, List<Exercise> exercises, bool isSelector) {
    final icon = _getMuscleIcon(muscle);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header del grupo muscular
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Text(
                muscle.toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF00E5FF),
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${exercises.length}',
                style: const TextStyle(color: Colors.white24, fontSize: 11),
              ),
            ],
          ),
        ),
        // Lista de ejercicios del grupo
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF0A0A0A),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF1A1A1A)),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: exercises.length,
            separatorBuilder: (_, __) => const Divider(color: Color(0xFF111111), height: 1, indent: 16),
            itemBuilder: (context, i) {
              final ex = exercises[i];
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                title: Text(
                  ex.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                subtitle: ex.equipment != null && ex.equipment!.isNotEmpty
                    ? Text(
                        ex.equipment!,
                        style: const TextStyle(color: Colors.white38, fontSize: 12),
                      )
                    : null,
                trailing: const Icon(Icons.add_circle_outline, color: Color(0xFF00E5FF), size: 20),
                onTap: () => _showAddExerciseSheet(ex),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🔍', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          Text(
            'Sin resultados para "$_searchQuery"',
            style: const TextStyle(color: Colors.white54, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
