import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AgeStage extends StatefulWidget {
  final int? initialAge;
  final Function(int age) onDataChanged;

  const AgeStage({super.key, this.initialAge, required this.onDataChanged});

  @override
  State<AgeStage> createState() => _AgeStageState();
}

class _AgeStageState extends State<AgeStage>
    with SingleTickerProviderStateMixin {
  late int _currentAge;
  late TextEditingController _ageController;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _currentAge = widget.initialAge ?? 25;
    _ageController = TextEditingController(text: _currentAge.toString());

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _scaleAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    );
    _animationController.forward();

    // Notify initial value
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onDataChanged(_currentAge);
    });
  }

  @override
  void dispose() {
    _ageController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  // String _getAgeEmoji(int age) {
  //   if (age < 18) return '👦';
  //   if (age < 30) return '🧑';
  //   if (age < 50) return '👨';
  //   if (age < 70) return '👴';
  //   return '🧓';
  // }

  String _getAgeCategory(int age) {
    if (age < 18) return 'Teen';
    if (age < 30) return 'Young Adult';
    if (age < 50) return 'Adult';
    if (age < 70) return 'Middle Age';
    return 'Senior';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final age = _currentAge;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 10),
          // Header
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "How old are you?",
              style: GoogleFonts.poppins(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "This helps personalize your experience",
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Input Field
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: TextField(
              controller: _ageController,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
              onChanged: (value) {
                final parsedAge = int.tryParse(value);
                if (parsedAge != null) {
                  setState(() {
                    _currentAge = parsedAge;
                  });
                  widget.onDataChanged(parsedAge);
                }
              },
              decoration: InputDecoration(
                hintText: "Enter your age",
                hintStyle: GoogleFonts.poppins(
                  fontSize: 16,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                ),
                filled: true,
                fillColor: theme.colorScheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: theme.colorScheme.outline.withValues(alpha: 0.2),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: theme.colorScheme.primary,
                    width: 2,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Age Category
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Container(
              key: ValueKey(_getAgeCategory(age)),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _getAgeCategory(age),
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}
