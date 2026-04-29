import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:groomu/models/wardrobe_item_model.dart';

/// Centralized service for fetching wardrobe items (clothes, shoes, hair)
/// and generating signed URLs for 3D models and thumbnails.
class WardrobeService {
  final _supabase = Supabase.instance.client;

  // Bucket names
  static const String _wardrobeBucket = 'Wardrobe';
  static const String _thumbnailBucket = 'Thumbnails';
  static const String _modelsBucket = 'Models';

  // Signed URL expiry (1 hour)
  static const int _urlExpiry = 3600;

  // ─── Fetch All Items ────────────────────────────────────────────────

  /// Fetches clothes, shoes, and hair from their respective tables
  /// and returns a unified list of [WardrobeItem]. Optionally filters by gender.
  Future<List<WardrobeItem>> fetchAllWardrobeItems({String? gender}) async {
    final results = await Future.wait([
      fetchClothes(gender: gender),
      fetchShoes(gender: gender),
      fetchHair(gender: gender),
    ]);
    return [...results[0], ...results[1], ...results[2]];
  }

  /// Fetches all clothes from the `Clothes` table.
  Future<List<WardrobeItem>> fetchClothes({String? gender}) async {
    try {
      var query = _supabase.from('Clothes').select();
      if (gender != null && gender.isNotEmpty) {
        query = query.inFilter('gender', [gender, 'uni_sex']);
      }
      final response = await query;
      final rows = List<Map<String, dynamic>>.from(response);
      return rows.map((r) {
        try {
          return WardrobeItem.fromClothesRow(r);
        } catch (e) {
          debugPrint('Error parsing clothes row: $r, error: $e');
          return null;
        }
      }).whereType<WardrobeItem>().toList();
    } catch (e) {
      debugPrint('Error fetching clothes: $e');
      return [];
    }
  }

  /// Fetches all shoes from the `Shoes` table.
  Future<List<WardrobeItem>> fetchShoes({String? gender}) async {
    try {
      var query = _supabase.from('Shoes').select();
      if (gender != null && gender.isNotEmpty) {
        query = query.inFilter('gender', [gender, 'uni_sex']);
      }
      final response = await query;
      final rows = List<Map<String, dynamic>>.from(response);
      return rows.map((r) {
        try {
          return WardrobeItem.fromShoesRow(r);
        } catch (e) {
          debugPrint('Error parsing shoes row: $r, error: $e');
          return null;
        }
      }).whereType<WardrobeItem>().toList();
    } catch (e) {
      debugPrint('Error fetching shoes: $e');
      return [];
    }
  }

  /// Fetches all hair styles from the `Hair` table.
  Future<List<WardrobeItem>> fetchHair({String? gender}) async {
    try {
      var query = _supabase.from('Hair').select();
      if (gender != null && gender.isNotEmpty) {
        query = query.inFilter('gender', [gender, 'uni_sex']);
      }
      final response = await query;
      final rows = List<Map<String, dynamic>>.from(response);
      return rows.map((r) {
        try {
          return WardrobeItem.fromHairRow(r);
        } catch (e) {
          debugPrint('Error parsing hair row: $r, error: $e');
          return null;
        }
      }).whereType<WardrobeItem>().toList();
    } catch (e) {
      debugPrint('Error fetching hair: $e');
      return [];
    }
  }

  // ─── Signed URL Generation ──────────────────────────────────────────

  /// Gets a signed URL for a 3D model file in the Wardrobe bucket.
  /// [path] is the relative path inside the bucket, e.g. "clothes/male/hoodie_M.glb"
  Future<String?> getModelSignedUrl(String path) async {
    try {
      return await _supabase.storage
          .from(_wardrobeBucket)
          .createSignedUrl(path, _urlExpiry);
    } catch (e) {
      debugPrint('Error creating model signed URL for $path: $e');
      return null;
    }
  }

  /// Gets a signed URL for a thumbnail in the Thumbnails bucket.
  /// Returns null if path is null or on error.
  Future<String?> getThumbnailSignedUrl(String? path) async {
    if (path == null || path.isEmpty) return null;
    try {
      return await _supabase.storage
          .from(_thumbnailBucket)
          .createSignedUrl(path, _urlExpiry);
    } catch (e) {
      debugPrint('Error creating thumbnail signed URL for $path: $e');
      return null;
    }
  }

  /// Gets a signed URL for the user's base body model from the Models bucket.
  Future<String?> getBodyModelSignedUrl(String? modelPath) async {
    if (modelPath == null || modelPath.isEmpty) return null;
    try {
      return await _supabase.storage
          .from(_modelsBucket)
          .createSignedUrl(modelPath, _urlExpiry);
    } catch (e) {
      debugPrint('Error creating body model signed URL for $modelPath: $e');
      return null;
    }
  }

  /// Resolves the correct model signed URL for a wardrobe item given the user's size.
  /// Hair items use the "default" key automatically.
  Future<String?> getItemModelUrl(WardrobeItem item, String userSize) async {
    final path = item.getModelPathForSize(userSize);
    if (path == null || path.isEmpty) return null;
    return getModelSignedUrl(path);
  }

  // ─── Equipped Items Persistence ─────────────────────────────────────

  /// Saves the user's currently equipped items to their profile.
  /// [equippedItems] maps bodySlot → WardrobeItem.uniqueKey
  Future<void> saveEquippedItems(
    String userId,
    Map<String, String> equippedItems,
  ) async {
    try {
      await _supabase
          .from('Profiles')
          .update({'equipped_items': equippedItems})
          .eq('id', userId);
    } catch (e) {
      debugPrint('Error saving equipped items: $e');
    }
  }

  /// Loads the user's previously equipped items from their profile.
  /// Returns a map of bodySlot → WardrobeItem.uniqueKey.
  Future<Map<String, String>> loadEquippedItems(String userId) async {
    try {
      final response = await _supabase
          .from('Profiles')
          .select('equipped_items')
          .eq('id', userId)
          .single();
      final raw = response['equipped_items'];
      if (raw is Map) {
        return raw.map((k, v) => MapEntry(k.toString(), v.toString()));
      }
      return {};
    } catch (e) {
      debugPrint('Error loading equipped items: $e');
      return {};
    }
  }
}
