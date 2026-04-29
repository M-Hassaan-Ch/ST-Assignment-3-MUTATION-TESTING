// Diet Plan Models for Supabase integration

class MealModel {
  final String item;
  final int calories;
  final int protein;
  final int carbs;
  final int fat;
  final List<String> ingredients;

  const MealModel({
    required this.item,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.ingredients,
  });

  factory MealModel.fromJson(Map<String, dynamic> json) {
    return MealModel(
      item: json['item'] as String? ?? '',
      calories: json['calories'] as int? ?? 0,
      protein: json['protein'] as int? ?? 0,
      carbs: json['carbs'] as int? ?? 0,
      fat: json['fat'] as int? ?? 0,
      ingredients:
          (json['ingredients'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }
}

class DayScheduleModel {
  final MealModel breakfast;
  final MealModel lunch;
  final MealModel dinner;
  final List<MealModel> snacks;

  const DayScheduleModel({
    required this.breakfast,
    required this.lunch,
    required this.dinner,
    required this.snacks,
  });

  factory DayScheduleModel.fromJson(Map<String, dynamic> json) {
    return DayScheduleModel(
      breakfast: MealModel.fromJson(
        json['breakfast'] as Map<String, dynamic>? ?? {},
      ),
      lunch: MealModel.fromJson(json['lunch'] as Map<String, dynamic>? ?? {}),
      dinner: MealModel.fromJson(json['dinner'] as Map<String, dynamic>? ?? {}),
      snacks:
          (json['snacks'] as List<dynamic>?)
              ?.map((e) => MealModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  int get totalCalories =>
      breakfast.calories +
      lunch.calories +
      dinner.calories +
      snacks.fold<int>(0, (sum, s) => sum + s.calories);

  int get totalProtein =>
      breakfast.protein +
      lunch.protein +
      dinner.protein +
      snacks.fold<int>(0, (sum, s) => sum + s.protein);

  int get totalCarbs =>
      breakfast.carbs +
      lunch.carbs +
      dinner.carbs +
      snacks.fold<int>(0, (sum, s) => sum + s.carbs);

  int get totalFat =>
      breakfast.fat +
      lunch.fat +
      dinner.fat +
      snacks.fold<int>(0, (sum, s) => sum + s.fat);
}

class MacrosModel {
  final int protein;
  final int carbs;
  final int fat;

  const MacrosModel({
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  factory MacrosModel.fromJson(Map<String, dynamic> json) {
    return MacrosModel(
      protein: json['protein'] as int? ?? 0,
      carbs: json['carbs'] as int? ?? 0,
      fat: json['fat'] as int? ?? 0,
    );
  }
}

class DietPlanModel {
  final int id;
  final String title;
  final String description;
  final String dietId;
  final String dietName;
  final String dietDescription;
  final int baseCalories;
  final MacrosModel macrosPercentage;
  final Map<String, DayScheduleModel> schedule;
  final String? bmiRange;

  const DietPlanModel({
    required this.id,
    required this.title,
    required this.description,
    required this.dietId,
    required this.dietName,
    required this.dietDescription,
    required this.baseCalories,
    required this.macrosPercentage,
    required this.schedule,
    this.bmiRange,
  });

  factory DietPlanModel.fromJson(Map<String, dynamic> json) {
    final dietPlan = json['diet_plan'] as Map<String, dynamic>? ?? {};
    final scheduleJson = dietPlan['schedule'] as Map<String, dynamic>? ?? {};

    final Map<String, DayScheduleModel> schedule = {};
    scheduleJson.forEach((day, data) {
      schedule[day] = DayScheduleModel.fromJson(data as Map<String, dynamic>);
    });

    return DietPlanModel(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      dietId: dietPlan['diet_id'] as String? ?? '',
      dietName: dietPlan['diet_name'] as String? ?? '',
      dietDescription: dietPlan['description'] as String? ?? '',
      baseCalories: dietPlan['base_calories'] as int? ?? 2000,
      macrosPercentage: MacrosModel.fromJson(
        dietPlan['macros_percentage'] as Map<String, dynamic>? ?? {},
      ),
      schedule: schedule,
      bmiRange: dietPlan['bmi_range'] as String?,
    );
  }

  /// Check if this diet plan is recommended for the given BMI
  bool isRecommendedFor(double? userBmi) {
    if (userBmi == null || bmiRange == null || bmiRange!.isEmpty) return false;

    final range = bmiRange!.trim();

    // Handle "<X" format (e.g., "<18.5")
    if (range.startsWith('<')) {
      final threshold = double.tryParse(range.substring(1));
      if (threshold != null) {
        return userBmi < threshold;
      }
    }
    // Handle ">X" format (e.g., ">25")
    else if (range.startsWith('>')) {
      final threshold = double.tryParse(range.substring(1));
      if (threshold != null) {
        return userBmi > threshold;
      }
    }
    // Handle "X-Y" format (e.g., "18.5-25")
    else if (range.contains('-')) {
      final parts = range.split('-');
      if (parts.length == 2) {
        final min = double.tryParse(parts[0].trim());
        final max = double.tryParse(parts[1].trim());
        if (min != null && max != null) {
          return userBmi >= min && userBmi <= max;
        }
      }
    }

    return false;
  }

  // Days in proper order
  static const List<String> orderedDays = [
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
    'sunday',
  ];

  List<String> get availableDays {
    return orderedDays.where((day) => schedule.containsKey(day)).toList();
  }
}
