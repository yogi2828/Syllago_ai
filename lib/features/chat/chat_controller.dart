import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syllago_ai/core/services/ai_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

final chatControllerProvider = NotifierProvider<ChatController, List<ChatMessage>>(() {
  return ChatController();
});

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String? imagePath; // Local path to display in chat history
  final Uint8List? imageBytes; // Memory bytes for sending to API

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.imagePath,
    this.imageBytes,
  });

  Map<String, dynamic> toJson() => {
    'text': text,
    'isUser': isUser,
    'timestamp': timestamp.toIso8601String(),
    'imagePath': imagePath,
  };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    text: json['text'],
    isUser: json['isUser'],
    timestamp: DateTime.parse(json['timestamp']),
    imagePath: json['imagePath'],
  );
}

class ChatController extends Notifier<List<ChatMessage>> {
  String get _historyKey {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    return '${uid}_chat_history_v2';
  }
  bool isLoading = false;

  @override
  List<ChatMessage> build() {
    _loadHistory();
    return [];
  }

  Future<void> _loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyStr = prefs.getStringList(_historyKey);
      if (historyStr != null) {
        state = historyStr.map((item) => ChatMessage.fromJson(jsonDecode(item))).toList();
      }
    } catch (_) {
      // Fallback if load fails
    }
  }

  Future<void> _saveHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyStr = state.map((msg) => jsonEncode(msg.toJson())).toList();
      await prefs.setStringList(_historyKey, historyStr);
    } catch (_) {}
  }

  Future<void> clearHistory() async {
    state = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }

  Future<void> sendMessage(String text, {Uint8List? imageBytes, String? imagePath}) async {
    if (text.trim().isEmpty && imageBytes == null) return;

    // Add user message
    final userMessage = ChatMessage(
      text: text,
      isUser: true,
      timestamp: DateTime.now(),
      imageBytes: imageBytes,
      imagePath: imagePath,
    );
    state = [...state, userMessage];
    await _saveHistory();

    isLoading = true;
    ref.notifyListeners(); // Force loading spinner state update

    try {
      final aiService = ref.read(aiServiceProvider);
      if (!aiService.hasApiKey) {
        final missingKeyMessage = ChatMessage(
          text:
              'Gemini API key is not configured. Add `GEMINI_API_KEY` to your `.env` file and restart the app.',
          isUser: false,
          timestamp: DateTime.now(),
        );
        state = [...state, missingKeyMessage];
        await _saveHistory();
        return;
      }
      String? textResponse;

      if (imageBytes != null) {
        // Multimodal image query
        final model = aiService.visionModel;
        final promptText = text.isEmpty ? "Describe this image in detail." : text;
        final content = [
          Content.multi([
            TextPart(promptText),
            DataPart('image/jpeg', imageBytes),
          ])
        ];
        final response = await model.generateContent(content);
        textResponse = response.text;
      } else {
        // Text-only conversational query using historical context
        final model = aiService.model;

        // Build conversational context history manually
        final List<Content> chatHistory = state.map((msg) {
          final safeText = msg.text.trim().isEmpty ? '[Image]' : msg.text;
          if (msg.isUser) {
            return Content.text(safeText);
          } else {
            return Content.model([TextPart(safeText)]);
          }
        }).toList();

        final response = await model.generateContent(chatHistory);
        textResponse = response.text;
      }

      if (textResponse != null) {
        final botMessage = ChatMessage(text: textResponse, isUser: false, timestamp: DateTime.now());
        state = [...state, botMessage];
        await _saveHistory();
      }
    } catch (e) {
      final errorMessage = ChatMessage(text: 'Error: ${e.toString()}', isUser: false, timestamp: DateTime.now());
      state = [...state, errorMessage];
      await _saveHistory();
    } finally {
      isLoading = false;
      ref.notifyListeners();
    }
  }
}
