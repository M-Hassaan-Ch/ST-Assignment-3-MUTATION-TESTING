import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

/// Onboarding stage that captures a single front-facing photo of the user.
///
/// Guides the user to include their shoulders and use a plain background.
/// Supports both camera capture and gallery selection.
class FaceCaptureStage extends StatefulWidget {
  final String? initialImage;
  final Function(String imagePath) onDataChanged;

  const FaceCaptureStage({
    super.key,
    this.initialImage,
    required this.onDataChanged,
  });

  @override
  State<FaceCaptureStage> createState() => _FaceCaptureStageState();
}

class _FaceCaptureStageState extends State<FaceCaptureStage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  final ImagePicker _picker = ImagePicker();
  String? _capturedImage;

  @override
  void initState() {
    super.initState();
    _capturedImage = widget.initialImage;

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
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
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? photo = await _picker.pickImage(
      source: source,
      preferredCameraDevice: CameraDevice.front,
      imageQuality: 85,
    );

    if (photo != null) {
      setState(() {
        _capturedImage = photo.path;
      });
      widget.onDataChanged(photo.path);
    }
  }

  void _showImageSourceSheet(BuildContext context) {
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: theme.colorScheme.surface,
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  title: Text(
                    'Take a photo',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    'Use your front camera',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.photo_library_rounded,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                  title: Text(
                    'Choose from gallery',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    'Select an existing photo',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.gallery);
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return FadeTransition(
      opacity: _fadeAnimation,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),

            // Header
            Text(
              "Your photo",
              style: GoogleFonts.poppins(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "We'll use this to build your personalized 3D avatar.",
              style: GoogleFonts.poppins(
                fontSize: 15,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 24),

            // Main content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    // Photo area — silhouette guide or captured image
                    _capturedImage == null
                        ? _buildGuideTemplate(theme)
                        : _buildCapturedPreview(theme),

                    const SizedBox(height: 24),

                    // Tips
                    _buildTipsList(theme),

                    const SizedBox(height: 24),

                    // Action button
                    _buildActionButton(theme),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Silhouette guide template showing the user how to frame the photo
  Widget _buildGuideTemplate(ThemeData theme) {
    return GestureDetector(
      onTap: () => _showImageSourceSheet(context),
      child: Container(
        width: double.infinity,
        height: 360,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.2),
            width: 2,
            strokeAlign: BorderSide.strokeAlignInside,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Silhouette guide
            CustomPaint(
              size: const Size(200, 300),
              painter: _SilhouettePainter(
                color: theme.colorScheme.primary.withValues(alpha: 0.15),
                outlineColor: theme.colorScheme.primary.withValues(alpha: 0.4),
              ),
            ),

            // Dashed border frame
            Positioned.fill(
              child: Container(
                margin: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
              ),
            ),

            // "Tap to capture" overlay
            Positioned(
              bottom: 30,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(alpha: 0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.camera_alt_rounded,
                      color: theme.colorScheme.onPrimary,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Tap to capture',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Shoulder line indicator
            Positioned(
              bottom: 95,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 1.5,
                    color: theme.colorScheme.primary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Include shoulders',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.primary.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 40,
                    height: 1.5,
                    color: theme.colorScheme.primary.withValues(alpha: 0.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Preview of the captured image with retake option
  Widget _buildCapturedPreview(ThemeData theme) {
    return Stack(
      children: [
        Container(
          width: double.infinity,
          height: 360,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: theme.colorScheme.primary,
              width: 3,
            ),
            image: DecorationImage(
              image: FileImage(File(_capturedImage!)),
              fit: BoxFit.cover,
            ),
          ),
        ),

        // Success badge
        Positioned(
          top: 12,
          right: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle,
                  color: theme.colorScheme.onPrimary,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Text(
                  'Photo ready',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Retake button
        Positioned(
          bottom: 12,
          right: 12,
          child: GestureDetector(
            onTap: () => _showImageSourceSheet(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.refresh_rounded,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Retake',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Instructional tips list
  Widget _buildTipsList(ThemeData theme) {
    final tips = [
      {
        'icon': Icons.person_outline_rounded,
        'text': 'Face the camera directly — front view only',
      },
      {
        'icon': Icons.accessibility_new_rounded,
        'text': 'Include the top of your shoulders in the frame',
      },
      {
        'icon': Icons.wallpaper_rounded,
        'text': 'Stand in front of a plain, simple background',
      },
      {
        'icon': Icons.light_mode_rounded,
        'text': 'Make sure your face is well-lit and clearly visible',
      },
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.tips_and_updates_rounded,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Photo tips',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...tips.map(
            (tip) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    tip['icon'] as IconData,
                    size: 18,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tip['text'] as String,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.75),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Main action button (capture or retake)
  Widget _buildActionButton(ThemeData theme) {
    if (_capturedImage != null) return const SizedBox.shrink();

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () => _showImageSourceSheet(context),
        icon: const Icon(Icons.camera_alt_rounded),
        label: Text(
          'Take or select your photo',
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: theme.colorScheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4,
          shadowColor: theme.colorScheme.primary.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}

/// Custom painter that draws a head+shoulders silhouette guide
class _SilhouettePainter extends CustomPainter {
  final Color color;
  final Color outlineColor;

  _SilhouettePainter({required this.color, required this.outlineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final outlinePaint = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final centerX = size.width / 2;

    // Head (oval)
    final headRect = Rect.fromCenter(
      center: Offset(centerX, size.height * 0.28),
      width: size.width * 0.4,
      height: size.height * 0.32,
    );
    canvas.drawOval(headRect, fillPaint);
    canvas.drawOval(headRect, outlinePaint);

    // Neck
    final neckPath = Path();
    final neckTop = size.height * 0.44;
    final neckBottom = size.height * 0.55;
    final neckWidth = size.width * 0.15;
    neckPath.moveTo(centerX - neckWidth, neckTop);
    neckPath.lineTo(centerX - neckWidth, neckBottom);
    neckPath.lineTo(centerX + neckWidth, neckBottom);
    neckPath.lineTo(centerX + neckWidth, neckTop);
    neckPath.close();
    canvas.drawPath(neckPath, fillPaint);
    canvas.drawPath(neckPath, outlinePaint);

    // Shoulders (rounded trapezoid)
    final shoulderPath = Path();
    final shoulderTop = size.height * 0.55;
    final shoulderBottom = size.height * 0.85;
    final shoulderWidthTop = size.width * 0.18;
    final shoulderWidthBottom = size.width * 0.5;
    shoulderPath.moveTo(centerX - shoulderWidthTop, shoulderTop);
    shoulderPath.quadraticBezierTo(
      centerX - shoulderWidthBottom * 1.1,
      shoulderTop + (shoulderBottom - shoulderTop) * 0.3,
      centerX - shoulderWidthBottom,
      shoulderBottom,
    );
    shoulderPath.lineTo(centerX + shoulderWidthBottom, shoulderBottom);
    shoulderPath.quadraticBezierTo(
      centerX + shoulderWidthBottom * 1.1,
      shoulderTop + (shoulderBottom - shoulderTop) * 0.3,
      centerX + shoulderWidthTop,
      shoulderTop,
    );
    shoulderPath.close();
    canvas.drawPath(shoulderPath, fillPaint);
    canvas.drawPath(shoulderPath, outlinePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
