class ExerciseModel {
  const ExerciseModel({
    required this.name,
    required this.description,
    required this.sets,
    required this.reps,
    required this.restSeconds,
    required this.type,
  });

  final String name;
  final String description;
  final int sets;
  final String reps;
  final int restSeconds;
  final String type;

  factory ExerciseModel.fromJson(Map<String, dynamic> json) {
    return ExerciseModel(
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      sets: json['sets'] as int? ?? 0,
      reps: json['reps'] as String? ?? '',
      restSeconds: json['rest_seconds'] as int? ?? 0,
      type: json['type'] as String? ?? '',
    );
  }
}

class DailyWorkoutModel {
  const DailyWorkoutModel({
    required this.day,
    required this.title,
    required this.focus,
    required this.workouts,
  });

  final int day;
  final String title;
  final String focus;
  final List<ExerciseModel> workouts;

  factory DailyWorkoutModel.fromJson(Map<String, dynamic> json) {
    // Safely cast the 'workouts' list and map each item to an ExerciseModel
    //final List<dynamic> workoutsJson = json['workouts'] as List<dynamic>;
    final List<dynamic> workoutsJson =
        (json['workouts'] as List<dynamic>?) ?? [];
    final List<ExerciseModel> exercises = workoutsJson
        .map((e) => ExerciseModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return DailyWorkoutModel(
      day: json['day'] as int? ?? 0, // Use ?? 0 for int
      title: json['title'] as String? ?? 'No Title',
      focus: json['focus'] as String? ?? 'General',
      workouts: exercises,
    );
  }
}

class WorkoutPlansModel {
  const WorkoutPlansModel({
    required this.id,
    required this.title,
    required this.description,
    required this.durationDays,
    required this.dailyWorkouts,
  });

  final int id;
  final String title;
  final String description;
  final int durationDays;
  final List<DailyWorkoutModel> dailyWorkouts;

  factory WorkoutPlansModel.fromJson(Map<String, dynamic> json) {
    //final List<dynamic> dailyWorkoutsJson = json['list'] as List<dynamic>;
    final List<dynamic> dailyWorkoutsJson =
        (json['list'] as List<dynamic>?) ?? [];
    final List<DailyWorkoutModel> workouts = dailyWorkoutsJson
        .map((e) => DailyWorkoutModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return WorkoutPlansModel(
      id: json['id'] as int? ?? 0, // Use ?? 0 for int
      title: json['title'] as String? ?? 'Untitled Plan',
      description:
          json['description'] as String? ?? 'No description available.',
      durationDays: json['durationDays'] as int? ?? 0, // Use ?? 0 for int
      dailyWorkouts: workouts,
    );
  }
}
