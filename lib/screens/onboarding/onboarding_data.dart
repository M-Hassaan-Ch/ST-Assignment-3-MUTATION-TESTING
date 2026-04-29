/// Data class to hold all onboarding information across stages
class OnboardingData {
  String? name;
  String? gender;
  String? area;
  int? age;
  double? height;
  double? weight;
  double? chest;
  double? waist;
  double? hips;
  double? shoulders;
  String? avatarUrl;

  /// Local file path to the user's single front-facing photo
  String? faceImagePath;

  /// Public URL of the generated 3D model (set after server response)
  String? modelUrl;

  OnboardingData({
    this.name,
    this.gender,
    this.area,
    this.age,
    this.height,
    this.weight,
    this.chest,
    this.waist,
    this.hips,
    this.shoulders,
    this.avatarUrl,
    this.faceImagePath,
    this.modelUrl,
  });

  /// Calculate BMI from height (cm) and weight (kg)
  /// Formula: BMI = weight (kg) / (height (m))^2
  double? get bmi {
    if (height == null || weight == null || height! <= 0) return null;
    final heightInMeters = height! / 100; // Convert cm to meters
    return weight! / (heightInMeters * heightInMeters);
  }

  /// Convert to JSON for Supabase upsert
  Map<String, dynamic> toJson(String userId) {
    return {
      'id': userId,
      'name': name,
      'gender': gender,
      'area': area,
      'age': age,
      'height': height,
      'weight': weight,
      'chest': chest,
      'waist': waist,
      'hips': hips,
      'shoulders': shoulders,
      'avatar_url': avatarUrl,
      'bmi': bmi != null ? double.parse(bmi!.toStringAsFixed(1)) : null,
      'model_url': modelUrl,
    };
  }

  /// Check if Stage 1 (Personal Info) is complete
  bool get isStage1Complete =>
      name != null && name!.trim().isNotEmpty && gender != null && area != null;

  /// Check if Stage 2 (Age) is complete
  bool get isStage2Complete => age != null && age! >= 13;

  /// Check if Stage 3 (Measurements) is complete
  bool get isStage3Complete =>
      height != null && weight != null && chest != null && waist != null;
}
