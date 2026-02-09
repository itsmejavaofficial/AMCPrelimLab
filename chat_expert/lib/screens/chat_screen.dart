import 'package:flutter/material.dart';
import '../models/chat_message.dart';
import '../models/persona_model.dart';
import '../widgets/message_bubble.dart';
import '../widgets/input_bar.dart';
import '../widgets/persona_selection.dart';
import '../services/gemini_service.dart';
import '../utils/persona_prompt_helper.dart';

// Main chat screen where users interact with AI personas
class ChatScreen extends StatefulWidget {
  final Persona initialPersona;  // Persona to start chat with

  const ChatScreen({Key? key, required this.initialPersona}) : super(key: key);

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<ChatMessage> messages = [];  // List of chat messages
  final ScrollController scrollController = ScrollController();  // Controls chat scrolling
  bool _isLoading = false;      // Whether AI is generating response
  bool _isProcessing = false;   // Whether message is being processed
  bool _showScopeWarning = false;  // Show scope warning banner
  bool _showDisclaimer = true;     // Show disclaimer banner
  bool _hasError = false;          // Whether error occurred
  String _errorMessage = '';       // Error message text
  late Persona _currentPersona;    // Currently active persona
  final FocusNode _textFocusNode = FocusNode();  // Focus for text input

  List<Map<String, dynamic>> _conversationHistory = [];  // API conversation history
  final List<String> _recentTopics = [];  // Track recent conversation topics for context
  late String _currentSystemMessage;  // Store system message separately

  @override
  void initState() {
    super.initState();
    _currentPersona = widget.initialPersona;  // Set initial persona
    _initializeConversation();  // Setup conversation context

    // Add initial greeting after short delay
    Future.delayed(Duration(milliseconds: 300), () {
      _addInitialGreeting();
    });
  }

  // Cleans markdown formatting from AI responses
  String _cleanResponse(String response) {
    return response
        .replaceAll('**', '')  // Remove bold
        .replaceAll('*', '');   // Remove italics
  }

  // Initializes conversation with system message
  void _initializeConversation() {
    // Store system message separately (NOT in conversation history)
    _currentSystemMessage = PersonaPromptHelper.createSystemMessage(_currentPersona);

    // Initialize with empty conversation history
    _conversationHistory = [];
  }

  // Extracts topics from message text for context tracking
  void _extractTopics(String text) {
    final lowercaseText = text.toLowerCase();

    // Check if text contains any scope keywords
    for (var keyword in _currentPersona.scopeKeywords) {
      if (lowercaseText.contains(keyword.toLowerCase())) {
        if (!_recentTopics.contains(keyword)) {
          _recentTopics.add(keyword);  // Add new topic
          if (_recentTopics.length > 15) {  // Increased to 15
            _recentTopics.removeAt(0);  // Keep only last 15 topics
          }
        }
      }
    }

  }

  // Helper method to check if text contains pronouns
  bool _containsPronouns(String text) {
    final pronouns = ['he', 'she', 'it', 'they', 'his', 'her', 'their', 'its', 'him', 'them'];
    final lowercaseText = text.toLowerCase();
    return pronouns.any((pronoun) => lowercaseText.contains(pronoun));
  }

  // Checks if query is within scope considering conversation context
  bool _isQueryInScopeWithContext(String query) {
    final trimmedQuery = query.trim().toLowerCase();

    // Check basic scope first
    if (_currentPersona.isWithinScope(query)) {
      return true;
    }

    // Check if query relates to recent topics
    for (var topic in _recentTopics) {
      if (trimmedQuery.contains(topic.toLowerCase())) {
        return true;  // Query mentions a recent topic
      }
    }





    // Check if query contains pronouns (likely a follow-up)
    if (_containsPronouns(query) && messages.length > 1) {
      return true;
    }

    // Allow short queries if there's ongoing conversation
    final wordCount = trimmedQuery.split(' ').length;
    if (wordCount <= 4 && messages.length > 2) { // Increased from 2 to 4
      final recentAIMessages = messages
          .where((msg) => msg.isAIMessage)
          .takeLast(2)
          .toList();

      if (recentAIMessages.isNotEmpty) {
        return true;
      }
    }

    // Check if query ends with question mark (likely a follow-up)
    if (query.trim().endsWith('?') && messages.length > 1) {
      return true;
    }

    return false;  // Query is out of scope
  }

  @override
  void dispose() {
    scrollController.dispose();
    _textFocusNode.dispose();
    super.dispose();
  }

  // Adds initial greeting from persona
  void _addInitialGreeting() {
    if (mounted && messages.isEmpty) {
      final greeting = PersonaPromptHelper.formatInitialGreeting(_currentPersona);
      addMessage(greeting, "model", shouldScroll: true);
    }
  }

  // Adds message to chat and updates conversation history
  void addMessage(String text, String role, {bool shouldScroll = true, bool addToHistory = true}) {
    if (!mounted) return;  // Safety check

    // Clean the text if it's an AI response
    String cleanedText = text;
    if (role == "model") {
      cleanedText = _cleanResponse(text);
    }

    setState(() {
      messages.add(ChatMessage(
        text: cleanedText,
        role: role,
        timestamp: DateTime.now(),
      ));
      _showScopeWarning = false;  // Reset warnings
      _hasError = false;

      // Hide disclaimer after first user message
      if (role == "user" && _showDisclaimer) {
        _showDisclaimer = false;
      }

      // Extract topics from user messages AND AI responses
      _extractTopics(text);

      // Add to conversation history for API context (ONLY user and model messages)
      if (addToHistory && (role == "user" || role == "model")) {
        // Convert role to Gemini API format
        final geminiRole = role == "user" ? "user" : "model";

        _conversationHistory.add({
          'role': geminiRole,
          'parts': [{'text': text}], // Keep original text in history
        });

        // Limit history size to prevent API issues (keep last 20 turns)
        if (_conversationHistory.length > 40) {
          _conversationHistory = _conversationHistory.sublist(_conversationHistory.length - 40);
        }
      }
    });

    // Scroll to bottom of chat
    if (shouldScroll) {
      scrollToBottom();
    }
  }

  // Scrolls chat to latest message
  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // Handles sending user messages
  Future<void> handleSend(String text) async {
    if (text.trim().isEmpty || _isLoading || _isProcessing) return;

    setState(() {
      _hasError = false;
      _errorMessage = '';
    });

    // Check if query is within persona's scope
    final isWithinScope = _isQueryInScopeWithContext(text);

    if (!isWithinScope) {
      addMessage(text, "user");

      setState(() {
        _showScopeWarning = true;
      });

      // Show scope warning response - make it smarter
      Future.delayed(Duration(milliseconds: 300), () {
        // Check if it's likely a follow-up question that was incorrectly flagged
        final lowercaseText = text.toLowerCase();
        final containsPronoun = _containsPronouns(text);
        final isShortQuestion = text.split(' ').length <= 4;
        final endsWithQuestionMark = text.trim().endsWith('?');

        if ((containsPronoun && endsWithQuestionMark) ||
            (isShortQuestion && messages.length > 1)) {
          // It's likely a follow-up, don't show scope warning
          setState(() {
            _showScopeWarning = false;
          });
          return;
        }

        String response = "I'm ${_currentPersona.name}, and I specialize in ${_currentPersona.getScopeSummary()}. "
            "I'd be happy to help with questions about ${_currentPersona.getFocusArea()}! "
            "\n\nTip: Use the persona switcher above to access other experts.";

        addMessage(response, "model", addToHistory: false);
      });
      return;
    }

    addMessage(text, "user");

    setState(() {
      _isLoading = true;
      _isProcessing = true;
    });

    try {
      // Send message to AI and get response
      final aiResponse = await _sendMessageWithRetry(text);

      if (!mounted) return;

      addMessage(aiResponse, "model");

    } catch (e) {
      if (!mounted) return;

      setState(() {
        _hasError = true;
        _errorMessage = 'Connection issue. Please try again.';
      });

      // Show error message
      addMessage(
          "⚠️ Temporary Issue\n"
              "I'm having trouble connecting right now. This might be due to:\n"
              "• Network connectivity\n"
              "• High server load\n"
              "• Temporary service interruption\n\n"
              "Please try again in a moment, or switch personas to continue chatting!",
          "model",
          addToHistory: false
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isProcessing = false;
        });
      }
    }
  }

  // Sends message with retry logic for reliability
  Future<String> _sendMessageWithRetry(String text, {int retryCount = 2}) async {
    for (int i = 0; i <= retryCount; i++) {
      try {
        return await GeminiService.sendMultiTurnMessageWithContext(
          _conversationHistory,
          _currentPersona,
          systemMessage: _currentSystemMessage,
        );
      } catch (e) {
        if (i == retryCount) rethrow;  // Throw error on last retry
        await Future.delayed(Duration(seconds: 1));  // Wait before retry
      }
    }
    throw Exception('Failed after $retryCount retries');
  }

  // Changes to a different persona
  Future<void> _changePersona() async {
    // Prevent switching while loading
    if (_isLoading || _isProcessing) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please wait for the current response to finish'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // Open persona selection screen
    final selectedPersona = await Navigator.push<Persona?>(
      context,
      MaterialPageRoute(
        builder: (context) => PersonaSelectionScreen(
          initialPersona: _currentPersona,
          isFromHomeScreen: false, onPersonaSelected: (newPersona) {  },
        ),
      ),
    );

    // If no persona selected or same persona, return
    if (selectedPersona == null ||
        selectedPersona.id == _currentPersona.id ||
        !mounted) {
      return;
    }

    // Replace entire chat screen with new persona (clean state)
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(initialPersona: selectedPersona),
      ),
          (route) => route.isFirst,   // ← keeps only the root (HomeScreen)
    );
  }

  // Clears chat history
  void _clearChat() {
    if (_isLoading) return;  // Prevent clearing while loading

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Clear Chat History'),
        content: Text('Are you sure you want to clear all messages and conversation history?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                messages.clear();
                _showScopeWarning = false;
                _hasError = false;
                _showDisclaimer = true;
                _recentTopics.clear();
                _conversationHistory.clear();
                _initializeConversation();  // Reset with system messages
              });
              _addInitialGreeting();  // Show greeting again
            },
            child: Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // Toggles disclaimer banner visibility
  void _toggleDisclaimer() {
    setState(() {
      _showDisclaimer = !_showDisclaimer;
    });
  }

  // Builds disclaimer banner with persona-specific styling
  Widget _buildDisclaimerBanner() {
    Color bannerColor;
    IconData bannerIcon;

    // Set styling based on persona type
    switch (_currentPersona.id) {
      case 'fitness':
        bannerColor = Colors.green.withOpacity(0.1);
        bannerIcon = Icons.health_and_safety;
        break;
      case 'zookeeper':
        bannerColor = Colors.orange.withOpacity(0.1);
        bannerIcon = Icons.medical_services;
        break;
      case 'webdev':
        bannerColor = Colors.blue.withOpacity(0.1);
        bannerIcon = Icons.security;
        break;
      default:
        bannerColor = Colors.grey.withOpacity(0.1);
        bannerIcon = Icons.info;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: bannerColor,
      child: Row(
        children: [
          Icon(bannerIcon, color: _currentPersona.color, size: 18),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_currentPersona.name} Note',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _currentPersona.color,
                    fontSize: 12,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  _currentPersona.disclaimer,
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close, size: 16),
            onPressed: _toggleDisclaimer,
            padding: EdgeInsets.zero,
            tooltip: 'Hide disclaimer',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_currentPersona.icon, size: 20),  // Persona icon
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _currentPersona.name,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Conversation memory indicator
                Tooltip(
                  message: 'Conversation memory: ${messages.length} messages\nRecent topics: ${_recentTopics.length}',
                  child: Container(
                    margin: EdgeInsets.only(right: 8),
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.memory, size: 10, color: Colors.white),
                        SizedBox(width: 4),
                        Text(
                          '${messages.length}',  // Message count
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Disclaimer toggle button
                IconButton(
                  icon: Icon(
                    _showDisclaimer ? Icons.info : Icons.info_outline,
                    size: 20,
                    color: Colors.white.withOpacity(0.9),
                  ),
                  onPressed: _toggleDisclaimer,
                  tooltip: _showDisclaimer ? 'Hide Disclaimer' : 'Show Disclaimer',
                ),
              ],
            ),
            // Persona description
            Text(
              _currentPersona.description,
              style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withOpacity(0.9)),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        backgroundColor: _currentPersona.color,  // Persona-themed color
        leading: IconButton(  // ← BACK BUTTON ADDED HERE
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);  // Go back to main.dart
          },
          tooltip: 'Back to Home',
        ),
        actions: [
          // Clear chat button (only shown when there are messages)
          if (messages.length > 1)
            IconButton(
              icon: Icon(Icons.delete_outline, size: 22),
              onPressed: _clearChat,
              tooltip: 'Clear Chat',
            ),
          // Persona switcher button
          IconButton(
            icon: Icon(Icons.switch_account, color: Colors.white, size: 26),
            onPressed: _changePersona,
            tooltip: 'Switch Persona (5 available)',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_showDisclaimer) _buildDisclaimerBanner(),  // Disclaimer banner
            if (_showScopeWarning)  // Scope warning banner
              Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: Colors.orange.withOpacity(0.1),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange, size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Outside ${_currentPersona.name}\'s Expertise',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.orange.shade800,
                              fontSize: 13,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Specializes in: ${_currentPersona.getScopeSummary()}',
                            style: TextStyle(
                              color: Colors.orange.shade700,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, size: 18),
                      onPressed: () {
                        setState(() {
                          _showScopeWarning = false;  // Dismiss warning
                        });
                      },
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),
            if (_hasError)  // Error banner
              Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: Colors.red.withOpacity(0.1),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red, size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _errorMessage,
                        style: TextStyle(
                          color: Colors.red.shade800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            // Chat messages list
            Expanded(
              child: messages.isEmpty
                  ? _buildMessagesList()  // Empty list shows placeholder
                  : _buildMessagesList(),
            ),
            // Loading indicator
            if (_isLoading) _buildLoadingIndicator(),
            // Message input bar
            InputBar(
              onSendMessage: handleSend,
              isLoading: _isLoading,
              focusNode: _textFocusNode,
            ),
          ],
        ),
      ),
      floatingActionButton: _buildFloatingActionButtons(),  // Additional buttons
    );
  }

  // Builds the list of chat messages
  Widget _buildMessagesList() {
    return ListView.builder(
      controller: scrollController,
      padding: EdgeInsets.only(bottom: 8),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final msg = messages[index];
        return MessageBubble(message: msg);  // Individual message widget
      },
    );
  }

  // Builds loading indicator with persona context
  Widget _buildLoadingIndicator() {
    return Container(
      padding: EdgeInsets.all(16),
      color: Colors.white.withOpacity(0.9),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: _currentPersona.color,  // Persona-themed loading color
            ),
          ),
          SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_currentPersona.name} is thinking...',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _currentPersona.color,
                ),
              ),
              Text(
                'Specializing in ${_currentPersona.description.toLowerCase()}',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[600],
                ),
              ),
              SizedBox(height: 4),
              // Context information
              Text(
                'Analyzing ${messages.length} previous messages for context',
                style: TextStyle(
                  fontSize: 9,
                  color: Colors.grey[500],
                ),
              ),
              if (_recentTopics.isNotEmpty)
                Text(
                  'Recent topics: ${_recentTopics.take(3).join(", ")}', // Show 3 topics
                  style: TextStyle(
                    fontSize: 8,
                    color: Colors.grey[500],
                    fontStyle: FontStyle.italic,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // Builds floating action buttons (currently shows scope warning prompt)
  Widget _buildFloatingActionButtons() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_showScopeWarning)  // Show persona switch prompt when out of scope
          Container(
            margin: EdgeInsets.only(bottom: 12),
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.switch_access_shortcut, color: Colors.orange, size: 18),
                SizedBox(width: 6),
                Text(
                  'Try another persona',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// Extension for taking last N elements from iterable (used above)
extension on Iterable<ChatMessage> {
  takeLast(int i) {
    final list = toList();
    return list.sublist(list.length - i);
  }
}