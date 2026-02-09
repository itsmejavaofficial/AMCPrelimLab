import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;  // HTTP client for API calls
import '../models/chat_message.dart';
import '../models/persona_model.dart';
import '../utils/persona_prompt_helper.dart';

// Service for communicating with Google Gemini AI API
class GeminiService {
  static const String apiKey = 'AIzaSyDju_PtGalj5B9R5xecCGHpFaIz_iW5Y58';  // API key (should be secured)
  static const String apiUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-lite:generateContent';
  static const Duration timeoutDuration = Duration(seconds: 15);  // Request timeout


  /// Multi-turn API call with conversation context
  static Future<String> sendMultiTurnMessageWithContext(
      List<Map<String, dynamic>> conversationContext,
      Persona persona,
      {String? systemMessage}
      ) async {
    try {
      // Use provided system message or generate one from persona
      final effectiveSystemMessage = systemMessage ??
          PersonaPromptHelper.createSystemMessage(persona);


      print('[GeminiService] Using system message: ${effectiveSystemMessage.length} chars');

      // Debug: Log conversation length
      print('[GeminiService] Sending ${conversationContext.length} conversation messages to API');

      // Process conversation context for API format
      final processedContents = await _processConversationContext(conversationContext);

      // Debug: Log last few messages for troubleshooting
      if (conversationContext.isNotEmpty) {
        final recentMessages = conversationContext.length > 5
            ? conversationContext.sublist(conversationContext.length - 5)
            : conversationContext;

        for (var msg in recentMessages) {
          final role = msg['role'];
          final parts = msg['parts'];
          final text = parts != null && parts.isNotEmpty ? parts[0]['text'] : '';
          print('[GeminiService] $role: ${text.length > 50 ? text.substring(0, 50) + '...' : text}');
        }
      }

      // Make API call with timeout and system instruction
      final response = await http.post(
        Uri.parse('$apiUrl?key=$apiKey'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'contents': processedContents,  // Conversation history
          'systemInstruction': {          // System message in separate field
            'parts': [{'text': effectiveSystemMessage}]
          },
          'generationConfig': {
            'temperature': 0.7,      // Creativity level (0-1)
            'topK': 40,              // Token sampling parameter
            'topP': 0.95,            // Nucleus sampling parameter
            'maxOutputTokens': 1000, // Maximum response length
          },
          'safetySettings': [        // Content filtering
            {
              'category': 'HARM_CATEGORY_HARASSMENT',
              'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
            },
            {
              'category': 'HARM_CATEGORY_HATE_SPEECH',
              'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
            },
            {
              'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT',
              'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
            },
            {
              'category': 'HARM_CATEGORY_DANGEROUS_CONTENT',
              'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
            },
          ]
        }),
      ).timeout(timeoutDuration, onTimeout: () {
        throw TimeoutException('Request timed out after ${timeoutDuration.inSeconds} seconds');
      });

      // Handle response based on status code
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['candidates'] == null || data['candidates'].isEmpty) {
          throw Exception('No response generated from AI');
        }

        final candidate = data['candidates'][0];

        // Check for safety blocks
        if (candidate['finishReason'] == 'SAFETY') {
          print('[GeminiService] Response blocked by safety filters');
          return "I apologize, but I cannot provide a response to that question as it goes against safety guidelines. "
              "As ${persona.name}, I'm happy to help with appropriate questions about ${persona.getScopeSummary()}!";
        }

        final responseText = candidate['content']['parts'][0]['text'];

        // Validate response isn't empty
        if (responseText.trim().isEmpty) {
          throw Exception('Empty response received');
        }

        print('[GeminiService] Received response: ${responseText.length} characters');
        return responseText.trim();

      } else if (response.statusCode == 429) {
        print('[GeminiService] Rate limit exceeded: ${response.body}');
        throw Exception('Rate limit exceeded. Please try again in a moment.');
      } else if (response.statusCode == 401) {
        print('[GeminiService] Authentication failed: ${response.body}');
        throw Exception('API authentication failed. Please check configuration.');
      } else if (response.statusCode >= 500) {
        print('[GeminiService] Server error ${response.statusCode}: ${response.body}');
        throw Exception('Server error. Please try again shortly.');
      } else {
        print('[GeminiService] API Error ${response.statusCode}: ${response.body}');
        throw Exception('API Error ${response.statusCode}');
      }

    } on TimeoutException catch (e) {
      print('[GeminiService] Timeout: $e');
      throw Exception('Request timed out. Please check your connection and try again.');
    } on http.ClientException catch (e) {
      print('[GeminiService] Client error: $e');
      throw Exception('Network error. Please check your internet connection.');
    } on FormatException catch (e) {
      print('[GeminiService] Format error: $e');
      throw Exception('Invalid response format. Please try again.');
    } catch (e) {
      print('[GeminiService] Unexpected error: $e');
      throw Exception('Unable to process request: ${e.toString()}');
    }
  }

  /// Helper method to process conversation context for API format
  static Future<List<Map<String, dynamic>>> _processConversationContext(
      List<Map<String, dynamic>> conversationContext,
      ) async {
    final List<Map<String, dynamic>> processedContents = [];

    for (var entry in conversationContext) {
      final parts = [];

      // Add text parts from conversation entry
      if (entry['parts'] != null && entry['parts'] is List) {
        for (var part in entry['parts']) {
          if (part['text'] != null && part['text'].isNotEmpty) {
            parts.add({'text': part['text']});
          }
        }
      }

      // Only add if we have content
      if (parts.isNotEmpty) {
        processedContents.add({
          'role': entry['role'] == 'user' ? 'user' : 'model',
          'parts': parts,
        });
      }
    }

    return processedContents;
  }

  /// Checks if question is within persona scope (original version)
  static String? checkQuestionScope(String question, Persona persona) {
    if (question.trim().isEmpty) {
      return "Please ask a question so I can help you!";
    }

    if (persona.isWithinScope(question)) {
      return null; // Question is within scope
    }

    // Question is outside scope - provide helpful guidance
    return "I'm ${persona.name}, and I specialize in ${persona.description.toLowerCase()}.\n\n"
        "**My expertise includes:** ${persona.getScopeSummary()}\n\n"
        "I'd be happy to help with questions about ${persona.getFocusArea()}! "
        "For other topics, you can switch to a more suitable persona.";
  }

  /// Checks if question is within persona scope with conversation context
  static String? checkQuestionScopeWithContext(String question, Persona persona, List<String> recentTopics) {
    if (question.trim().isEmpty) {
      return "Please ask a question so I can help you!";
    }

    // First try basic scope check
    if (persona.isWithinScope(question)) {
      return null; // Question is within scope
    }

    // If not in basic scope, check if it's a follow-up about recent topics
    final lowercaseQuestion = question.toLowerCase();

    // Check if question mentions any recent topics
    for (var topic in recentTopics) {
      if (lowercaseQuestion.contains(topic.toLowerCase())) {
        return null; // It's about a recently discussed topic
      }
    }

    // Check for common follow-up question patterns
    final followUpPatterns = [
      'how many', 'what about', 'tell me more', 'explain', 'when',
      'where', 'who', 'why', 'how', 'can you', 'episode', 'episodes',
      'season', 'seasons', 'character', 'plot', 'story', 'ending',
      'review', 'rating', 'score', 'length', 'duration', 'studio',
      'director', 'release', 'year', 'main character', 'voice actor'
    ];

    for (var pattern in followUpPatterns) {
      if (lowercaseQuestion.contains(pattern)) {
        // If it contains a follow-up pattern and we have conversation history
        return null; // Allow follow-up questions
      }
    }

    // Question is outside scope - provide helpful guidance
    return "I'm ${persona.name}, and I specialize in ${persona.description.toLowerCase()}.\n\n"
        "**My expertise includes:** ${persona.getScopeSummary()}\n\n"
        "I'd be happy to help with questions about ${persona.getFocusArea()}! "
        "For other topics, you can switch to a more suitable persona.";
  }

  /// Original method kept for backward compatibility
  static Future<String> sendMultiTurnMessage(
      List<ChatMessage> conversationHistory,
      String newUserMessage,
      Persona persona,
      ) async {
    // Scope check (using original method without context)
    final scopeCheck = checkQuestionScope(newUserMessage, persona);
    if (scopeCheck != null) {
      return scopeCheck;
    }

    try {
      // Format conversation context with persona system message
      final formattedMessages = _formatMessagesWithPersona(
        conversationHistory,
        persona,
      );

      // Add the new user message
      formattedMessages.add({
        'role': 'user',
        'parts': [{'text': newUserMessage}],
      });

      // Debug: Log what we're sending
      print('[GeminiService] Legacy method: sending ${formattedMessages.length} messages');

      // Make API call
      final response = await http.post(
        Uri.parse('$apiUrl?key=$apiKey'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'contents': formattedMessages,
          'generationConfig': {
            'temperature': 0.7,
            'topK': 40,
            'topP': 0.95,
            'maxOutputTokens': 600,  // Shorter limit for legacy method
          },
          'safetySettings': [
            {
              'category': 'HARM_CATEGORY_HARASSMENT',
              'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
            },
            {
              'category': 'HARM_CATEGORY_HATE_SPEECH',
              'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
            },
            {
              'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT',
              'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
            },
            {
              'category': 'HARM_CATEGORY_DANGEROUS_CONTENT',
              'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
            },
          ]
        }),
      ).timeout(timeoutDuration, onTimeout: () {
        throw TimeoutException('Request timed out after ${timeoutDuration.inSeconds} seconds');
      });

      // Handle response
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['candidates'] == null || data['candidates'].isEmpty) {
          throw Exception('No response generated from AI');
        }

        final candidate = data['candidates'][0];

        // Check for safety blocks
        if (candidate['finishReason'] == 'SAFETY') {
          return "I apologize, but I cannot provide a response to that question as it goes against safety guidelines. "
              "As ${persona.name}, I'm happy to help with appropriate questions about ${persona.getScopeSummary()}!";
        }

        final responseText = candidate['content']['parts'][0]['text'];

        // Validate response isn't empty
        if (responseText.trim().isEmpty) {
          throw Exception('Empty response received');
        }

        return responseText.trim();

      } else if (response.statusCode == 429) {
        throw Exception('Rate limit exceeded. Please try again in a moment.');
      } else if (response.statusCode == 401) {
        throw Exception('API authentication failed. Please check configuration.');
      } else if (response.statusCode >= 500) {
        throw Exception('Server error. Please try again shortly.');
      } else {
        throw Exception('API Error ${response.statusCode}: ${response.body}');
      }

    } on TimeoutException {
      throw Exception('Request timed out. Please check your connection and try again.');
    } on http.ClientException {
      throw Exception('Network error. Please check your internet connection.');
    } on FormatException {
      throw Exception('Invalid response format. Please try again.');
    } catch (e) {
      throw Exception('Unable to process request: ${e.toString()}');
    }
  }

  /// Formats messages for Gemini API with persona context
  static List<Map<String, dynamic>> _formatMessagesWithPersona(
      List<ChatMessage> messages,
      Persona persona,
      ) {
    // Start with system message defining the persona
    final List<Map<String, dynamic>> formattedMessages = [
      {
        'role': 'user',
        'parts': [{'text': PersonaPromptHelper.createSystemMessage(persona)}],
      },
      {
        'role': 'model',
        'parts': [{
          'text': 'Understood! I will respond exclusively as ${persona.name}, '
              'staying strictly within my expertise of ${persona.description.toLowerCase()}. '
              'I am ready to help with ${persona.getScopeSummary()}.'
        }],
      },
    ];

    // Add conversation history (limit to last 20 messages for performance)
    final recentMessages = messages.length > 20
        ? messages.sublist(messages.length - 20)
        : messages;

    formattedMessages.addAll(
      recentMessages.map((msg) {
        return {
          'role': msg.role,
          'parts': [{'text': msg.text}],
        };
      }).toList(),
    );

    return formattedMessages;
  }
}