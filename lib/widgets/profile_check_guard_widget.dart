import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groomu/providers/user_provider.dart';
import 'package:groomu/screen_controller.dart';
import 'package:groomu/screens/onboarding/onboarding_screen.dart';

/// A reactive guard that decides what to show based on onboarding status.
///
/// - If the profile is loading → show a loading spinner
/// - If the user has NOT completed onboarding → show OnBoardingScreen
/// - If the user HAS completed onboarding → show ScreenController (home)
class ProfileCheckGuard extends ConsumerWidget {
  final String userId;
  const ProfileCheckGuard({super.key, required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboardingStatus = ref.watch(onboardingCompleteProvider);

    return onboardingStatus.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, stack) => Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Something went wrong:\n$err',
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(userProfileProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (isComplete) {
        if (isComplete) {
          return const ScreenController();
        }
        // Not onboarded yet — show onboarding inline (not pushed as route)
        return OnBoardingScreen(userId: userId);
      },
    );
  }
}
