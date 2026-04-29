import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:groomu/models/wardrobe_item_model.dart';
import 'package:groomu/services/wardrobe_service.dart';
import 'package:groomu/widgets/home_clothes_slider_widget.dart';
import 'package:groomu/widgets/threejs_model_viewer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:groomu/services/gemini_service.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _supabase = Supabase.instance.client;
  final _wardrobeService = WardrobeService();

  // ─── State ──────────────────────────────────────────────────────
  List<WardrobeItem> _allItems = [];
  List<CarouselItem> _carouselItems = [];
  bool _isLoading = true;
  String? _selectedCategory;
  String _userSize = 'M'; // Default size
  String? _userGender;
  String? _bodyModelUrl;

  bool _isInitializingWardrobe = true;
  bool _baseModelLoaded = false;
  final Set<String> _currentlyLoadingItems = {};

  bool get _isModelBusy => _isInitializingWardrobe || !_baseModelLoaded || _currentlyLoadingItems.isNotEmpty;

  /// Maps bodySlot → uniqueKey of the currently equipped item
  final Map<String, String> _equippedItems = {};

  /// Tracks which items have already been loaded into the 3D scene
  final Set<String> _loadedItemKeys = {};

  /// GlobalKey to access the ThreeJSModelViewer state
  final GlobalKey<ThreeJSModelViewerState> _viewerKey = GlobalKey();

  // Recommendation State
  bool _isRecommendationOpen = false;
  bool _isRecommending = false;
  String? _recommendedFashionType;
  String? _recommendationExplanation;
  String? _recommendationError;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    setState(() => _isLoading = true);

    try {
      // Fetch user profile data
      await _fetchUserProfile();

      // Fetch body model URL
      await _fetchBodyModelUrl();

      // Fetch all wardrobe items matching the user's gender
      final items = await _wardrobeService.fetchAllWardrobeItems(gender: _userGender);

      // Build carousel items with thumbnail URLs
      final carouselItems = <CarouselItem>[];
      for (final item in items) {
        final thumbnailUrl = await _wardrobeService.getThumbnailSignedUrl(
          item.thumbnailPath,
        );
        carouselItems.add(CarouselItem(
          thumbnailUrl: thumbnailUrl,
          label: item.name,
          category: item.category,
          type: item.type,
          bodySlot: item.bodySlot,
          wardrobeItem: item,
        ));
      }

      setState(() {
        _allItems = items;
        _carouselItems = carouselItems;
        _isLoading = false;
      });

      // Load the body model into the 3D viewer
      if (_bodyModelUrl != null) {
        // Small delay to ensure WebView is ready
        await Future.delayed(const Duration(milliseconds: 500));
        _viewerKey.currentState?.loadBaseModel(_bodyModelUrl!);
      }

      // Load previously equipped items
      await _restoreEquippedItems();

      if (mounted) {
        setState(() {
          _isInitializingWardrobe = false;
        });
      }
    } catch (e) {
      debugPrint('Failed to initialize home screen: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isInitializingWardrobe = false;
        });
      }
    }
  }

  Future<void> _fetchUserProfile() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId != null) {
        final response = await _supabase
            .from('Profiles')
            .select('gender, clothing_size, model_url')
            .eq('id', userId)
            .single();
        _userSize = (response['clothing_size'] as String?) ?? 'M';
        _userGender = response['gender'] as String?;
      }
    } catch (e) {
      debugPrint('Failed to fetch user profile: $e');
    }
  }

  Future<void> _fetchBodyModelUrl() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId != null) {
        final response = await _supabase
            .from('Profiles')
            .select('model_url')
            .eq('id', userId)
            .single();
        final modelPath = response['model_url'] as String?;
        if (modelPath != null) {
          // The bucket is private, so we ALWAYS need a signed URL
          _bodyModelUrl =
              await _wardrobeService.getBodyModelSignedUrl(modelPath);
        }
      }
    } catch (e) {
      debugPrint('Failed to fetch body model URL: $e');
    }
  }

  Future<void> _restoreEquippedItems() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      final saved = await _wardrobeService.loadEquippedItems(userId);
      if (saved.isEmpty) return;

      for (final entry in saved.entries) {
        final uniqueKey = entry.value;

        // Find the matching wardrobe item
        final item = _allItems.where((i) => i.uniqueKey == uniqueKey).firstOrNull;
        if (item != null) {
          await _equipItem(item, saveToDb: false);
        }
      }
    } catch (e) {
      debugPrint('Failed to restore equipped items: $e');
    }
  }

  /// Equips a wardrobe item on the 3D model.
  Future<void> _equipItem(WardrobeItem item, {bool saveToDb = true}) async {
    final viewer = _viewerKey.currentState;
    if (viewer == null) {
      debugPrint('[Equip] Viewer is null, cannot equip ${item.uniqueKey}');
      return;
    }

    debugPrint('[Equip] ─── Equipping: ${item.uniqueKey} ───');
    debugPrint('[Equip] Name: ${item.name}, Type: ${item.type}, Slot: ${item.bodySlot}');
    debugPrint('[Equip] Model paths: ${item.modelPaths}');
    debugPrint('[Equip] User size: $_userSize');

    // If this body slot already has an equipped item, hide it
    final existingKey = _equippedItems[item.bodySlot];
    if (existingKey != null && existingKey != item.uniqueKey) {
      debugPrint('[Equip] Hiding existing item in slot ${item.bodySlot}: $existingKey');
      viewer.hideItem(existingKey);
    }

    // Load the item into the scene if not already loaded
    if (!_loadedItemKeys.contains(item.uniqueKey)) {
      final resolvedPath = item.getModelPathForSize(_userSize);
      debugPrint('[Equip] Resolved model path for size $_userSize: $resolvedPath');

      final modelUrl = await _wardrobeService.getItemModelUrl(item, _userSize);
      debugPrint('[Equip] Signed URL: ${modelUrl != null ? "${modelUrl.substring(0, 80)}..." : "NULL"}');

      if (modelUrl != null) {
        if (mounted) {
          setState(() {
            _currentlyLoadingItems.add(item.uniqueKey);
          });
        }
        viewer.loadItem(item.uniqueKey, modelUrl);
        _loadedItemKeys.add(item.uniqueKey);
        debugPrint('[Equip] loadItem called for ${item.uniqueKey}');
      } else {
        debugPrint('[Equip] ⚠️ No model URL resolved for ${item.uniqueKey}!');
      }
    } else {
      // Already loaded, just show it
      debugPrint('[Equip] Already loaded, showing ${item.uniqueKey}');
      viewer.showItem(item.uniqueKey);
    }

    setState(() {
      _equippedItems[item.bodySlot] = item.uniqueKey;
    });

    // Save to database
    if (saveToDb) {
      final userId = _supabase.auth.currentUser?.id;
      if (userId != null) {
        _wardrobeService.saveEquippedItems(userId, _equippedItems);
      }
    }
  }

  void _handleItemChanged(int index, CarouselItem carouselItem) {
    if (carouselItem.wardrobeItem != null) {
      _equipItem(carouselItem.wardrobeItem!);
    }
  }

  void _handleCategoryChanged(String? category) {
    setState(() {
      _selectedCategory = category;
    });
  }

  // ─── Recommendation Logic ─────────────────────────
  Future<void> _fetchRecommendation(String eventType) async {
    setState(() {
      _isRecommending = true;
      _recommendationError = null;
    });

    final notifier = ref.read(chatProvider.notifier);
    final response = await notifier.getFashionRecommendation(eventType: eventType);

    if (mounted) {
      setState(() {
        _isRecommending = false;
        if (response['success'] == true) {
          _recommendedFashionType = response['fashion_type'];
          _recommendationExplanation = response['explanation'];
        } else {
          _recommendationError = response['error'] ?? 'Failed to get recommendation.';
        }
      });
    }
  }

  Widget _buildRecommendationSection(ThemeData theme) {
    if (!_isRecommendationOpen) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      color: theme.colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'AI Outfit Recommendation',
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => _isRecommendationOpen = false),
              )
            ],
          ),
          if (_isRecommending)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_recommendedFashionType == null) ...[
            Text('What kind of event are you dressing for?', style: GoogleFonts.poppins(fontSize: 13)),
            const SizedBox(height: 12),
            _buildEventSelection(theme),
          ] else ...[
            Text(
              _recommendationExplanation ?? '',
              style: GoogleFonts.poppins(fontSize: 13, color: theme.colorScheme.onSurface.withValues(alpha: 0.8)),
            ),
            const SizedBox(height: 12),
            _buildRecommendedItems(theme),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => setState(() {
                  _recommendedFashionType = null;
                  _recommendationExplanation = null;
                }),
                icon: const Icon(Icons.refresh, size: 16),
                label: Text('Different Event', style: GoogleFonts.poppins(fontSize: 12)),
              ),
            )
          ],
          if (_recommendationError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _recommendationError!,
                style: GoogleFonts.poppins(color: theme.colorScheme.error, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEventSelection(ThemeData theme) {
    final events = ['party', 'wedding', 'funeral', 'casual', 'office', 'general'];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: events.map((e) => ActionChip(
        label: Text(
          e.toUpperCase(),
          style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500),
        ),
        backgroundColor: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        onPressed: () => _fetchRecommendation(e),
      )).toList(),
    );
  }

  Widget _buildRecommendedItems(ThemeData theme) {
    final recommended = _carouselItems.where((i) => i.wardrobeItem?.fashionType == _recommendedFashionType).toList();
    if (recommended.isEmpty) {
      return Text('No items found for style: $_recommendedFashionType', style: GoogleFonts.poppins());
    }
    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: recommended.length,
        itemBuilder: (ctx, i) {
          final item = recommended[i];
          final isEquipped = _equippedItems[item.bodySlot] == item.wardrobeItem?.uniqueKey;
          return GestureDetector(
            onTap: () => _handleItemChanged(i, item),
            child: Container(
              width: 100,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                border: isEquipped ? Border.all(color: theme.colorScheme.primary, width: 2) : null,
                borderRadius: BorderRadius.circular(12),
                color: theme.colorScheme.surfaceContainerHigh,
                image: item.thumbnailUrl != null
                    ? DecorationImage(
                        image: NetworkImage(item.thumbnailUrl!),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // If section shrinks the model view, a simple Scaffold + Column works well.
    // The Expanded 3D viewer will naturally shrink when _buildRecommendationSection has height.
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      floatingActionButton: !_isRecommendationOpen
          ? FloatingActionButton.extended(
              onPressed: () {
                setState(() {
                  _isRecommendationOpen = true;
                  // Reset if reopened to ask for another
                  _recommendedFashionType = null;
                  _recommendationExplanation = null;
                });
              },
              icon: const Icon(Icons.auto_awesome),
              label: const Text('AI Outfit'),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.startTop,
      body: SafeArea(
        child: Column(
          children: [
            // The collapsible section at top
            _buildRecommendationSection(theme),

            Expanded(
              child: Stack(
                children: [
                  // 3D Model Viewer (WebView + Three.js)
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator())
                  else
                    SizedBox(
                      height: double.infinity,
                      child: ThreeJSModelViewer(
                        key: _viewerKey,
                        backgroundColor: theme.colorScheme.onPrimary,
                        onBaseModelLoaded: () {
                          debugPrint('Base body model loaded successfully');
                          if (mounted) setState(() => _baseModelLoaded = true);
                        },
                        onItemLoaded: (itemId, success) {
                          debugPrint('Item $itemId loaded: $success');
                          if (mounted) setState(() => _currentlyLoadingItems.remove(itemId));
                        },
                      ),
                    ),

                  // The blur overlay!
                  if (!_isLoading && _isModelBusy)
                    Positioned.fill(
                      child: ClipRect(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 40.0, sigmaY: 40.0),
                          child: Container(
                            color: theme.colorScheme.surface.withOpacity(0.85),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircularProgressIndicator(
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _isInitializingWardrobe ? 'Getting dressed...' : 'Changing outfit...',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Bottom Carousel with Category Buttons
                  Positioned(
                    bottom: 10,
                    right: 0,
                    left: 0,
                    child: HomeClothesCarousel(
                      items: _carouselItems,
                      selectedCategory: _selectedCategory,
                      onItemChanged: _handleItemChanged,
                      onCategoryChanged: _handleCategoryChanged,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
