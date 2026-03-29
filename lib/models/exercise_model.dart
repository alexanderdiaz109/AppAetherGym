class Exercise {
  final String id;
  final String name;
  final String muscleGroup;
  final String? equipment;

  Exercise({
    required this.id,
    required this.name,
    required this.muscleGroup,
    this.equipment,
  });

  factory Exercise.fromMap(Map<String, dynamic> map) {
    return Exercise(
      id: map['exercise_id'] ?? map['id'] ?? '',
      name: map['exercise_name'] ?? map['name'] ?? '',
      muscleGroup: map['primary_muscle'] ?? map['muscle_group'] ?? '',
      equipment: map['equipment'],
    );
  }
}
