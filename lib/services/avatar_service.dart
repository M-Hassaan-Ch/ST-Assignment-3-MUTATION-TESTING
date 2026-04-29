import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart';

/// Service for generating a 3D avatar model via the FastAPI server.
///
/// Sends the user's face photo + body measurements to the DECA/Blender
/// pipeline and returns the public Supabase URL of the generated `.glb`.
class AvatarService {
  static const String _baseUrl =
      'https://malapportioned-catchier-maurice.ngrok-free.dev';

  /// Sends [image] + body data to the server and returns the public
  /// Supabase URL of the generated `.glb` model, or `null` on failure.
  ///
  /// The server typically takes 30–120 seconds to respond.
  static Future<String?> generateAvatar({
    required File image,
    required String userId,
    required String gender,
    required double bmi,
    required double height,
    required double weight,
    double? chest,
    double? waist,
  }) async {
    final uri = Uri.parse('$_baseUrl/api/v1/generate-avatar');

    final request = http.MultipartRequest('POST', uri);

    // Attach the image file
    request.files.add(
      await http.MultipartFile.fromPath('image', image.path),
    );

    // Attach form fields
    request.fields['user_id'] = userId;
    request.fields['gender'] = gender;
    request.fields['bmi'] = bmi.toString();
    request.fields['height'] = height.toString();
    request.fields['weight'] = weight.toString();
    if (chest != null) request.fields['chest'] = chest.toString();
    if (waist != null) request.fields['waist'] = waist.toString();

    debugPrint('[AvatarService] Sending request to $uri');
    debugPrint('[AvatarService] user_id=$userId, gender=$gender, bmi=$bmi, '
        'height=$height, weight=$weight, chest=$chest, waist=$waist');

    try {
      final streamedResponse = await request.send().timeout(
        const Duration(minutes: 20),
      );
      final response = await http.Response.fromStream(streamedResponse);

      debugPrint('[AvatarService] Response status: ${response.statusCode}');
      debugPrint('[AvatarService] Response headers: ${response.headers}');
      debugPrint('[AvatarService] Response body (raw): ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint('[AvatarService] Parsed response: $data');
        final modelUrl = data['model_url'] as String?;
        debugPrint('[AvatarService] model_url: $modelUrl');
        debugPrint('[AvatarService] success: ${data['success']}');
        debugPrint('[AvatarService] user_id: ${data['user_id']}');
        return modelUrl;
      } else {
        debugPrint(
            '[AvatarService] ERROR: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      debugPrint('[AvatarService] Exception: $e');
      return null;
    }
  }

  /// Checks if the model exists at the given public URL by performing
  /// a lightweight HEAD request.
  static Future<bool> checkModelExists(String url) async {
    try {
      // 1. Bypass CDN caching so we don't keep hitting old 404s
      final antiCacheUrl = '$url?t=${DateTime.now().millisecondsSinceEpoch}';
      
      // 2. Use GET with Range: bytes=0-0 to check existence without downloading the MBs of .glb
      final response = await http.get(
        Uri.parse(antiCacheUrl),
        headers: {'Range': 'bytes=0-0'},
      ).timeout(const Duration(seconds: 10));

      debugPrint('[AvatarService] checkModelExists status: ${response.statusCode}');
      
      // Supabase storage returns 200 (OK) or 206 (Partial Content) if the file exists
      return response.statusCode == 200 || response.statusCode == 206;
    } catch (e) {
      debugPrint('[AvatarService] checkModelExists exception: $e');
      return false;
    }
  }
}
