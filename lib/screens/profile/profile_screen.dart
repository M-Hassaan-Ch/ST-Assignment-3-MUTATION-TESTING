import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:groomu/providers/user_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isEditing = false;
  bool _isLoggingOut = false;

  // Area options for dropdown
  final List<Map<String, String>> _areaOptions = [
    {'value': 'western', 'label': 'Western'},
    {'value': 'middle_eastern', 'label': 'Middle Eastern'},
    {'value': 'asian', 'label': 'Asian'},
    {'value': 'south_asian', 'label': 'South Asian'},
    {'value': 'african', 'label': 'African'},
    {'value': 'latin_american', 'label': 'Latin American'},
  ];

  String _getAreaLabel(String? value) {
    if (value == null) return 'Not set';
    final option = _areaOptions.firstWhere(
      (o) => o['value'] == value,
      orElse: () => {'label': value},
    );
    return option['label'] ?? value;
  }

  String _getGenderLabel(String? value) {
    if (value == null) return 'Not set';
    switch (value) {
      case 'male':
        return 'Male';
      case 'female':
        return 'Female';
      default:
        return value;
    }
  }

  Future<void> _showEditDialog({
    required String title,
    required String field,
    required String? currentValue,
    bool isNumber = false,
    bool isDropdown = false,
    List<Map<String, String>>? dropdownOptions,
  }) async {
    final controller = TextEditingController(text: currentValue ?? '');
    String? selectedValue = currentValue;

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Edit $title',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        content: isDropdown && dropdownOptions != null
            ? StatefulBuilder(
                builder: (context, setDialogState) {
                  return DropdownButtonFormField<String>(
                    value: selectedValue,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: dropdownOptions.map((option) {
                      return DropdownMenuItem(
                        value: option['value'],
                        child: Text(option['label']!),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setDialogState(() {
                        selectedValue = value;
                      });
                    },
                  );
                },
              )
            : TextField(
                controller: controller,
                keyboardType: isNumber
                    ? TextInputType.number
                    : TextInputType.text,
                decoration: InputDecoration(
                  hintText: 'Enter $title',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                autofocus: true,
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              final value = isDropdown ? selectedValue : controller.text;
              Navigator.pop(context, value);
            },
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text('Save', style: GoogleFonts.poppins()),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      try {
        dynamic valueToSave = result;
        if (isNumber) {
          valueToSave = double.tryParse(result) ?? int.tryParse(result);
        }
        await ref
            .read(userProfileProvider.notifier)
            .updateField(field, valueToSave);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$title updated successfully'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to update: $e'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  Widget _buildBmiCard(double bmi, ThemeData theme) {
    String category;
    Color color;

    if (bmi < 18.5) {
      category = 'Underweight';
      color = Colors.blue;
    } else if (bmi < 25) {
      category = 'Normal';
      color = Colors.green;
    } else if (bmi < 30) {
      category = 'Overweight';
      color = Colors.orange;
    } else {
      category = 'Obese';
      color = Colors.red;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.1), color.withValues(alpha: 0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.monitor_heart_outlined, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BMI',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                Text(
                  bmi.toStringAsFixed(1),
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              category,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileField({
    required IconData icon,
    required String label,
    required String? value,
    required String field,
    String? displayValue,
    bool isNumber = false,
    bool isDropdown = false,
    bool isCompact = false,
    List<Map<String, String>>? dropdownOptions,
  }) {
    final theme = Theme.of(context);
    final displayVal = displayValue ?? value ?? 'Not set';

    return InkWell(
      onTap: () => _showEditDialog(
        title: label,
        field: field,
        currentValue: value,
        isNumber: isNumber,
        isDropdown: isDropdown,
        dropdownOptions: dropdownOptions,
      ),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.all(isCompact ? 12 : 16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.1),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(isCompact ? 8 : 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(isCompact ? 10 : 12),
              ),
              child: Icon(
                icon,
                color: theme.colorScheme.primary,
                size: isCompact ? 18 : 22,
              ),
            ),
            SizedBox(width: isCompact ? 10 : 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    displayVal,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: value != null
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.edit_outlined,
              color: theme.colorScheme.primary.withValues(alpha: 0.6),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12, top: 24),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.primary,
          letterSpacing: 1,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Show a full-screen spinner immediately while logging out
    if (_isLoggingOut) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final profileAsync = ref.watch(userProfileProvider);
    final String userEmail =
        Supabase.instance.client.auth.currentUser?.email ?? 'No Email';

    return profileAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, stack) => Scaffold(
        appBar: AppBar(title: const Text("Profile")),
        body: Center(child: Text("Error loading profile: $err")),
      ),
      data: (profile) {
        final userName = profile?.userName ?? "User";
        final isMale = profile?.gender == 'male';
        final isFemale = profile?.gender == 'female';

        return Scaffold(
          backgroundColor: theme.colorScheme.surfaceContainerLowest,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text(
              'Profile',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
            centerTitle: true,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 10),

                // Profile Header Card
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary,
                        theme.colorScheme.primary.withValues(alpha: 0.8),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    //crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Avatar
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: CircleAvatar(
                          radius: 45,
                          backgroundColor: Colors.white,
                          child: profile?.avatarUrl != null
                              ? ClipOval(
                                  child: CachedNetworkImage(
                                    imageUrl: profile!.avatarUrl!,
                                    width: 86,
                                    height: 86,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) =>
                                        const CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                    errorWidget: (context, url, error) => Icon(
                                      Icons.person,
                                      size: 50,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                )
                              : Icon(
                                  Icons.person,
                                  size: 50,
                                  color: theme.colorScheme.primary,
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        userName,
                        style: GoogleFonts.poppins(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        userEmail,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                      if (profile?.age != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${profile!.age} years old',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Personal Info Section
                _buildSectionHeader('PERSONAL INFO'),
                _buildProfileField(
                  icon: Icons.person_outline,
                  label: 'Name',
                  value: profile?.userName,
                  field: 'name',
                ),
                const SizedBox(height: 12),
                _buildProfileField(
                  icon: Icons.wc_outlined,
                  label: 'Gender',
                  value: profile?.gender,
                  displayValue: _getGenderLabel(profile?.gender),
                  field: 'gender',
                  isDropdown: true,
                  dropdownOptions: [
                    {'value': 'male', 'label': 'Male'},
                    {'value': 'female', 'label': 'Female'},
                  ],
                ),
                const SizedBox(height: 12),
                _buildProfileField(
                  icon: Icons.cake_outlined,
                  label: 'Age',
                  value: profile?.age?.toString(),
                  field: 'age',
                  isNumber: true,
                ),
                const SizedBox(height: 12),
                _buildProfileField(
                  icon: Icons.public_outlined,
                  label: 'Region',
                  value: profile?.area,
                  displayValue: _getAreaLabel(profile?.area),
                  field: 'area',
                  isDropdown: true,
                  dropdownOptions: _areaOptions,
                ),

                // Body Measurements Section
                _buildSectionHeader('BODY MEASUREMENTS'),
                Row(
                  children: [
                    Expanded(
                      child: _buildProfileField(
                        icon: Icons.height,
                        label: 'Height',
                        value: profile?.height?.toString(),
                        displayValue: profile?.height != null
                            ? '${profile!.height!.toStringAsFixed(0)} cm'
                            : null,
                        field: 'height',
                        isNumber: true,
                        isCompact: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildProfileField(
                        icon: Icons.monitor_weight_outlined,
                        label: 'Weight',
                        value: profile?.weight?.toString(),
                        displayValue: profile?.weight != null
                            ? '${profile!.weight!.toStringAsFixed(0)} kg'
                            : null,
                        field: 'weight',
                        isNumber: true,
                        isCompact: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // BMI Display
                if (profile?.bmi != null) _buildBmiCard(profile!.bmi!, theme),
                const SizedBox(height: 12),
                _buildProfileField(
                  icon: Icons.straighten,
                  label: 'Chest',
                  value: profile?.chest?.toString(),
                  displayValue: profile?.chest != null
                      ? '${profile!.chest!.toStringAsFixed(0)} cm'
                      : null,
                  field: 'chest',
                  isNumber: true,
                ),
                const SizedBox(height: 12),
                _buildProfileField(
                  icon: Icons.accessibility_new,
                  label: 'Waist',
                  value: profile?.waist?.toString(),
                  displayValue: profile?.waist != null
                      ? '${profile!.waist!.toStringAsFixed(0)} cm'
                      : null,
                  field: 'waist',
                  isNumber: true,
                ),
                const SizedBox(height: 12),
                // Show shoulders for male, hips for female
                if (isMale)
                  _buildProfileField(
                    icon: Icons.fitness_center,
                    label: 'Shoulders',
                    value: profile?.shoulders?.toString(),
                    displayValue: profile?.shoulders != null
                        ? '${profile!.shoulders!.toStringAsFixed(0)} cm'
                        : null,
                    field: 'shoulders',
                    isNumber: true,
                  ),
                if (isFemale)
                  _buildProfileField(
                    icon: Icons.accessibility,
                    label: 'Hips',
                    value: profile?.hips?.toString(),
                    displayValue: profile?.hips != null
                        ? '${profile!.hips!.toStringAsFixed(0)} cm'
                        : null,
                    field: 'hips',
                    isNumber: true,
                  ),

                const SizedBox(height: 32),

                // Logout Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      // Immediately show a full-screen spinner
                      setState(() => _isLoggingOut = true);
                      await ref.read(userProfileProvider.notifier).signOut();
                      // Pop to root where _AuthGate shows AuthScreen
                      if (context.mounted) {
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade50,
                      foregroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.logout, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Log Out',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      },
    );
  }
}
