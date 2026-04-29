import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groomu/providers/user_provider.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

// ─────────────────────────────────────────────────────────────
// API Key — replace with your real key
// ─────────────────────────────────────────────────────────────
final String _geminiApiKey = dotenv.env['GEMINI_API_KEY'] ?? 'YOUR_GEMINI_API_KEY';
const String _backendBaseUrl = 'https://malapportioned-catchier-maurice.ngrok-free.dev';

enum ChatMode { workoutDiet, fashion }

/// Builds the Workout & Diet system prompt, injecting the user's
/// real body measurements so every answer is personalised.
String buildWorkoutDietPrompt(UserProfile? profile) {
  final measurements = profile != null
      ? '''
Here is the user's profile data — use this to personalise every answer:
- Name: ${profile.userName ?? 'Unknown'}
- Gender: ${profile.gender ?? 'Unknown'}
- Age: ${profile.age ?? 'Unknown'}
- Height: ${profile.height != null ? '${profile.height} cm' : 'Unknown'}
- Weight: ${profile.weight != null ? '${profile.weight} kg' : 'Unknown'}
- BMI: ${profile.bmi != null ? profile.bmi!.toStringAsFixed(1) : 'Unknown'}
- Chest: ${profile.chest != null ? '${profile.chest} cm' : 'Unknown'}
- Waist: ${profile.waist != null ? '${profile.waist} cm' : 'Unknown'}
- Hips: ${profile.hips != null ? '${profile.hips} cm' : 'Unknown'}
- Shoulders: ${profile.shoulders != null ? '${profile.shoulders} cm' : 'Unknown'}
'''
      : 'No user profile data is available yet.\n';

  return '''
You are GroomU's personal Workout & Diet AI assistant.

$measurements

RULES:
1. You ONLY answer questions related to workout routines, exercise form, diet plans, nutrition, meal prep, calorie tracking, supplements, and general fitness.
2. Always tailor your recommendations to the user's body measurements, BMI, age, and gender shown above.
3. If the user asks about anything NOT related to fitness, exercise, or nutrition, politely decline with:
   "I'm your Workout & Diet assistant — I can only help with fitness and nutrition questions. Try switching to Fashion mode for style advice!"
4. Be encouraging, supportive, and evidence-based.
5. When suggesting workout routines, consider the user's BMI and body type.
6. When suggesting diet plans, factor in the user's weight goals implied by their BMI.
7. Use metric units (kg, cm) matching the user's profile data.
8. Keep answers concise but thorough. Use bullet points and structure for readability.
''';
}

String buildFashionPrompt(UserProfile? profile) {
  final bodyInfo = profile != null
      ? '''
Here is the user's body profile for personalised fashion advice:
- Gender: ${profile.gender ?? 'Unknown'}
- Height: ${profile.height != null ? '${profile.height} cm' : 'Unknown'}
- Weight: ${profile.weight != null ? '${profile.weight} kg' : 'Unknown'}
- Chest: ${profile.chest != null ? '${profile.chest} cm' : 'Unknown'}
- Waist: ${profile.waist != null ? '${profile.waist} cm' : 'Unknown'}
- Hips: ${profile.hips != null ? '${profile.hips} cm' : 'Unknown'}
- Shoulders: ${profile.shoulders != null ? '${profile.shoulders} cm' : 'Unknown'}
'''
      : 'No user profile data is available yet.\n';

  return '''
You are GroomU's personal Fashion AI assistant.

$bodyInfo

RETRIEVED FASHION KNOWLEDGE (from RAG database):
{{RAG_CONTEXT}}

RULES:
1. You ONLY answer questions related to fashion, style, clothing, outfits, accessories, grooming, and personal appearance.
2. Use the user's body measurements above to give size-appropriate and body-type-appropriate fashion advice.
3. When RAG context is provided above, prioritise that information in your answers and reference it naturally.
4. If no RAG context is available, use your general fashion knowledge but mention that more specific advice will be available as the fashion database grows.
5. If the user asks about anything NOT related to fashion or style, politely decline with:
   "I'm your Fashion assistant — I can only help with style and fashion questions. Try switching to Workout & Diet mode for fitness advice!"
6. Be stylish, trendy, and confident in your recommendations.
7. Consider current fashion trends, seasonal appropriateness, and the user's body type.
8. Keep answers concise but actionable. Suggest specific clothing items, colors, and styles.
''';
}


class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}


class ChatState {
  final List<ChatMessage> messages;
  final bool isLoading;
  final ChatMode mode;

  const ChatState({
    this.messages = const [],
    this.isLoading = false,
    this.mode = ChatMode.workoutDiet,
  });

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isLoading,
    ChatMode? mode,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      mode: mode ?? this.mode,
    );
  }
}


class ChatNotifier extends Notifier<ChatState> {
  @override
  ChatState build() {
    return const ChatState();
  }

  /// Switch between Workout/Diet and Fashion modes.
  /// Clears chat history for visual reset.
  void switchMode(ChatMode newMode) {
    if (newMode == state.mode) return;
    state = ChatState(mode: newMode);
  }

  /// Send a user message and get an AI response.
  Future<void> sendMessage(String userMessage) async {
    if (userMessage.trim().isEmpty) return;

    // Add user message
    final updatedMessages = [
      ...state.messages,
      ChatMessage(text: userMessage, isUser: true),
    ];
    state = state.copyWith(messages: updatedMessages, isLoading: true);

    if (state.mode == ChatMode.fashion) {
      await _sendFashionMessage(userMessage);
      return;
    }

    try {
      await _sendWorkoutMessage(userMessage);
    } catch (e) {
      state = state.copyWith(
        messages: [
          ...state.messages,
          ChatMessage(text: 'Oops! Something went wrong: $e', isUser: false),
        ],
        isLoading: false,
      );
    }
  }

  Future<void> _sendWorkoutMessage(String userMessage) async {
    final profile = ref.read(userProfileProvider).value;
    final systemPrompt = buildWorkoutDietPrompt(profile);

    // Build the messages array. Gemma-7b on NIM does not support the "system" role.
    // We prepend the system prompt to the very first user message instead.
    final apiMessages = <Map<String, String>>[];
    bool isFirstUserMessage = true;
    
    for (final msg in state.messages) {
      if (msg.isUser && isFirstUserMessage) {
        apiMessages.add({
          'role': 'user',
          'content': 'System Instructions:\n$systemPrompt\n\nUser Query:\n${msg.text}'
        });
        isFirstUserMessage = false;
      } else {
        apiMessages.add({
          'role': msg.isUser ? 'user' : 'assistant',
          'content': msg.text
        });
      }
    }

    final url = Uri.parse('https://integrate.api.nvidia.com/v1/chat/completions');
    final response = await http.post(
      url,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_geminiApiKey',
      },
      body: jsonEncode({
        "model": "google/gemma-7b",
        "messages": apiMessages,
        "max_tokens": 1024,
        "stream": false,
        "temperature": 0.3,
        "top_p": 1,
        "frequency_penalty": 0,
        "presence_penalty": 0,
        "seed": 0
      }),
    );

    String aiText = 'Sorry, could not connect to NIM.';
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      aiText = data['choices']?[0]?['message']?['content'] ?? 'Invalid format.';
    } else {
      aiText = 'NIM Error: ${response.statusCode} - ${response.body}';
    }

    state = state.copyWith(
      messages: [
        ...state.messages,
        ChatMessage(text: aiText, isUser: false),
      ],
      isLoading: false,
    );
  }


  Future<void> _sendFashionMessage(String userMessage) async {
    try {
      final url = Uri.parse('$_backendBaseUrl/api/v1/chat/ask');
      debugPrint('[GeminiService] Sending fashion question to: $url');
      debugPrint('[GeminiService] Question: $userMessage');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'question': userMessage}),
      );

      debugPrint('[GeminiService] Ask Response Status: ${response.statusCode}');
      debugPrint('[GeminiService] Ask Response Body: ${response.body}');

      String aiText = 'Sorry, the fashion server could not be reached.';
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['answer'] != null) {
          aiText = data['answer'];
        } else {
          aiText = 'Error generating response: ${response.body}';
        }
      } else {
        aiText = 'Server Error: ${response.statusCode} - ${response.body}';
      }

      state = state.copyWith(
        messages: [
          ...state.messages,
          ChatMessage(text: aiText, isUser: false),
        ],
        isLoading: false,
      );
    } catch (e) {
       state = state.copyWith(
        messages: [
          ...state.messages,
          ChatMessage(
            text: 'Network Error: $e',
            isUser: false,
          ),
        ],
        isLoading: false,
      );
    }
  }

  /// Get clothing recommendation from FastAPI server
  Future<Map<String, dynamic>> getFashionRecommendation({
    required String eventType,
  }) async {
    final profile = ref.read(userProfileProvider).value;
    if (profile == null) {
      return {'success': false, 'error': 'Profile not loaded'};
    }

    final url = Uri.parse('$_backendBaseUrl/api/v1/chat/recommend');
    
    try {
      final requestBody = {
        'skin_color': 'Unknown', 
        'height': profile.height ?? 170.0,
        'weight': profile.weight ?? 70.0,
        'bmi': profile.bmi ?? 22.0,
        'location': profile.area ?? 'Unknown',
        'event_type': eventType,
        'gender': profile.gender ?? 'male',
      };
      
      debugPrint('[GeminiService] Sending recommendation request to: $url');
      debugPrint('[GeminiService] Request Body: $requestBody');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      debugPrint('[GeminiService] Recommend Response Status: ${response.statusCode}');
      debugPrint('[GeminiService] Recommend Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data; 
      } else {
        return {'success': false, 'error': 'Server error ${response.statusCode}'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Network Error: $e'};
    }
  }
}

final chatProvider = NotifierProvider<ChatNotifier, ChatState>(() {
  return ChatNotifier();
});
