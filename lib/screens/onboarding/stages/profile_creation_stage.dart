import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:groomu/services/avatar_service.dart';
import '../onboarding_data.dart';

class ProfileCreationStage extends StatefulWidget {
  final String userId;
  final OnboardingData data;
  final VoidCallback onComplete;

  const ProfileCreationStage({
    super.key,
    required this.userId,
    required this.data,
    required this.onComplete,
  });

  @override
  State<ProfileCreationStage> createState() => _ProfileCreationStageState();
}

class _ProfileCreationStageState extends State<ProfileCreationStage>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _rotationController;

  String _statusMessage = 'Initializing...';
  bool _isComplete = false;
  bool _hasError = false;
  String? _errorMessage;
  int _currentStep = 0;
  int _elapsedSeconds = 0;
  Timer? _elapsedTimer;

  final List<_ProcessingStep> _steps = [
    _ProcessingStep(
      message: 'Preparing your profile...',
      icon: Icons.person_outline_rounded,
      duration: 3,
    ),
    _ProcessingStep(
      message: 'Uploading your photo...',
      icon: Icons.cloud_upload_rounded,
      duration: 5,
    ),
    _ProcessingStep(
      message: 'Analyzing facial features...',
      icon: Icons.face_retouching_natural_rounded,
      duration: 15,
    ),
    _ProcessingStep(
      message: 'Building your 3D body model...',
      icon: Icons.view_in_ar_rounded,
      duration: 40,
    ),
    _ProcessingStep(
      message: 'Applying textures & materials...',
      icon: Icons.texture_rounded,
      duration: 30,
    ),
    _ProcessingStep(
      message: 'Finalizing your avatar...',
      icon: Icons.auto_awesome_rounded,
      duration: 20,
    ),
  ];

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _rotationController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();

    // Start the profile creation process
    _createProfile();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotationController.dispose();
    _elapsedTimer?.cancel();
    super.dispose();
  }

  void _startElapsedTimer() {
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _elapsedSeconds++);
      }
    });
  }

  void _advanceStep(int step) {
    if (mounted && step < _steps.length) {
      setState(() {
        _currentStep = step;
        _statusMessage = _steps[step].message;
      });
    }
  }

  Future<void> _createProfile() async {
    _startElapsedTimer();

    try {
      // Step 0: Preparing
      _advanceStep(0);
      await Future.delayed(const Duration(seconds: 1));

      // Step 1: Uploading photo step (Image is sent directly to FastAPI in Step 2)
      _advanceStep(1);
      await Future.delayed(const Duration(milliseconds: 800));

      // Step 2: Call avatar generation API
      _advanceStep(2);

      String? modelUrl;
      debugPrint('[ProfileCreation] faceImagePath: ${widget.data.faceImagePath}');
      debugPrint('[ProfileCreation] bmi: ${widget.data.bmi}, height: ${widget.data.height}, weight: ${widget.data.weight}');
      debugPrint('[ProfileCreation] gender: ${widget.data.gender}, chest: ${widget.data.chest}, waist: ${widget.data.waist}');
      debugPrint('[ProfileCreation] userId: ${widget.userId}');

      if (widget.data.faceImagePath != null &&
          widget.data.bmi != null &&
          widget.data.height != null &&
          widget.data.weight != null) {
        debugPrint('[ProfileCreation] All data present — calling AvatarService...');
        // Start a background timer to cycle through visual steps while waiting
        _startStepCycleTimer();

        // 1. Predict the relative path the server will upload the model to
        final expectedModelPath = '${widget.userId}/avatar.glb';

        // 2. Fire the server request WITHOUT waiting for it. 
        bool gotSuccessResponse = false;
        
        AvatarService.generateAvatar(
          image: File(widget.data.faceImagePath!),
          userId: widget.userId,
          gender: widget.data.gender ?? 'male',
          bmi: widget.data.bmi!,
          height: widget.data.height!,
          weight: widget.data.weight!,
          chest: widget.data.chest,
          waist: widget.data.waist,
        ).then((url) {
          debugPrint('[ProfileCreation] AvatarService.then triggered with url: $url');
          if (url != null) {
            gotSuccessResponse = true;
            debugPrint('[ProfileCreation] gotSuccessResponse set to TRUE!');
          }
        }).catchError((e) {
          debugPrint('[ProfileCreation] AvatarService future caught error: $e');
        });

        // 3. Poll Supabase Storage securely using the SDK
        bool isModelReady = false;
        int attempts = 0;
        const maxAttempts = 80;

        while (!gotSuccessResponse && !isModelReady && attempts < maxAttempts) {
          await Future.delayed(const Duration(seconds: 15));
          
          if (gotSuccessResponse) break;

          try {
            // Because the Models bucket is private, we must use the SDK to check existence
            final files = await Supabase.instance.client.storage
                .from('Models')
                .list(path: widget.userId);
            
            isModelReady = files.any((file) => file.name == 'avatar.glb');
          } catch (e) {
            debugPrint('[ProfileCreation] Polling SDK error: $e');
          }

          attempts++;
          debugPrint(
              '[ProfileCreation] Polling (attempt $attempts/$maxAttempts): isReady=$isModelReady, serverResponded=$gotSuccessResponse');
        }

        _stepCycleTimer?.cancel();
        
        if (gotSuccessResponse || isModelReady) {
          // IMPORTANT: Save ONLY the relative path so WardrobeService can generate signed URLs later
          modelUrl = expectedModelPath;
          debugPrint('[ProfileCreation] ✅ Model is ready. Path saved: $modelUrl');
        } else {
          debugPrint('[ProfileCreation] ❌ Timed out waiting for model.');
        }

      } else {
        debugPrint('[ProfileCreation] ⚠️ Skipping avatar generation — missing required data');
      }

      // Save the model URL
      if (modelUrl != null) {
        widget.data.modelUrl = modelUrl;
        debugPrint('[ProfileCreation] ✅ model_url set on data: $modelUrl');
      } else {
        debugPrint('[ProfileCreation] ⚠️ modelUrl is null — no model will be saved');
      }

      // Step 5: Finalize — upsert profile to Supabase
      _advanceStep(5);

      await Supabase.instance.client
          .from('Profiles')
          .upsert(widget.data.toJson(widget.userId));

      _elapsedTimer?.cancel();

      if (mounted) {
        setState(() {
          _isComplete = true;
          _statusMessage = modelUrl != null
              ? 'Your avatar is ready! 🎉'
              : 'Profile created successfully!';
        });

        // Short delay before navigating
        await Future.delayed(const Duration(milliseconds: 1200));

        widget.onComplete();
      }
    } catch (e) {
      _elapsedTimer?.cancel();
      _stepCycleTimer?.cancel();
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = e.toString();
          _statusMessage = 'Something went wrong';
        });
      }
    }
  }

  Timer? _stepCycleTimer;

  /// Cycles through steps 2-4 while waiting for the server response
  void _startStepCycleTimer() {
    int localStep = 2;
    _stepCycleTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (localStep < 5) {
        localStep++;
        _advanceStep(localStep.clamp(0, _steps.length - 1));
      }
    });
  }

  Future<void> _retry() async {
    setState(() {
      _hasError = false;
      _errorMessage = null;
      _statusMessage = 'Retrying...';
      _currentStep = 0;
      _elapsedSeconds = 0;
    });
    await _createProfile();
  }

  String get _elapsedTimeString {
    final m = _elapsedSeconds ~/ 60;
    final s = _elapsedSeconds % 60;
    if (m > 0) {
      return '${m}m ${s}s';
    }
    return '${s}s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Center(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 40),

              // Animated icon
              ScaleTransition(
                scale: _pulseAnimation,
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: _hasError
                          ? [
                              theme.colorScheme.errorContainer,
                              theme.colorScheme.errorContainer
                                  .withValues(alpha: 0.5),
                            ]
                          : _isComplete
                              ? [
                                  theme.colorScheme.primaryContainer,
                                  theme.colorScheme.secondaryContainer,
                                ]
                              : [
                                  theme.colorScheme.primaryContainer,
                                  theme.colorScheme.primaryContainer
                                      .withValues(alpha: 0.5),
                                ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (_hasError
                                ? theme.colorScheme.error
                                : theme.colorScheme.primary)
                            .withValues(alpha: 0.3),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: _isComplete
                      ? Icon(
                          Icons.check_circle_outline,
                          size: 56,
                          color: theme.colorScheme.primary,
                        )
                      : _hasError
                          ? Icon(
                              Icons.error_outline,
                              size: 56,
                              color: theme.colorScheme.error,
                            )
                          : RotationTransition(
                              turns: _rotationController,
                              child: Icon(
                                _steps[_currentStep].icon,
                                size: 56,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                ),
              ),
              const SizedBox(height: 32),

              // Status message
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: Text(
                  _statusMessage,
                  key: ValueKey(_statusMessage),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: _hasError
                        ? theme.colorScheme.error
                        : theme.colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Subtitle
              if (!_hasError && !_isComplete)
                Text(
                  'Creating your personalized 3D avatar',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),

              if (_hasError && _errorMessage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: theme.colorScheme.error.withValues(alpha: 0.8),
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

              const SizedBox(height: 28),

              // Processing steps visual
              if (!_hasError && !_isComplete) _buildStepIndicators(theme),

              // Elapsed time
              if (!_hasError && !_isComplete)
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              theme.colorScheme.primary.withValues(alpha: 0.6),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Elapsed: $_elapsedTimeString',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Retry button
              if (_hasError)
                ElevatedButton.icon(
                  onPressed: _retry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

              // Bottom hint
              if (!_hasError && !_isComplete)
                Padding(
                  padding: const EdgeInsets.only(top: 24, bottom: 40),
                  child: Text(
                    'This may take several minutes. Please don\'t close the app.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.45),
                    ),
                  ),
                ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepIndicators(ThemeData theme) {
    return Column(
      children: List.generate(_steps.length, (index) {
        final isActive = index == _currentStep;
        final isDone = index < _currentStep;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isActive
                ? theme.colorScheme.primaryContainer.withValues(alpha: 0.5)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              // Step indicator dot
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDone
                      ? theme.colorScheme.primary
                      : isActive
                          ? theme.colorScheme.primary.withValues(alpha: 0.2)
                          : theme.colorScheme.outline.withValues(alpha: 0.15),
                  border: isActive
                      ? Border.all(
                          color: theme.colorScheme.primary,
                          width: 2,
                        )
                      : null,
                ),
                child: isDone
                    ? Icon(
                        Icons.check,
                        size: 14,
                        color: theme.colorScheme.onPrimary,
                      )
                    : isActive
                        ? Center(
                            child: SizedBox(
                              width: 10,
                              height: 10,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  theme.colorScheme.primary,
                                ),
                              ),
                            ),
                          )
                        : null,
              ),
              const SizedBox(width: 12),
              // Step text
              Expanded(
                child: Text(
                  _steps[index].message,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                    color: isDone || isActive
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurface, //.withValues(alpha: 0.4),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _ProcessingStep {
  final String message;
  final IconData icon;
  final int duration; // approximate seconds

  const _ProcessingStep({
    required this.message,
    required this.icon,
    required this.duration,
  });
}
