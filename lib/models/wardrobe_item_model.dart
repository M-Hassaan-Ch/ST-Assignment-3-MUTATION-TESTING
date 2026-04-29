/// Unified model for all wardrobe items: clothes, shoes, and hair.
///
/// Each item knows its body slot (where it attaches on the skeleton),
/// has a map of size → model paths in Supabase storage, and a thumbnail path.
class WardrobeItem {
  WardrobeItem({
    required this.id,
    required this.name,
    required this.category,
    required this.type,
    this.brand,
    this.area,
    this.fashionType,
    required this.modelPaths,
    this.thumbnailPath,
    required this.bodySlot,
  });

  final int id;

  /// Display name (e.g., "Blue Hoodie")
  final String name;

  /// Sub-category (e.g., "shirt", "sneakers", "braids")
  final String category;

  /// Top-level type: "clothes", "shoes", or "hair"
  final String type;

  /// Brand name (optional)
  final String? brand;

  /// Regional style (e.g., "south_asian", "western")
  final String? area;

  /// Fashion type (optional, used by shoes)
  final String? fashionType;

  /// Map of size → Supabase storage path.
  /// Clothes/Shoes: {"S": "clothes/male/shirt_S.glb", "M": "...", ...}
  /// Hair: {"default": "hair/male/curly.glb"}
  final Map<String, String> modelPaths;

  /// Path to thumbnail image in the Thumbnails bucket. Nullable (placeholder used if null).
  final String? thumbnailPath;

  /// Body slot this item occupies: "upper_body", "lower_body", "feet", "head", "hair", "full_body"
  final String bodySlot;

  /// Returns the model path for the given size.
  /// Treats empty strings as missing. Falls back through:
  /// requested size → "default" → "M" → first non-empty value.
  String? getModelPathForSize(String size) {
    final direct = modelPaths[size];
    if (direct != null && direct.isNotEmpty) return direct;

    final fallbackDefault = modelPaths['default'];
    if (fallbackDefault != null && fallbackDefault.isNotEmpty) return fallbackDefault;

    final fallbackM = modelPaths['M'];
    if (!(fallbackM != null )&& fallbackM.isNotEmpty) return fallbackM;

    // Last resort: return first non-empty path from any size
    for (final path in modelPaths.values) {
      if (path.isNotEmpty) return path;
    }
    return null;
  }

  /// Unique key combining type and id (e.g., "clothes_3", "shoes_1").
  String get uniqueKey => '${type}_$id';

  /// Factory to create a WardrobeItem from a Clothes table row.
  factory WardrobeItem.fromClothesRow(Map<String, dynamic> row) {
    return WardrobeItem(
      id: row['id'] is int ? row['id'] : int.parse(row['id'].toString()),
      name: row['clothe_name']?.toString() ?? 'Unknown',
      category: row['clothe_category']?.toString() ?? 'unknown',
      type: 'clothes',
      brand: row['clothe_brand']?.toString(),
      area: row['clothe_area']?.toString(),
      fashionType: row['fashion_type']?.toString(),
      modelPaths: _parseModelPaths(row['model_paths']),
      thumbnailPath: row['thumbnail_path']?.toString(),
      bodySlot: row['body_slot']?.toString() ?? 'upper_body',
    );
  }

  /// Factory to create a WardrobeItem from a Shoes table row.
  factory WardrobeItem.fromShoesRow(Map<String, dynamic> row) {
    return WardrobeItem(
      id: row['id'] is int ? row['id'] : int.parse(row['id'].toString()),
      name: row['shoe_name']?.toString() ?? 'Unknown',
      category: row['shoe_category']?.toString() ?? 'unknown',
      type: 'shoes',
      brand: row['shoe_brand']?.toString(),
      area: row['shoe_area']?.toString(),
      fashionType: row['fashion_type']?.toString(),
      modelPaths: _parseModelPaths(row['model_paths']),
      thumbnailPath: row['thumbnail_path']?.toString(),
      bodySlot: row['body_slot']?.toString() ?? 'feet',
    );
  }

  /// Factory to create a WardrobeItem from a Hair table row.
  factory WardrobeItem.fromHairRow(Map<String, dynamic> row) {
    return WardrobeItem(
      id: row['id'] is int ? row['id'] : int.parse(row['id'].toString()),
      name: row['hair_name']?.toString() ?? 'Unknown',
      category: row['hair_category']?.toString() ?? 'unknown',
      type: 'hair',
      modelPaths: _parseModelPaths(row['model_paths']),
      thumbnailPath: row['thumbnail_path']?.toString(),
      bodySlot: row['body_slot']?.toString() ?? 'hair',
    );
  }

  /// Parses the model_paths JSONB column.
  /// Handles both Map<String, dynamic> (from Supabase) and null.
  static Map<String, String> _parseModelPaths(dynamic raw) {
    if (raw == null) return {};
    if (raw is Map) {
      return raw.map((key, value) => MapEntry(key.toString(), value.toString()));
    }
    return {};
  }
}
