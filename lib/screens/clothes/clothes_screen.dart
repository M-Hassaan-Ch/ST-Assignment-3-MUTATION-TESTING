import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:groomu/providers/user_provider.dart';
import 'package:groomu/models/wardrobe_item_model.dart';
import 'package:groomu/services/wardrobe_service.dart';
import 'package:cached_network_image/cached_network_image.dart';

class ClothesScreen extends ConsumerStatefulWidget {
  const ClothesScreen({super.key});

  @override
  ConsumerState<ClothesScreen> createState() => _ClothesScreenState();
}

class _ClothesScreenState extends ConsumerState<ClothesScreen>
    with SingleTickerProviderStateMixin {
  final _wardrobeService = WardrobeService();

  List<WardrobeItem> _allItems = [];
  Map<String, String?> _thumbnailUrls = {};
  bool _isLoading = true;
  String? _selectedCategory;
  late AnimationController _animationController;

  final List<Map<String, dynamic>> _categories = [
    {'value': null, 'label': 'All', 'icon': Icons.grid_view_rounded},
    {'value': 'shirt', 'label': 'Shirts', 'icon': Icons.dry_cleaning},
    {'value': 'pants', 'label': 'Pants', 'icon': Icons.checkroom},
    {'value': 'jacket', 'label': 'Jackets', 'icon': Icons.layers},
    {'value': 'shoes', 'label': 'Shoes', 'icon': Icons.ice_skating},
    {'value': 'hair', 'label': 'Hair', 'icon': Icons.face},
    {'value': 'accessories', 'label': 'Accessories', 'icon': Icons.watch},
  ];

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);

    try {
      final profile = ref.read(userProfileProvider).value;
      final gender = profile?.gender;
      final items = await _wardrobeService.fetchAllWardrobeItems(gender: gender);

      // Fetch thumbnail URLs for all items
      final thumbnailMap = <String, String?>{};
      for (final item in items) {
        final url = await _wardrobeService.getThumbnailSignedUrl(
          item.thumbnailPath,
        );
        thumbnailMap[item.uniqueKey] = url;
      }

      setState(() {
        _allItems = items;
        _thumbnailUrls = thumbnailMap;
        _isLoading = false;
      });

      debugPrint('Fetched ${items.length} total wardrobe items');
    } catch (e, stack) {
      debugPrint('Error fetching wardrobe items: $e');
      debugPrint('Stack: $stack');
      setState(() => _isLoading = false);
    }
  }

  List<WardrobeItem> get _filteredItems {
    if (_selectedCategory == null) return _allItems;

    final cat = _selectedCategory!.toLowerCase();

    // Filter by type for shoes and hair
    if (cat == 'shoes' || cat == 'hair') {
      return _allItems.where((i) => i.type.toLowerCase() == cat).toList();
    }

    // Filter by category for everything else
    return _allItems
        .where((i) => i.category.toLowerCase() == cat)
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fetchData();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  String _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'shirt':
        return '👕';
      case 'pants':
        return '👖';
      case 'jacket':
        return '🧥';
      case 'shoes':
      case 'sneakers':
      case 'boots':
      case 'sandals':
        return '👟';
      case 'accessories':
        return '⌚';
      case 'dress':
        return '👗';
      case 'short':
      case 'long':
      case 'braids':
      case 'curly':
        return '💇';
      default:
        return '👔';
    }
  }

  String _getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'shoes':
        return '👟';
      case 'hair':
        return '💇';
      default:
        return '👕';
    }
  }

  void _showItemDetails(WardrobeItem item) {
    final thumbnailUrl = _thumbnailUrls[item.uniqueKey];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ItemDetailSheet(
        item: item,
        thumbnailUrl: thumbnailUrl,
        getCategoryIcon: _getCategoryIcon,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Wardrobe',
                      style: GoogleFonts.poppins(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      '${_allItems.length} items',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: theme.colorScheme.onSurface.withOpacity(0.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Category Filter
            SliverToBoxAdapter(
              child: Container(
                height: 50,
                margin: const EdgeInsets.only(top: 8),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _categories.length,
                  itemBuilder: (context, index) {
                    final category = _categories[index];
                    final isSelected = _selectedCategory == category['value'];

                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedCategory = category['value'];
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(25),
                            border: Border.all(
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outline.withOpacity(0.2),
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: theme.colorScheme.primary
                                          .withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                category['icon'],
                                size: 18,
                                color: isSelected
                                    ? Colors.white
                                    : theme.colorScheme.onSurface.withOpacity(
                                        0.6,
                                      ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                category['label'],
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: isSelected
                                      ? Colors.white
                                      : theme.colorScheme.onSurface.withOpacity(
                                          0.7,
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 20)),

            // Loading State
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              ),

            // Empty State
            if (!_isLoading && _filteredItems.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.checkroom_outlined,
                        size: 80,
                        color: theme.colorScheme.outline.withOpacity(0.3),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No items found',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          color: theme.colorScheme.onSurface.withOpacity(0.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Items Grid
            if (!_isLoading && _filteredItems.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.65,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final item = _filteredItems[index];
                    final thumbnailUrl = _thumbnailUrls[item.uniqueKey];

                    return _WardrobeCard(
                      item: item,
                      thumbnailUrl: thumbnailUrl,
                      categoryIcon: item.type == 'hair'
                          ? _getTypeIcon(item.type)
                          : _getCategoryIcon(item.category),
                      onTap: () => _showItemDetails(item),
                    );
                  }, childCount: _filteredItems.length),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }
}

// ─── Wardrobe Card Widget ─────────────────────────────────────────────

class _WardrobeCard extends StatelessWidget {
  final WardrobeItem item;
  final String? thumbnailUrl;
  final String categoryIcon;
  final VoidCallback onTap;

  const _WardrobeCard({
    required this.item,
    required this.thumbnailUrl,
    required this.categoryIcon,
    required this.onTap,
  });

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() + w.substring(1) : '')
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image / Thumbnail
            Expanded(
              flex: 3,
              child: Stack(
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                      child: thumbnailUrl != null
                          ? CachedNetworkImage(
                              imageUrl: thumbnailUrl!,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: theme.colorScheme.primary
                                      .withOpacity(0.5),
                                ),
                              ),
                              errorWidget: (context, url, error) =>
                                  _buildThumbnailPlaceholder(theme),
                            )
                          : _buildThumbnailPlaceholder(theme),
                    ),
                  ),
                  // Type badge
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _capitalize(item.type),
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Details
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _capitalize(item.name),
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _capitalize(item.category),
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        if (item.brand != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _capitalize(item.brand ?? 'No Brand'),
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color:
                                    theme.colorScheme.onSecondaryContainer,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnailPlaceholder(ThemeData theme) {
    IconData icon;
    switch (item.type) {
      case 'shoes':
        icon = Icons.ice_skating;
        break;
      case 'hair':
        icon = Icons.face;
        break;
      default:
        icon = Icons.checkroom;
    }

    return Center(
      child: Icon(
        icon,
        color: theme.colorScheme.outline,
        size: 40,
      ),
    );
  }
}

// ─── Item Detail Sheet ────────────────────────────────────────────────

class _ItemDetailSheet extends StatelessWidget {
  final WardrobeItem item;
  final String? thumbnailUrl;
  final String Function(String) getCategoryIcon;

  const _ItemDetailSheet({
    required this.item,
    required this.thumbnailUrl,
    required this.getCategoryIcon,
  });

  String _formatText(String text) {
    if (text.isEmpty) return text;
    return text
        .replaceAll('_', ' ')
        .split(' ')
        .map(
          (word) =>
              word.isNotEmpty ? word[0].toUpperCase() + word.substring(1) : '',
        )
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.outline.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Image / Placeholder
                  Container(
                    height: 300,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: thumbnailUrl != null
                          ? CachedNetworkImage(
                              imageUrl: thumbnailUrl!,
                              fit: BoxFit.contain,
                              placeholder: (context, url) =>
                                  const Center(child: CircularProgressIndicator()),
                              errorWidget: (context, url, error) =>
                                  _buildDetailPlaceholder(theme),
                            )
                          : _buildDetailPlaceholder(theme),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Category Emoji + Name
                  Row(
                    children: [
                      Text(
                        getCategoryIcon(item.category),
                        style: const TextStyle(fontSize: 32),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _formatText(item.name),
                          style: GoogleFonts.poppins(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Details Grid
                  _buildDetailRow(
                    context,
                    icon: Icons.category_outlined,
                    label: 'Category',
                    value: _formatText(item.category),
                  ),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                    context,
                    icon: Icons.style_outlined,
                    label: 'Type',
                    value: _formatText(item.type),
                  ),
                  if (item.brand != null) ...[
                    const SizedBox(height: 12),
                    _buildDetailRow(
                      context,
                      icon: Icons.branding_watermark_outlined,
                      label: 'Brand',
                      value: _formatText(item.brand ?? 'Unknown'),
                    ),
                  ],
                  if (item.area != null) ...[
                    const SizedBox(height: 12),
                    _buildDetailRow(
                      context,
                      icon: Icons.public_outlined,
                      label: 'Region Style',
                      value: _formatText(item.area ?? 'Unknown'),
                    ),
                  ],
                  if (item.fashionType != null) ...[
                    const SizedBox(height: 12),
                    _buildDetailRow(
                      context,
                      icon: Icons.diamond_outlined,
                      label: 'Fashion Type',
                      value: _formatText(item.fashionType ?? 'Unknown'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  _buildDetailRow(
                    context,
                    icon: Icons.straighten,
                    label: 'Available Sizes',
                    value: item.modelPaths.keys
                        .where((k) => k != 'default')
                        .join(', ')
                        .toUpperCase(),
                  ),
                  const SizedBox(height: 24),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {},
                          icon: const Icon(Icons.favorite_border),
                          label: const Text('Save'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            // Close sheet — the home screen slider handles try-on
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.view_in_ar),
                          label: const Text('Try On'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailPlaceholder(ThemeData theme) {
    return Center(
      child: Icon(
        item.type == 'shoes'
            ? Icons.ice_skating
            : item.type == 'hair'
                ? Icons.face
                : Icons.checkroom,
        size: 60,
        color: theme.colorScheme.outline,
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: theme.colorScheme.primary, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                  ),
                ),
                Text(
                  value.isEmpty ? 'N/A' : value,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
