import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';

class AvatarStage extends StatefulWidget {
  final String? initialAvatarUrl;
  final String gender;
  final Function(String avatarUrl) onDataChanged;

  const AvatarStage({
    super.key,
    this.initialAvatarUrl,
    required this.gender,
    required this.onDataChanged,
  });

  @override
  State<AvatarStage> createState() => _AvatarStageState();
}

class _AvatarStageState extends State<AvatarStage>
    with SingleTickerProviderStateMixin {
  String? _selectedAvatarUrl;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // Avatar URLs - these are placeholder URLs for demo
  // You can replace with actual Supabase URLs later
  final List<String> _maleAvatars = [
    'https://api.dicebear.com/7.x/avataaars/png?seed=Felix&backgroundColor=b6e3f4',
    'https://api.dicebear.com/7.x/avataaars/png?seed=Dusty&backgroundColor=c0aede',
    'https://api.dicebear.com/7.x/avataaars/png?seed=Jasper&backgroundColor=d1d4f9',
    'https://api.dicebear.com/7.x/avataaars/png?seed=Oliver&backgroundColor=ffd5dc',
    'https://api.dicebear.com/7.x/avataaars/png?seed=Leo&backgroundColor=ffdfbf',
    'https://api.dicebear.com/7.x/avataaars/png?seed=Max&backgroundColor=c1f4c5',
  ];

  final List<String> _femaleAvatars = [
    'https://api.dicebear.com/7.x/avataaars/png?seed=Luna&backgroundColor=ffd5dc',
    'https://api.dicebear.com/7.x/avataaars/png?seed=Sophie&backgroundColor=c0aede',
    'https://api.dicebear.com/7.x/avataaars/png?seed=Bella&backgroundColor=b6e3f4',
    'https://api.dicebear.com/7.x/avataaars/png?seed=Emma&backgroundColor=d1d4f9',
    'https://api.dicebear.com/7.x/avataaars/png?seed=Mia&backgroundColor=ffdfbf',
    'https://api.dicebear.com/7.x/avataaars/png?seed=Ava&backgroundColor=c1f4c5',
  ];

  List<String> get _avatars {
    switch (widget.gender) {
      case 'female':
        return _femaleAvatars;
      default:
        return _maleAvatars;
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedAvatarUrl = widget.initialAvatarUrl;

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
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
              "Choose your avatar 🎭",
              style: GoogleFonts.poppins(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Pick a profile picture that represents you",
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 32),

            // Selected Avatar Preview
            if (_selectedAvatarUrl != null)
              Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary,
                        theme.colorScheme.secondary,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.primary.withOpacity(0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 60,
                    backgroundColor: theme.colorScheme.surface,
                    child: ClipOval(
                      child: CachedNetworkImage(
                        imageUrl: _selectedAvatarUrl!,
                        width: 112,
                        height: 112,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        errorWidget: (context, url, error) =>
                            const Icon(Icons.error),
                      ),
                    ),
                  ),
                ),
              ),
            if (_selectedAvatarUrl != null) const SizedBox(height: 32),

            // Avatar Grid
            Text(
              "Select an avatar",
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1,
              ),
              itemCount: _avatars.length,
              itemBuilder: (context, index) {
                final avatarUrl = _avatars[index];
                final isSelected = _selectedAvatarUrl == avatarUrl;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedAvatarUrl = avatarUrl;
                    });
                    widget.onDataChanged(avatarUrl);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? theme.colorScheme.primary
                            : Colors.transparent,
                        width: 3,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: theme.colorScheme.primary.withOpacity(
                                  0.3,
                                ),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                    ),
                    child: Stack(
                      children: [
                        ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: avatarUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: theme.colorScheme.surfaceContainerHighest,
                              child: const Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: theme.colorScheme.errorContainer,
                              child: Icon(
                                Icons.error_outline,
                                color: theme.colorScheme.error,
                              ),
                            ),
                          ),
                        ),
                        if (isSelected)
                          Positioned(
                            right: 4,
                            bottom: 4,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.check,
                                size: 16,
                                color: theme.colorScheme.onPrimary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            // Skip option hint
            Center(
              child: Text(
                "You can change this later in settings",
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: theme.colorScheme.onSurface.withOpacity(0.5),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
