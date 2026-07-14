import 'package:flutter/material.dart';
import '../models/chat_message.dart';
import '../services/ai_service.dart';

class AIProvider with ChangeNotifier {
  final AIService _aiService = AIService();

  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  String? _error;

  List<ChatMessage> get messages => _messages;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasMessages => _messages.isNotEmpty;

  // Initializing provider
  void initialize() {
    if (_messages.isEmpty) {
      notifyListeners();
    }
  }

  Future<void> sendMessage(String content, {
    List<String>? userPurposes,
    List<String>? userInterests,
  }) async {
    if (content.trim().isEmpty) return;

    final userMessage = ChatMessage.user(content);
    _messages.add(userMessage);
    _error = null;
    notifyListeners();

    _messages.add(ChatMessage.loading());
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _aiService.sendMessage(
        content,
        history: _messages.where((m) => !m.isLoading).toList(),
        userPurposes: userPurposes,
        userInterests: userInterests,
      );

      _messages.removeWhere((m) => m.isLoading);

      _messages.add(ChatMessage.assistant(response));
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _messages.removeWhere((m) => m.isLoading);

      _error = e.toString();
      _isLoading = false;

      _messages.add(ChatMessage.assistant(
          'Sorry, I encountered an error. Please try again or rephrase your question.'));

      notifyListeners();
    }
  }

  void clearChat() {
    _messages.clear();
    _error = null;
    initialize();
  }

  void removeMessage(String id) {
    _messages.removeWhere((m) => m.id == id);
    notifyListeners();
  }
}
