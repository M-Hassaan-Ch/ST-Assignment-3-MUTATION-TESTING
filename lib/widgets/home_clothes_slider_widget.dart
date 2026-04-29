import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:groomu/models/wardrobe_item_model.dart';

/// Represents an item in the home carousel.
class CarouselItem {
  /// Signed URL for the thumbnail image. Null if not available (placeholder shown).
  final String? thumbnailUrl;

  /// Display label.
  final String label;

  /// Sub-category (e.g., "shirt", "sneakers").
  final String category;

  /// Top-level type: "clothes", "shoes", "hair".
  final String type;

  /// Body slot this item occupies.
  final String bodySlot;

  /// Reference to the full wardrobe item data (for 3D model loading).
  final WardrobeItem? wardrobeItem;

  CarouselItem({
    this.thumbnailUrl,
    required this.label,
    required this.category,
    required this.type,
    required this.bodySlot,
    this.wardrobeItem,
  });
}

class HomeClothesCarousel extends StatefulWidget {
  final List<CarouselItem> items;
  final Function(int index, CarouselItem item) onItemChanged;
  final Function(String? category) onCategoryChanged;
  final String? selectedCategory;

  const HomeClothesCarousel({
    super.key,
    required this.items,
    required this.onItemChanged,
    required this.onCategoryChanged,
    this.selectedCategory,
  });

  @override
  State<HomeClothesCarousel> createState() => _HomeClothesCarouselState();
}

class _HomeClothesCarouselState extends State<HomeClothesCarousel> {
  late PageController _pageController;
  int _currentIndex = 0;
  bool _isCategoryMenuOpen = false;

  final List<Map<String, dynamic>> _categories = [
    {'value': null, 'label': 'All', 'icon': Icons.grid_view_rounded},
    {'value': 'shirt', 'label': 'Shirts', 'icon': Icons.dry_cleaning},
    {'value': 'pants', 'label': 'Pants', 'icon': Icons.checkroom},
    {'value': 'jacket', 'label': 'Jackets', 'icon': Icons.layers},
    {'value': 'dress', 'label': 'Dress', 'icon': Icons.accessibility},
    {'value': 'shoes', 'label': 'Shoes', 'icon': Icons.ice_skating},
    {'value': 'hair', 'label': 'Hair', 'icon': Icons.face},
  ];

  @override
  void initState() {
    super.initState();
    _initPageController();
  }

  void _initPageController() {
    final itemCount = _filteredItems.length;
    final initialPage = itemCount >= 5
        ? 500 * (itemCount > 0 ? itemCount : 1)
        : 0;
    _pageController = PageController(
      viewportFraction: 0.22,
      initialPage: initialPage,
    );
  }

  @override
  void didUpdateWidget(covariant HomeClothesCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Reset page controller when category changes
    if (oldWidget.selectedCategory != widget.selectedCategory) {
      _currentIndex = 0;
      _pageController.dispose();
      _initPageController();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<CarouselItem> get _filteredItems {
    if (widget.selectedCategory == null) return widget.items;

    final cat = widget.selectedCategory!.toLowerCase();

    // "shoes" and "hair" filter by type, others filter by category
    if (cat == 'shoes' || cat == 'hair') {
      return widget.items
          .where((item) => item.type.toLowerCase() == cat)
          .toList();
    }

    return widget.items
        .where(
          (item) => item.category.toLowerCase().contains(cat),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = _filteredItems;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Category Buttons (Right side, collapsible)
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              margin: const EdgeInsets.only(right: 8),
              padding: EdgeInsets.symmetric(
                vertical: _isCategoryMenuOpen ? 6 : 0,
                horizontal: 4,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Toggle button
                  GestureDetector(
                    onTap: () {
                      setState(
                        () => _isCategoryMenuOpen = !_isCategoryMenuOpen,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isCategoryMenuOpen ? Icons.close : Icons.filter_list,
                        size: 18,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                  ),
                  // Category items (shown when expanded)
                  AnimatedCrossFade(
                    duration: const Duration(milliseconds: 200),
                    crossFadeState: _isCategoryMenuOpen
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    firstChild: const SizedBox.shrink(),
                    secondChild: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: _categories.map((cat) {
                        final String? catValue = cat['value'] as String?;
                        final isSelected = widget.selectedCategory == catValue;
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: GestureDetector(
                            onTap: () {
                              widget.onCategoryChanged(catValue);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                cat['icon'],
                                size: 18,
                                color: isSelected
                                    ? Colors.white
                                    : theme.colorScheme.onSurface.withValues(
                                        alpha: 0.6,
                                      ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 6),

        // Compact Carousel Slider
        SizedBox(
          height: 60,
          child: items.isEmpty
              ? Center(
                  child: Text(
                    'No items',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                )
              : PageView.builder(
                  controller: _pageController,
                  // Only use infinite scroll for 5+ items
                  itemCount: items.length >= 5
                      ? items.length * 1000
                      : items.length,
                  onPageChanged: (index) {
                    final actualIndex = items.length >= 5
                        ? index % items.length
                        : index;
                    setState(() => _currentIndex = actualIndex);
                    widget.onItemChanged(actualIndex, items[actualIndex]);
                  },
                  itemBuilder: (context, index) {
                    final actualIndex = items.length >= 5
                        ? index % items.length
                        : index;
                    final isCenter = actualIndex == _currentIndex;
                    final item = items[actualIndex];

                    return Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: isCenter ? 55 : 42,
                        width: isCenter ? 55 : 42,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isCenter
                                ? theme.colorScheme.primary
                                : theme.colorScheme.outline.withValues(
                                    alpha: 0.2,
                                  ),
                            width: isCenter ? 2 : 1,
                          ),
                          boxShadow: isCenter
                              ? [
                                  BoxShadow(
                                    color: theme.colorScheme.primary.withValues(
                                      alpha: 0.25,
                                    ),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : null,
                        ),
                        child: ClipOval(
                          child: item.thumbnailUrl != null
                              ? CachedNetworkImage(
                                  imageUrl: item.thumbnailUrl!,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => _buildPlaceholder(theme, item),
                                  errorWidget: (context, url, error) =>
                                      _buildPlaceholder(theme, item),
                                )
                              : _buildPlaceholder(theme, item),
                        ),
                      ),
                    );
                  },
                ),
        ),

        // Compact Item label
        if (items.isNotEmpty)
          Text(
            _formatText(
              items.isNotEmpty && _currentIndex < items.length
                  ? items[_currentIndex].label
                  : '',
            ),
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
      ],
    );
  }

  /// Builds a placeholder icon when no thumbnail is available.
  Widget _buildPlaceholder(ThemeData theme, CarouselItem item) {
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

    return Container(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          icon,
          size: 18,
          color: theme.colorScheme.outline,
        ),
      ),
    );
  }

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
}
