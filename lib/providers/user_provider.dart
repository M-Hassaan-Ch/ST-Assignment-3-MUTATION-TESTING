import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// 1. User Profile Model
class UserProfile {
  final String id;
  final String? userName;
  final String? userEmail;
  final String? gender;
  final String? area;
  final int? age;
  final double? height;
  final double? weight;
  final double? chest;
  final double? waist;
  final double? hips;
  final double? shoulders;
  final String? avatarUrl;
  final double? bmi;
  final String? modelUrl;
  final String? clothingSize;
  final Map<String, dynamic>? equippedItems;

  UserProfile({
    required this.id,
    this.userName,
    this.userEmail,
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
    this.bmi,
    this.modelUrl,
    this.clothingSize,
    this.equippedItems,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'],
      userName: json['name'],
      gender: json['gender'],
      area: json['area'],
      age: json['age'],
      height: (json['height'] as num?)?.toDouble(),
      weight: (json['weight'] as num?)?.toDouble(),
      chest: (json['chest'] as num?)?.toDouble(),
      waist: (json['waist'] as num?)?.toDouble(),
      hips: (json['hips'] as num?)?.toDouble(),
      shoulders: (json['shoulders'] as num?)?.toDouble(),
      avatarUrl: json['avatar_url'],
      bmi: (json['bmi'] as num?)?.toDouble(),
      modelUrl: json['model_url'],
      clothingSize: json['clothing_size'],
      equippedItems: json['equipped_items'] is Map
          ? Map<String, dynamic>.from(json['equipped_items'])
          : null,
    );
  }

  /// Returns true if the user has completed onboarding (has a name set).
  bool get hasCompletedOnboarding =>
      userName != null && userName!.trim().isNotEmpty;
}

// 2. Auth state stream provider
final authStateProvider = StreamProvider<AuthState>((ref) {
  return Supabase.instance.client.auth.onAuthStateChange;
});

// 3. Derived provider for the current user ID (null if not logged in)
final currentUserIdProvider = Provider<String?>((ref) {
  final authStateAsync = ref.watch(authStateProvider);

  return authStateAsync.when(
    data: (authState) => authState.session?.user.id,
    loading: () => null,
    error: (_, __) => null,
  );
});

// 4. User profile provider — fetches and caches the full profile
final userProfileProvider =
    AsyncNotifierProvider<UserProfileNotifier, UserProfile?>(() {
      return UserProfileNotifier();
    });

class UserProfileNotifier extends AsyncNotifier<UserProfile?> {
  Future<UserProfile?> _fetchUserDetails(String userId) async {
    final response = await Supabase.instance.client
        .from('Profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (response == null) return null;
    return UserProfile.fromJson(response);
  }

  /// Update a single field in the profile
  Future<void> updateField(String field, dynamic value) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;

    try {
      await Supabase.instance.client
          .from('Profiles')
          .update({field: value})
          .eq('id', userId);

      // Refresh the profile data
      ref.invalidateSelf();
    } catch (e) {
      rethrow;
    }
  }

  /// Sign out — just clears the Supabase session.
  /// The reactive auth stream in main.dart will automatically
  /// route back to the AuthScreen. No Navigator calls needed.
  Future<void> signOut() async {
    await Supabase.instance.client.auth.signOut();
  }

  @override
  Future<UserProfile?> build() async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) {
      return null;
    }
    return _fetchUserDetails(userId);
  }
}

// 5. Derived provider: has the current user completed onboarding?
//    Returns null while loading, true/false once resolved.
final onboardingCompleteProvider = Provider<AsyncValue<bool>>((ref) {
  final profileAsync = ref.watch(userProfileProvider);

  return profileAsync.when(
    data: (profile) {
      if (profile == null) return const AsyncValue.data(false);
      return AsyncValue.data(profile.hasCompletedOnboarding);
    },
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
  );
});
