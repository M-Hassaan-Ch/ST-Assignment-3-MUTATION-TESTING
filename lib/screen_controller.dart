import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:groomu/screens/clothes/clothes_screen.dart';
import 'package:groomu/screens/chat/ai_chat_screen.dart';
import 'package:groomu/screens/diet/diet_screen.dart';
import 'package:groomu/screens/home/home_screen.dart';
import 'package:groomu/screens/profile/profile_screen.dart';
import 'package:groomu/screens/workout/workout_screen.dart';
import 'package:line_icons/line_icons.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ScreenController extends StatefulWidget {
  const ScreenController({super.key});
  @override
  State<ScreenController> createState() {
    return _ScreenControllerState();
  }
}

class _ScreenControllerState extends State<ScreenController> {
  var _selectedIndex = 0;
  String? _avatarUrl;
  final supabase = Supabase.instance.client;

  static const List<Widget> _screens = [
    HomeScreen(),
    WorkoutScreen(),
    DietScreen(),
    ClothesScreen(),
    AiChatScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _fetchUserAvatar();
  }

  Future<void> _fetchUserAvatar() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId != null) {
        final response = await supabase
            .from('Profiles')
            .select('avatar_url')
            .eq('id', userId)
            .single();

        final avatarUrl = response['avatar_url'] as String?;
        if (mounted && avatarUrl != null) {
          setState(() {
            _avatarUrl = avatarUrl;
          });
        }
      }
    } catch (e) {
      debugPrint('Failed to fetch avatar: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 50,
        actions: [
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              ).then((_) {
                // Refresh avatar when returning from profile
                _fetchUserAvatar();
              });
            },
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              child: _avatarUrl != null
                  ? Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: theme.colorScheme.primary,
                          width: 2,
                        ),
                      ),
                      child: ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: _avatarUrl!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: theme.colorScheme.primaryContainer,
                            child: Icon(
                              Icons.person,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: theme.colorScheme.primaryContainer,
                            child: Icon(
                              Icons.person,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                    )
                  : Icon(
                      Icons.account_circle_outlined,
                      size: 33,
                      color: theme.colorScheme.onSurface,
                    ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              blurRadius: 20,
              color: Colors.black.withValues(alpha: 0.1),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8),
            child: GNav(
              rippleColor: Colors.grey[300]!,
              hoverColor: Colors.grey[100]!,
              gap: 5,
              activeColor: Colors.black,
              iconSize: 22,
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              duration: Duration(milliseconds: 300),
              tabBackgroundColor: Colors.grey[100]!,
              color: Colors.black,
              tabs: [
                GButton(icon: LineIcons.home, text: 'Home'),
                GButton(icon: LineIcons.dumbbell, text: 'Workout'),
                GButton(icon: LineIcons.utensils, text: 'Diet'),
                GButton(icon: LineIcons.tShirt, text: 'Clothes'),
                GButton(icon: LineIcons.robot, text: 'AI Chat'),
              ],
              selectedIndex: _selectedIndex,
              onTabChange: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
            ),
          ),
        ),
      ),
      body: IndexedStack(index: _selectedIndex, children: _screens),
    );
  }
}
