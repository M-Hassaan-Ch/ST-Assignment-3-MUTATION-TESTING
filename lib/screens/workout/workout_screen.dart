import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:groomu/models/workout_plans_model.dart';
import 'package:groomu/screens/workout/per_day_workout_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  final supabase = Supabase.instance.client;
  WorkoutPlansModel? _workoutPlan;
  bool _isLoading = true;
  int _workoutProgress = 0; // Number of completed days from Supabase

  // Track completed exercises for each day (day index -> Set of exercise names)
  final Map<int, Set<String>> _completedExercisesByDay = {};

  Future<void> _fetchWorkoutData() async {
    try {
      // Fetch workout plan
      final row = await supabase
          .from('Workout Plans')
          .select()
          .eq('id', 1)
          .single();

      final workoutPlan = WorkoutPlansModel.fromJson({
        'id': row['id'],
        'title': row['title'],
        'description': row['description'],
        'durationDays': row['duration_days'],
        'list': row['workout_plan'],
      });

      // Fetch user's workout progress
      final userId = supabase.auth.currentUser?.id;
      if (userId != null) {
        final profileRow = await supabase
            .from('Profiles')
            .select('workout_progress')
            .eq('id', userId)
            .single();

        final progress = profileRow['workout_progress'] as int? ?? 0;

        // Mark days as completed based on saved progress
        for (
          int i = 0;
          i < progress && i < workoutPlan.dailyWorkouts.length;
          i++
        ) {
          // Mark all exercises in completed days
          final dailyWorkout = workoutPlan.dailyWorkouts[i];
          _completedExercisesByDay[i] = dailyWorkout.workouts
              .map((e) => e.name)
              .toSet();
        }

        setState(() {
          _workoutProgress = progress;
        });
      }

      setState(() {
        _workoutPlan = workoutPlan;
        _isLoading = false;
      });
    } on PostgrestException catch (e) {
      debugPrint('Supabase Error: ${e.message}');
      setState(() => _isLoading = false);
    } catch (e) {
      debugPrint('An unexpected error occurred: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateWorkoutProgress(int completedDays) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId != null) {
        await supabase
            .from('Profiles')
            .update({'workout_progress': completedDays})
            .eq('id', userId);

        setState(() {
          _workoutProgress = completedDays;
        });
      }
    } catch (e) {
      debugPrint('Failed to update workout progress: $e');
    }
  }

  int _calculateCompletedDays() {
    if (_workoutPlan == null) return 0;
    int completedDays = 0;
    for (int i = 0; i < _workoutPlan!.dailyWorkouts.length; i++) {
      if (_isDayCompleted(i)) {
        completedDays++;
      } else {
        break; // Stop counting at first incomplete day
      }
    }
    return completedDays;
  }

  @override
  void initState() {
    super.initState();
    _fetchWorkoutData();
  }

  bool _isDayCompleted(int dayIndex) {
    if (_workoutPlan == null) return false;
    final dailyWorkout = _workoutPlan!.dailyWorkouts[dayIndex];
    final completedForDay = _completedExercisesByDay[dayIndex] ?? {};
    return completedForDay.length == dailyWorkout.workouts.length &&
        dailyWorkout.workouts.isNotEmpty;
  }

  int _getCompletedCount(int dayIndex) {
    return _completedExercisesByDay[dayIndex]?.length ?? 0;
  }

  int _getTotalExercises(int dayIndex) {
    if (_workoutPlan == null) return 0;
    return _workoutPlan!.dailyWorkouts[dayIndex].workouts.length;
  }

  Future<void> _navigateToDay(int index) async {
    final dailyWorkout = _workoutPlan!.dailyWorkouts[index];
    final initialCompleted = _completedExercisesByDay[index] ?? {};

    final result = await Navigator.push<Set<String>>(
      context,
      MaterialPageRoute(
        builder: (context) => PerDayWorkoutScreen(
          dailyWorkout: dailyWorkout,
          initialCompletedExercises: initialCompleted,
        ),
      ),
    );

    if (result != null) {
      setState(() {
        _completedExercisesByDay[index] = result;
      });

      // Update Supabase with new progress
      final newCompletedDays = _calculateCompletedDays();
      if (newCompletedDays != _workoutProgress) {
        await _updateWorkoutProgress(newCompletedDays);
      }
    }
  }

  void _showResetDialog(BuildContext context) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Reset Progress?',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'This will clear all your workout progress. Are you sure?',
          style: GoogleFonts.poppins(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(color: theme.colorScheme.onSurface),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              setState(() {
                _completedExercisesByDay.clear();
              });
              Navigator.pop(context);

              // Reset progress in Supabase
              await _updateWorkoutProgress(0);

              if (mounted) {
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Progress reset successfully',
                      style: GoogleFonts.poppins(),
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Reset',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Workout Plan',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
        actions: [
          if (_completedExercisesByDay.isNotEmpty)
            IconButton(
              icon: Icon(Icons.restart_alt, color: theme.colorScheme.error),
              tooltip: 'Reset Progress',
              onPressed: () => _showResetDialog(context),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _workoutPlan == null
          ? Center(
              child: Text(
                'No workout plan found',
                style: GoogleFonts.poppins(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            )
          : Column(
              children: [
                // Progress indicator
                if (_workoutProgress > 0 || _completedExercisesByDay.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.emoji_events,
                          color: theme.colorScheme.primary,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Your Progress',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                              Text(
                                '${_calculateCompletedDays()} of ${_workoutPlan!.durationDays} days completed',
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: theme.colorScheme.onPrimaryContainer
                                      .withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                // Days list
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _workoutPlan!.durationDays,
                    itemBuilder: (context, index) {
                      final dailyWorkout = _workoutPlan!.dailyWorkouts[index];
                      final isCompleted = _isDayCompleted(index);
                      final completedCount = _getCompletedCount(index);
                      final totalExercises = _getTotalExercises(index);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isCompleted
                                ? [Colors.green.shade600, Colors.green.shade500]
                                : [
                                    theme.colorScheme.primary,
                                    theme.colorScheme.primary.withValues(
                                      alpha: 0.8,
                                    ),
                                  ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  (isCompleted
                                          ? Colors.green
                                          : theme.colorScheme.primary)
                                      .withValues(alpha: 0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _navigateToDay(index),
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Row(
                                children: [
                                  // Left side - Day info
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'DAY ${index + 1}',
                                          style: GoogleFonts.poppins(
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          dailyWorkout.title,
                                          style: GoogleFonts.poppins(
                                            fontSize: 14,
                                            color: Colors.white.withValues(
                                              alpha: 0.9,
                                            ),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (completedCount > 0) ...[
                                          const SizedBox(height: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(
                                                alpha: 0.2,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              '$completedCount/$totalExercises completed',
                                              style: GoogleFonts.poppins(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),

                                  // Right side - Check icon
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: isCompleted
                                          ? Colors.white
                                          : Colors.white.withValues(alpha: 0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.check,
                                      color: isCompleted
                                          ? Colors.green.shade600
                                          : Colors.white.withValues(alpha: 0.6),
                                      size: 24,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
