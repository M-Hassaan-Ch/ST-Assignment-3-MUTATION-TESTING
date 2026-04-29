import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:groomu/providers/user_provider.dart';
import 'onboarding_data.dart';
import 'stages/personal_info_stage.dart';
import 'stages/age_stage.dart';
import 'stages/measurements_stage.dart';
import 'stages/avatar_stage.dart';
import 'stages/face_capture_stage.dart';
import 'stages/profile_creation_stage.dart';

class OnBoardingScreen extends ConsumerStatefulWidget {
  final String userId;

  const OnBoardingScreen({super.key, required this.userId});

  @override
  ConsumerState<OnBoardingScreen> createState() => _OnBoardingScreenState();
}

class _OnBoardingScreenState extends ConsumerState<OnBoardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final int _totalPages = 6;

  // Onboarding data
  final OnboardingData _data = OnboardingData();

  // Animation controller for progress bar
  late AnimationController _progressAnimationController;
  Animation<double> _progressAnimation = const AlwaysStoppedAnimation(0.0);

  @override
  void initState() {
    super.initState();
    _progressAnimationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _progressAnimation = Tween<double>(begin: 0.0, end: 1 / _totalPages)
        .animate(
          CurvedAnimation(
            parent: _progressAnimationController,
            curve: Curves.easeInOut,
          ),
        );
    _progressAnimationController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _progressAnimationController.dispose();
    super.dispose();
  }

  void _updateProgressAnimation() {
    final targetProgress = (_currentPage + 1) / _totalPages;
    _progressAnimation =
        Tween<double>(
          begin: _progressAnimation.value,
          end: targetProgress,
        ).animate(
          CurvedAnimation(
            parent: _progressAnimationController,
            curve: Curves.easeInOut,
          ),
        );
    _progressAnimationController.forward(from: 0);
  }

  bool get _canProceed {
    switch (_currentPage) {
      case 0:
        return _data.isStage1Complete;
      case 1:
        return _data.isStage2Complete;
      case 2:
        return _data.isStage3Complete;
      case 3:
        return _data.avatarUrl != null;
      case 4:
        return _data.faceImagePath != null;
      default:
        return true;
    }
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1 && _canProceed) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousPage() {
    if (_currentPage > 0 && _currentPage < _totalPages - 1) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
    _updateProgressAnimation();
  }

  void _onComplete() {
    // Invalidate the profile provider so the reactive guard re-evaluates.
    // ProfileCheckGuard will automatically switch to ScreenController.
    ref.invalidate(userProfileProvider);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            // App Bar with Progress
            _buildAppBar(theme),

            // Page View
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: _onPageChanged,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  // Stage 1: Personal Info
                  PersonalInfoStage(
                    initialName: _data.name,
                    initialGender: _data.gender,
                    initialArea: _data.area,
                    onDataChanged: (name, gender, area) {
                      setState(() {
                        _data.name = name;
                        _data.gender = gender;
                        _data.area = area;
                      });
                    },
                  ),

                  // Stage 2: Age
                  AgeStage(
                    initialAge: _data.age,
                    onDataChanged: (age) {
                      setState(() {
                        _data.age = age;
                      });
                    },
                  ),

                  // Stage 3: Measurements
                  MeasurementsStage(
                    gender: _data.gender ?? 'other',
                    initialHeight: _data.height,
                    initialWeight: _data.weight,
                    initialChest: _data.chest,
                    initialWaist: _data.waist,
                    initialHips: _data.hips,
                    initialShoulders: _data.shoulders,
                    onDataChanged:
                        ({
                          required double height,
                          required double weight,
                          required double chest,
                          required double waist,
                          double? hips,
                          double? shoulders,
                        }) {
                          setState(() {
                            _data.height = height;
                            _data.weight = weight;
                            _data.chest = chest;
                            _data.waist = waist;
                            _data.hips = hips;
                            _data.shoulders = shoulders;
                          });
                        },
                  ),

                  // Stage 4: Avatar
                  AvatarStage(
                    initialAvatarUrl: _data.avatarUrl,
                    gender: _data.gender ?? 'other',
                    onDataChanged: (avatarUrl) {
                      setState(() {
                        _data.avatarUrl = avatarUrl;
                      });
                    },
                  ),

                  // Stage 5: Face Capture (Single Photo)
                  FaceCaptureStage(
                    initialImage: _data.faceImagePath,
                    onDataChanged: (imagePath) {
                      setState(() {
                        _data.faceImagePath = imagePath;
                      });
                    },
                  ),

                  // Stage 6: Profile Creation
                  ProfileCreationStage(
                    userId: widget.userId,
                    data: _data,
                    onComplete: _onComplete,
                  ),
                ],
              ),
            ),

            // Bottom Navigation (hide on last page)
            if (_currentPage < _totalPages - 1) _buildBottomNavigation(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Back button (show on pages 1-3)
              if (_currentPage > 0 && _currentPage < _totalPages - 1)
                IconButton(
                  onPressed: _previousPage,
                  icon: Icon(
                    Icons.arrow_back_ios,
                    color: theme.colorScheme.onSurface,
                  ),
                )
              else
                const SizedBox(width: 48),

              // Step indicator
              Text(
                _currentPage < _totalPages - 1
                    ? 'Step ${_currentPage + 1} of ${_totalPages - 1}'
                    : 'Finishing up',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),

              // Skip button removed - users must complete each step
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 12),

          // Progress Bar
          AnimatedBuilder(
            animation: _progressAnimationController,
            builder: (context, child) {
              return Container(
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: theme.colorScheme.surfaceContainerHighest,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width:
                          MediaQuery.of(context).size.width *
                          _progressAnimation.value *
                          0.9,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        gradient: LinearGradient(
                          colors: [
                            theme.colorScheme.primary,
                            theme.colorScheme.secondary,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          // Step dots
          Expanded(
            child: Row(
              children: List.generate(
                _totalPages - 1, // Exclude final creation page from dots
                (index) => Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: index <= _currentPage
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outline.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
          ),

          // Continue Button
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            child: ElevatedButton(
              onPressed: _canProceed ? _nextPage : null,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                disabledBackgroundColor: theme.colorScheme.outline.withValues(
                  alpha: 0.3,
                ),
                disabledForegroundColor: theme.colorScheme.onSurface.withValues(
                  alpha: 0.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: _canProceed ? 4 : 0,
                shadowColor: theme.colorScheme.primary.withValues(alpha: 0.4),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _currentPage == _totalPages - 2 ? 'Finish' : 'Continue',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _currentPage == _totalPages - 2
                        ? Icons.check
                        : Icons.arrow_forward,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
