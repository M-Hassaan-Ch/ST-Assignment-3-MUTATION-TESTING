import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class MeasurementsStage extends StatefulWidget {
  final String gender;
  final double? initialHeight;
  final double? initialWeight;
  final double? initialChest;
  final double? initialWaist;
  final double? initialHips;
  final double? initialShoulders;
  final Function({
    required double height,
    required double weight,
    required double chest,
    required double waist,
    double? hips,
    double? shoulders,
  })
  onDataChanged;

  const MeasurementsStage({
    super.key,
    required this.gender,
    this.initialHeight,
    this.initialWeight,
    this.initialChest,
    this.initialWaist,
    this.initialHips,
    this.initialShoulders,
    required this.onDataChanged,
  });

  @override
  State<MeasurementsStage> createState() => _MeasurementsStageState();
}

class _MeasurementsStageState extends State<MeasurementsStage>
    with SingleTickerProviderStateMixin {
  late TextEditingController _heightController;
  late TextEditingController _weightController;
  late TextEditingController _chestController;
  late TextEditingController _waistController;
  late TextEditingController _hipsController;
  late TextEditingController _shouldersController;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  bool get isMale => widget.gender == 'male';
  bool get isFemale => widget.gender == 'female';

  @override
  void initState() {
    super.initState();
    _heightController = TextEditingController(
      text: widget.initialHeight?.toString() ?? '',
    );
    _weightController = TextEditingController(
      text: widget.initialWeight?.toString() ?? '',
    );
    _chestController = TextEditingController(
      text: widget.initialChest?.toString() ?? '',
    );
    _waistController = TextEditingController(
      text: widget.initialWaist?.toString() ?? '',
    );
    _hipsController = TextEditingController(
      text: widget.initialHips?.toString() ?? '',
    );
    _shouldersController = TextEditingController(
      text: widget.initialShoulders?.toString() ?? '',
    );

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    _chestController.dispose();
    _waistController.dispose();
    _hipsController.dispose();
    _shouldersController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _notifyDataChanged() {
    final height = double.tryParse(_heightController.text);
    final weight = double.tryParse(_weightController.text);
    final chest = double.tryParse(_chestController.text);
    final waist = double.tryParse(_waistController.text);
    final hips = double.tryParse(_hipsController.text);
    final shoulders = double.tryParse(_shouldersController.text);

    if (height != null && weight != null && chest != null && waist != null) {
      widget.onDataChanged(
        height: height,
        weight: weight,
        chest: chest,
        waist: waist,
        hips: isFemale ? hips : null,
        shoulders: isMale ? shoulders : null,
      );
    }
  }

  Widget _buildMeasurementField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required String unit,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                // Only allow digits and one decimal point
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                // Custom formatter to prevent leading zeros and invalid decimals
                TextInputFormatter.withFunction((oldValue, newValue) {
                  // Allow empty input
                  if (newValue.text.isEmpty) return newValue;

                  // Prevent multiple decimal points
                  if (newValue.text.split('.').length > 2) return oldValue;

                  // Validate it's a valid positive number
                  final value = double.tryParse(newValue.text);
                  if (newValue.text != '.' &&
                      newValue.text.isNotEmpty &&
                      !newValue.text.endsWith('.')) {
                    if (value == null || value < 0) return oldValue;
                  }

                  return newValue;
                }),
              ],
              onChanged: (_) => _notifyDataChanged(),
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hint,
                hintStyle: GoogleFonts.poppins(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                  fontWeight: FontWeight.normal,
                ),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ),
          Text(
            unit,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenSize = MediaQuery.of(context).size;
    final silhouetteHeight = screenSize.height * 0.55;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            // Header
            Text(
              "Your measurements",
              style: GoogleFonts.poppins(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Tap on each field to enter your measurements",
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              height: silhouetteHeight,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Connection lines (BEHIND inputs)
                  CustomPaint(
                    size: Size(screenSize.width - 48, silhouetteHeight),
                    painter: _ConnectionLinesPainter(
                      theme: theme,
                      isMale: isMale,
                      isFemale: isFemale,
                      silhouetteHeight: silhouetteHeight,
                    ),
                  ),

                  // Body Silhouette
                  Center(
                    child: CustomPaint(
                      size: Size(200, silhouetteHeight - 40),
                      painter: _BodySilhouettePainter(
                        isMale: isMale,
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.15,
                        ),
                        strokeColor: theme.colorScheme.primary.withValues(
                          alpha: 0.4,
                        ),
                      ),
                    ),
                  ),

                  // Shoulders (Male only) - Top position
                  if (isMale)
                    Positioned(
                      top: silhouetteHeight * 0.12,
                      right: 10,
                      width: 100,
                      child: _buildMeasurementField(
                        label: 'Shoulders',
                        hint: 'Shoulders',
                        controller: _shouldersController,
                        unit: 'cm',
                      ),
                    ),

                  // Chest - Below shoulders
                  Positioned(
                    top: silhouetteHeight * 0.22,
                    left: 10,
                    width: 100,
                    child: _buildMeasurementField(
                      label: 'Chest',
                      hint: 'Chest',
                      controller: _chestController,
                      unit: 'cm',
                    ),
                  ),

                  // Waist - Middle
                  Positioned(
                    top: silhouetteHeight * 0.38,
                    right: 10,
                    width: 100,
                    child: _buildMeasurementField(
                      label: 'Waist',
                      hint: 'Waist',
                      controller: _waistController,
                      unit: 'cm',
                    ),
                  ),

                  // Hips (Female only) - Below waist
                  if (isFemale)
                    Positioned(
                      top: silhouetteHeight * 0.48,
                      left: 10,
                      width: 100,
                      child: _buildMeasurementField(
                        label: 'Hips',
                        hint: 'Hips',
                        controller: _hipsController,
                        unit: 'cm',
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Height and Weight in a row at bottom
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Height',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildMeasurementField(
                        label: 'Height',
                        hint: '170',
                        controller: _heightController,
                        unit: 'cm',
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Weight',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildMeasurementField(
                        label: 'Weight',
                        hint: '70',
                        controller: _weightController,
                        unit: 'kg',
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

/// Custom painter for the body silhouette
class _BodySilhouettePainter extends CustomPainter {
  final bool isMale;
  final Color color;
  final Color strokeColor;

  _BodySilhouettePainter({
    required this.isMale,
    required this.color,
    required this.strokeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final path = Path();
    final centerX = size.width / 2;

    if (isMale) {
      // Male silhouette - broader shoulders, narrower hips
      // Head
      canvas.drawCircle(
        Offset(centerX, size.height * 0.06),
        size.width * 0.12,
        paint,
      );
      canvas.drawCircle(
        Offset(centerX, size.height * 0.06),
        size.width * 0.12,
        strokePaint,
      );

      // Body
      path.moveTo(centerX - size.width * 0.08, size.height * 0.12); // Neck left
      path.lineTo(
        centerX - size.width * 0.42,
        size.height * 0.18,
      ); // Left shoulder
      path.lineTo(centerX - size.width * 0.35, size.height * 0.35); // Left arm
      path.lineTo(centerX - size.width * 0.28, size.height * 0.35);
      path.lineTo(centerX - size.width * 0.25, size.height * 0.45); // Waist
      path.lineTo(centerX - size.width * 0.22, size.height * 0.55); // Hip
      path.lineTo(centerX - size.width * 0.25, size.height * 0.85); // Left leg
      path.lineTo(centerX - size.width * 0.15, size.height * 0.85);
      path.lineTo(centerX - size.width * 0.05, size.height * 0.55); // Crotch
      path.lineTo(centerX + size.width * 0.05, size.height * 0.55);
      path.lineTo(centerX + size.width * 0.15, size.height * 0.85); // Right leg
      path.lineTo(centerX + size.width * 0.25, size.height * 0.85);
      path.lineTo(centerX + size.width * 0.22, size.height * 0.55); // Hip
      path.lineTo(centerX + size.width * 0.25, size.height * 0.45); // Waist
      path.lineTo(centerX + size.width * 0.28, size.height * 0.35);
      path.lineTo(centerX + size.width * 0.35, size.height * 0.35); // Right arm
      path.lineTo(
        centerX + size.width * 0.42,
        size.height * 0.18,
      ); // Right shoulder
      path.lineTo(
        centerX + size.width * 0.08,
        size.height * 0.12,
      ); // Neck right
      path.close();
    } else {
      // Female silhouette - narrower shoulders, wider hips, defined waist
      // Head
      canvas.drawCircle(
        Offset(centerX, size.height * 0.06),
        size.width * 0.11,
        paint,
      );
      canvas.drawCircle(
        Offset(centerX, size.height * 0.06),
        size.width * 0.11,
        strokePaint,
      );

      // Body
      path.moveTo(centerX - size.width * 0.07, size.height * 0.12); // Neck left
      path.lineTo(
        centerX - size.width * 0.32,
        size.height * 0.18,
      ); // Left shoulder
      path.lineTo(centerX - size.width * 0.28, size.height * 0.32); // Left arm
      path.lineTo(centerX - size.width * 0.22, size.height * 0.32);
      path.lineTo(
        centerX - size.width * 0.18,
        size.height * 0.42,
      ); // Waist (narrow)
      path.lineTo(
        centerX - size.width * 0.28,
        size.height * 0.52,
      ); // Hip (wider)
      path.lineTo(centerX - size.width * 0.25, size.height * 0.85); // Left leg
      path.lineTo(centerX - size.width * 0.15, size.height * 0.85);
      path.lineTo(centerX - size.width * 0.05, size.height * 0.58); // Crotch
      path.lineTo(centerX + size.width * 0.05, size.height * 0.58);
      path.lineTo(centerX + size.width * 0.15, size.height * 0.85); // Right leg
      path.lineTo(centerX + size.width * 0.25, size.height * 0.85);
      path.lineTo(
        centerX + size.width * 0.28,
        size.height * 0.52,
      ); // Hip (wider)
      path.lineTo(
        centerX + size.width * 0.18,
        size.height * 0.42,
      ); // Waist (narrow)
      path.lineTo(centerX + size.width * 0.22, size.height * 0.32);
      path.lineTo(centerX + size.width * 0.28, size.height * 0.32); // Right arm
      path.lineTo(
        centerX + size.width * 0.32,
        size.height * 0.18,
      ); // Right shoulder
      path.lineTo(
        centerX + size.width * 0.07,
        size.height * 0.12,
      ); // Neck right
      path.close();
    }

    canvas.drawPath(path, paint);
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Custom painter for connection lines from silhouette to input fields
class _ConnectionLinesPainter extends CustomPainter {
  final ThemeData theme;
  final bool isMale;
  final bool isFemale;
  final double silhouetteHeight;

  _ConnectionLinesPainter({
    required this.theme,
    required this.isMale,
    required this.isFemale,
    required this.silhouetteHeight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = theme.colorScheme.primary.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final dotPaint = Paint()
      ..color = theme.colorScheme.primary
      ..style = PaintingStyle.fill;

    final centerX = size.width / 2;

    // Shoulders line (male only)
    if (isMale) {
      final shoulderY = silhouetteHeight * 0.15;
      canvas.drawLine(
        Offset(centerX + 40, shoulderY),
        Offset(size.width - 110, shoulderY),
        paint,
      );
      canvas.drawCircle(Offset(centerX + 40, shoulderY), 4, dotPaint);
    }

    // Chest line
    final chestY = silhouetteHeight * 0.25;
    canvas.drawLine(Offset(centerX - 35, chestY), Offset(110, chestY), paint);
    canvas.drawCircle(Offset(centerX - 35, chestY), 4, dotPaint);

    // Waist line
    final waistY = silhouetteHeight * 0.41;
    canvas.drawLine(
      Offset(centerX + 30, waistY),
      Offset(size.width - 110, waistY),
      paint,
    );
    canvas.drawCircle(Offset(centerX + 30, waistY), 4, dotPaint);

    // Hips line (female only)
    if (isFemale) {
      final hipsY = silhouetteHeight * 0.51;
      canvas.drawLine(Offset(centerX - 40, hipsY), Offset(110, hipsY), paint);
      canvas.drawCircle(Offset(centerX - 40, hipsY), 4, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
