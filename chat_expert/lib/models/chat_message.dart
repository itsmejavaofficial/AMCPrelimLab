import 'dart:io';  // For File class


// Data model representing a chat message
class ChatMessage {
  final String text;          // Message content
  final String role;          // "user" or "model" (AI)
  final DateTime timestamp;   // When message was sent

  ChatMessage({
    required this.text,
    required this.role,
    required this.timestamp,
  });

  // Helper getters for message type
  bool get isUserMessage => role == "user";  // Check if message is from user
  bool get isAIMessage => role == "model";   // Check if message is from AI

}