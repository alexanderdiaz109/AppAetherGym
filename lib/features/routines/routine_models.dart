import 'package:flutter/material.dart';

class TempExercise {
  final String exerciseId; // El UUID de la tabla 'exercises'
  final String name;
  int get sets => int.tryParse(setsController.text) ?? 3;
  int get reps => int.tryParse(repsController.text) ?? 10;
  TextEditingController setsController;
  TextEditingController repsController;

  TempExercise({
    required this.exerciseId, 
    required this.name, 
    int defaultSets = 3, 
    int defaultReps = 10
  }) : setsController = TextEditingController(text: defaultSets.toString()),
       repsController = TextEditingController(text: defaultReps.toString());

  void dispose() {
    setsController.dispose();
    repsController.dispose();
  }
}

class TempDay {
  TextEditingController nameController;
  List<TempExercise> exercises;

  TempDay({required String dayName, required this.exercises})
    : nameController = TextEditingController(text: dayName);

  String get dayName => nameController.text;

  void dispose() {
    nameController.dispose();
    for (var ex in exercises) {
      ex.dispose();
    }
  }
}

class RoutineTemplate {
  final String id;
  final String name;
  final String description;
  final String difficulty;

  RoutineTemplate({
    required this.id, 
    required this.name, 
    required this.description, 
    required this.difficulty
  });

  factory RoutineTemplate.fromMap(Map<String, dynamic> map) {
    return RoutineTemplate(
      id: map['id'] ?? '',
      name: map['name'] ?? 'Rutina sin nombre',
      description: map['description'] ?? 'Forja tu camino...',
      difficulty: map['difficulty'] ?? 'Intermedio',
    );
  }
}
