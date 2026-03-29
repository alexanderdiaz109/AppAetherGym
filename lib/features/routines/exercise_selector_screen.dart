import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aether_gym/models/exercise_model.dart';

export 'package:aether_gym/models/exercise_model.dart' show Exercise;

class ExerciseSelectorScreen extends StatefulWidget {
  const ExerciseSelectorScreen({super.key});

  @override
  State<ExerciseSelectorScreen> createState() => _ExerciseSelectorScreenState();
}

class _ExerciseSelectorScreenState extends State<ExerciseSelectorScreen> {
  List<Exercise> _allExercises = [];
  List<Exercise> _filteredExercises = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchExercises();
  }

  Future<void> _fetchExercises() async {
    try {
      final data = await Supabase.instance.client
          .from('exercises')
          .select('id, name, muscle_group')
          .order('muscle_group', ascending: true);

      final exercises = (data as List).map((e) => Exercise.fromMap(e)).toList();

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
      _filteredExercises = query.isEmpty
          ? _allExercises
          : _allExercises.where((ex) {
              return ex.name.toLowerCase().contains(query.toLowerCase()) ||
                  ex.muscleGroup.toLowerCase().contains(query.toLowerCase());
            }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(
        title: const Text('Catálogo Aether'),
        backgroundColor: const Color(0xFF1E1E1E),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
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
                        onPressed: () => _filterSearch(''),
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFF111111),
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF00E5FF)),
                ),
              ),
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF)))
          : _filteredExercises.isEmpty
              ? Center(
                  child: Text(
                    'Sin resultados para "$_searchQuery"',
                    style: const TextStyle(color: Colors.white54),
                  ),
                )
              : ListView.builder(
                  itemCount: _filteredExercises.length,
                  itemBuilder: (context, index) {
                    final ex = _filteredExercises[index];
                    return ListTile(
                      leading: const Icon(Icons.bolt, color: Color(0xFF00E5FF)),
                      title: Text(ex.name,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      subtitle: Text(ex.muscleGroup,
                          style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      trailing: const Icon(Icons.add_circle_outline,
                          color: Color(0xFF00E5FF), size: 20),
                      onTap: () => Navigator.pop(context, ex),
                    );
                  },
                ),
    );
  }
}
