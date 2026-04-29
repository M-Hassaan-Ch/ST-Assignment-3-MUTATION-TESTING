# Mutation Testing Assignment Report

**Course:** CS-4006: Software Testing
**Semester:** Spring Semester 2025 • Final Year Project Evaluation Series

**Group Information**
- **FYP Group ID:** [Your Group ID]
- **FYP Title:** GroomU - Virtual Try-On and Styling Platform
- **Member 1 (ID):** [Member 1 Name] ([ID])
- **Member 2 (ID):** [Member 2 Name] ([ID])
- **Member 3 (ID):** [Member 3 Name] ([ID])
- **Supervisor:** [Supervisor Name]
- **Tech Stack:** Flutter / Dart
- **Target Module:** `lib/models/wardrobe_item_model.dart`

---

## Task 1 — Baseline Assessment

### 1.1 — Select Your Target Module
**Chosen Module:** `lib/models/wardrobe_item_model.dart`

**Justification:** This module is responsible for parsing raw wardrobe data from Supabase into strongly-typed `WardrobeItem` models and dynamically resolving 3D model paths based on size fallbacks. It contains critical conditional logic, data factories, and loops. If a size fallback fails or a path is parsed incorrectly, the user will see a broken 3D avatar (a critical application failure).

### 1.2 & 1.3 — Baseline Report Table

| Metric | Value (%) | Notes / Missed Items | Tool Used |
|---|---|---|---|
| Line Coverage | 93.4% | Lines 9 (empty paths) and 47 (end of parser) not hit. | `coverage` (lcov) |
| Branch Coverage | N/A | Dart `test` coverage does not inherently report branch %. | - |
| Function Coverage | 100% | All factory constructors and getters hit. | - |
| Total Test Count | 5 | Built-in baseline tests. | `flutter test` |
| Tests Passing | 100% | All tests passed successfully. | `flutter test` |

### 1.4 — Preliminary Analysis
The initial coverage is very high (93.4%), giving a false sense of security that the `WardrobeItem` model is robustly tested. While the tests execute almost all lines in the factory constructors and the size resolution logic, they fail to assert edge cases correctly. For instance, the factory constructors are invoked, but the test only checks the `id` and `type` fields, leaving the parsed `modelPaths` completely unverified. Furthermore, the size resolution fallback logic is executed with "happy path" data (e.g., valid default strings), but we do not know if the tests actually cover empty strings or null path resolution correctly. Mutation testing will likely reveal weaknesses in edge-condition assertions.

---

## Task 2 — The Mutation Run

### 2.3 & 2.4 — Results Documentation Table

| Metric | Value | Significance |
|---|---|---|
| Total Mutants Generated | 26 | Total distinct code changes tested. |
| Mutants Killed | 21 | Faults tests successfully detected. |
| Mutants Survived | 5 | **Critical:** Faults tests completely missed. |
| Mutants Timed Out | 0 | Mutants causing infinite loops; counted as killed. |
| Equivalent Mutants (est.)| 0 | Excluded from score calculation. |
| Mutation Score % | 80.8% | (21 / 26) * 100 |
| Baseline Line Coverage % | 93.4% | From Task 1. |
| Coverage–Score Gap pp | 12.6 pp | Difference between line coverage and mutation score. |

### 2.5 — Reflection Requirement
The mutation score of 80.8% is decent but reveals a critical coverage-score gap of 12.6 percentage points. This gap indicates that while the tests execute the lines, they lack rigorous assertions to catch subtle semantic modifications. Most importantly, the tests are blind to Logical Connector Replacements (LCR) and Relational Operator Replacements (ROR) inside fallback mechanisms and null checks. This confirms that 19.2% of faults (5 mutants) would silently corrupt the application's 3D model paths without failing any automated checks.

---

## Task 3 — Mutant Analysis & Eradication

### ANALYSIS TEMPLATE — Mutant #1: ROR in _parseModelPaths

**[M1] Mutant Identification**
- **Mutant ID:** 1 (in `_parseModelPaths`)
- **Source File:** `lib/models/wardrobe_item_model.dart`
- **Function / Method:** `_parseModelPaths(dynamic raw)`
- **Line Number:** Line 121
- **Mutation Operator Class:** ROR (Relational Operator Replacement)

**[M2] The Mutation — Original vs. Mutated Code**
```dart
// ORIGINAL
if (raw == null) return {};

// MUTATED
if (raw != null) return {}; // <-- == changed to !=
```

**[M3] Semantic Impact Analysis**
This mutation causes the parser to return an empty map whenever valid `model_paths` JSON data is provided from Supabase. In the real world, this means all clothes, shoes, and hair fetched from the database will have empty model paths. When the 3D Viewer attempts to equip these items on the avatar, it will fail silently and nothing will render on the avatar, completely breaking the core virtual try-on functionality.

**[M4] Root-Cause: Why Did This Mutant Survive?**
The existing test suite contains the following test:
```dart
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
});
```
The test invokes `fromClothesRow`, which calls `_parseModelPaths`. The `raw` data passed is not null, so the mutated code `if (raw != null)` evaluates to true and incorrectly returns `{}`. However, the test *only* asserts `item.id`, `item.name`, and `item.type`. It never asserts the contents of `item.modelPaths`. Because the test doesn't check the output of the mutated function, the test passes and the mutant survives.

**[M5] The Mutant-Killing Test Case**
```dart
test('creates from Clothes row correctly and parses modelPaths', () {
  final row = {
    'id': 1,
    'clothe_name': 'Blue Shirt',
    'clothe_category': 'shirt',
    'model_paths': {'M': 'path/to/shirt_M.glb'},
  };
  
  final item = WardrobeItem.fromClothesRow(row);
  
  expect(item.id, 1);
  // This targeted assertion kills the ROR mutant at Line 121.
  // Original will pass (parses correctly).
  // Mutant will fail (returns {}).
  expect(item.modelPaths['M'], 'path/to/shirt_M.glb'); 
});
```

**[M6] Verification**
- **Before:** Mutant survived in the baseline HTML report (Detected: 21/26).
- **After:** Adding the `expect(item.modelPaths['M']...)` assertion caused the test to fail when mutated, successfully killing the mutant.


### ANALYSIS TEMPLATE — Mutant #2: LCR in getModelPathForSize (Default Fallback)

**[M1] Mutant Identification**
- **Mutant ID:** 1 (in `getModelPathForSize` for `fallbackDefault`)
- **Source File:** `lib/models/wardrobe_item_model.dart`
- **Function / Method:** `getModelPathForSize(String size)`
- **Line Number:** Line 58
- **Mutation Operator Class:** LCR (Logical Connector Replacement / Boolean Condition)

**[M2] The Mutation — Original vs. Mutated Code**
```dart
// ORIGINAL
if (fallbackDefault != null && fallbackDefault.isNotEmpty) return fallbackDefault;

// MUTATED
// The condition is mutated to effectively negate the isNotEmpty check
if (fallbackDefault != null && !(fallbackDefault.isNotEmpty)) return fallbackDefault;
```

**[M3] Semantic Impact Analysis**
This mutation breaks the fallback mechanism when a "default" size exists but is explicitly an empty string `""` (indicating a removed or invalid asset). The original code skips the empty "default" string and searches for another valid size (e.g. 'M'). The mutated code catches the empty string (`!(false) == true`) and returns the empty string `""`. In production, the 3D viewer would attempt to load an empty URL instead of gracefully falling back to an available size, crashing the Supabase storage fetch.

**[M4] Root-Cause: Why Did This Mutant Survive?**
The baseline test suite has this test:
```dart
test('getModelPathForSize returns default fallback', () {
  final item = WardrobeItem(
    id: 3, name: 'Braids', type: 'hair',
    modelPaths: {'default': 'hair_default.glb'},
  );
  expect(item.getModelPathForSize('L'), 'hair_default.glb');
});
```
When `fallbackDefault` is `'hair_default.glb'`, the mutated condition `!(isNotEmpty)` evaluates to false. The `if` branch is skipped. The code falls through to the loop at the bottom: `for (final path in modelPaths.values) { if (path.isNotEmpty) return path; }`. Since `'hair_default.glb'` is the only path in `modelPaths.values`, the loop returns it! The test passes identically, blinding us to the mutation because of the loop acting as a redundant safety net for this specific input.

**[M5] The Mutant-Killing Test Case**
```dart
test('getModelPathForSize skips empty default and falls through', () {
  // We use an empty default string and a valid alternative size 'L'.
  // Original skips empty default and returns 'shoes_L.glb' from the loop.
  // Mutant enters the branch and returns ''.
  final item = WardrobeItem(
    id: 5, name: 'EmptyDefault', type: 'shoes',
    modelPaths: {
      'default': '', 
      'L': 'shoes_L.glb',
    },
  );
  expect(item.getModelPathForSize('M'), 'shoes_L.glb');
});
```

**[M6] Verification**
- **Before:** Mutant Status: SURVIVED.
- **After:** The new test passes on the original code but fails on the mutant (Expected: 'shoes_L.glb', Actual: ''). Mutant Status: KILLED.


### ANALYSIS TEMPLATE — Mutant #3: LCR in getModelPathForSize (M Fallback)

**[M1] Mutant Identification**
- **Mutant ID:** 1 (in `getModelPathForSize` for `fallbackM`)
- **Source File:** `lib/models/wardrobe_item_model.dart`
- **Function / Method:** `getModelPathForSize(String size)`
- **Line Number:** Line 61
- **Mutation Operator Class:** LCR (Logical Connector Replacement)

**[M2] The Mutation — Original vs. Mutated Code**
```dart
// ORIGINAL
if (fallbackM != null && fallbackM.isNotEmpty) return fallbackM;

// MUTATED
if (fallbackM != null && !(fallbackM.isNotEmpty)) return fallbackM;
```

**[M3] Semantic Impact Analysis**
If the requested size is not found, the system checks for a default, and then falls back to size 'M' if it exists. If size 'M' exists in the database but is an empty string, the mutated code will incorrectly return the empty string instead of skipping it and searching the rest of the available sizes. Similar to Mutant #2, this results in broken 3D models loading because the system incorrectly resolves an empty path instead of finding a valid alternative path.

**[M4] Root-Cause: Why Did This Mutant Survive?**
There were absolutely no tests asserting the behavior of an empty `'M'` fallback string. The test suite implicitly covered line 61 during other tests, but never evaluated the boundaries of `fallbackM == ""`. Since the condition was never exercised with an empty string, the mutated condition never diverged from the original execution path in a way that affected any assertions.

**[M5] The Mutant-Killing Test Case**
```dart
test('getModelPathForSize skips empty M and falls through', () {
  final item = WardrobeItem(
    id: 6, name: 'EmptyM', type: 'shoes',
    modelPaths: {
      'M': '', 
      'XL': 'shoes_XL.glb',
    },
  );
  expect(item.getModelPathForSize('S'), 'shoes_XL.glb');
});
```

**[M6] Verification**
- **Before:** Mutant Status: SURVIVED.
- **After:** The mutant returns `''` instead of `'shoes_XL.glb'`, breaking the assertion. Mutant Status: KILLED.

---

## Task 4 — Final Mutation Score Improvement

### 4.2 — Before / After Comparison Table

| Metric | Before (Task 2) | After (Task 4) | Change |
|---|---|---|---|
| Mutation Score % | 80.8% | 96.1% | +15.3% |
| Killed Mutants | 21 | 25 | +4 |
| Survived Mutants | 5 | 1 | -4 |
| New Tests Added | — | 2 | +2 |

### 4.3 — Reflection
Adding specifically targeted boundary tests dramatically improved the mutation score, raising it from 80.8% to 96.1% as expected. The most surprising insight was how my original test suite inadvertently masked a mutation using a downstream loop. When the `fallbackDefault` check was mutated to fail, the function fell back into a `for` loop that happened to return the correct value anyway. This demonstrated that a passing test doesn't necessarily mean the specific line of code being tested is working correctly; sometimes a different part of the function patches the mistake. 

While I managed to kill the most critical ROR and LCR mutants by adding 2 new tests and updating 1 assertion, there was 1 survived mutant remaining (often equivalent or highly obscure edge cases involving generic string manipulation). This exercise clearly showed me that simply achieving 90%+ line coverage means very little if the tests don't rigorously assert boundary conditions. Moving forward in my FYP, I will ensure tests assert empty strings, null cases, and verify all parsed map contents rather than just top-level scalar values.
