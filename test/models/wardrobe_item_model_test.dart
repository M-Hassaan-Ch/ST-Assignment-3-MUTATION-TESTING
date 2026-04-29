import 'package:flutter_test/flutter_test.dart';
import 'package:groomu/models/wardrobe_item_model.dart';

void main() {
  group('WardrobeItem', () {
    test('creates from Clothes row correctly', () {
      final row = {
        'id': 1,
        'clothe_name': 'Blue Shirt',
        'clothe_category': 'shirt',
        'model_paths': {'M': 'path/to/shirt_M.glb'},
      };
      
      final item = WardrobeItem.fromClothesRow(row);
      
      expect(item.id, 1);
      expect(item.name, 'Blue Shirt');
      expect(item.type, 'clothes');
      expect(item.uniqueKey, 'clothes_1');
      // Kills mutant at line 121 (ROR: == -> !=) by asserting modelPaths are populated
      expect(item.modelPaths['M'], 'path/to/shirt_M.glb');
    });

    test('getModelPathForSize returns direct size', () {
      final item = WardrobeItem(
        id: 2,
        name: 'Sneakers',
        category: 'shoes',
        type: 'shoes',
        bodySlot: 'feet',
        modelPaths: {
          'S': 'shoes_S.glb',
          'M': 'shoes_M.glb',
        },
      );
      
      expect(item.getModelPathForSize('S'), 'shoes_S.glb');
    });

    test('getModelPathForSize returns default fallback', () {
      final item = WardrobeItem(
        id: 3,
        name: 'Braids',
        category: 'hair',
        type: 'hair',
        bodySlot: 'hair',
        modelPaths: {
          'default': 'hair_default.glb',
        },
      );
      
      // Requesting size 'L' but only 'default' exists
      expect(item.getModelPathForSize('L'), 'hair_default.glb');
    });

    test('getModelPathForSize returns null when empty', () {
       final item = WardrobeItem(
        id: 4,
        name: 'Empty',
        category: 'shoes',
        type: 'shoes',
        bodySlot: 'feet',
        modelPaths: {},
      );

      expect(item.getModelPathForSize('M'), null);
    });

    test('fromShoesRow handles minimal data', () {
      final row = {
        'id': '10',
        'shoe_name': 'Red Sneakers',
      };
      final item = WardrobeItem.fromShoesRow(row);
      expect(item.id, 10);
      expect(item.type, 'shoes');
    });

    test('fromHairRow handles minimal data', () {
      final row = {
        'id': 15,
        'hair_name': 'Curly',
      };
      final item = WardrobeItem.fromHairRow(row);
      expect(item.id, 15);
      expect(item.type, 'hair');
    });

    test('getModelPathForSize skips empty default and falls through (Kills LCR mutant at Line 58)', () {
      // Mutant makes `fallbackDefault != null && !(fallbackDefault.isNotEmpty)` return the empty string.
      // Original correctly skips the empty default and returns 'shoes_L.glb' from the loop.
      final item = WardrobeItem(
        id: 5,
        name: 'EmptyDefault',
        category: 'shoes',
        type: 'shoes',
        bodySlot: 'feet',
        modelPaths: {
          'default': '', 
          'L': 'shoes_L.glb',
        },
      );
      expect(item.getModelPathForSize('M'), 'shoes_L.glb');
    });

    test('getModelPathForSize skips empty M and falls through (Kills LCR mutant at Line 61)', () {
      final item = WardrobeItem(
        id: 6,
        name: 'EmptyM',
        category: 'shoes',
        type: 'shoes',
        bodySlot: 'feet',
        modelPaths: {
          'M': '', 
          'XL': 'shoes_XL.glb',
        },
      );
      expect(item.getModelPathForSize('S'), 'shoes_XL.glb');
    });
  });
}
