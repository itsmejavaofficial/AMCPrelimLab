import 'package:flutter/material.dart';

// Widget for the message input bar at the bottom of chat screen
class InputBar extends StatefulWidget {
  final Function(String) onSendMessage;  // Callback when user sends a message
  final bool isLoading;                   // Whether AI is currently responding
  final FocusNode? focusNode;            // Optional focus node for text field

  const InputBar({
    Key? key,
    required this.onSendMessage,
    required this.isLoading,
    this.focusNode,
  }) : super(key: key);

  @override
  _InputBarState createState() => _InputBarState();
}

class _InputBarState extends State<InputBar> {
  final TextEditingController _textController = TextEditingController();  // Controls text input
  bool _hasText = false;  // Tracks if text field has content

  @override
  void initState() {
    super.initState();
    // Add listener to track text changes
    _textController.addListener(_updateHasText);
  }

  @override
  void dispose() {
    // Clean up listener and controller
    _textController.removeListener(_updateHasText);
    _textController.dispose();
    super.dispose();
  }

  // Updates the _hasText state based on text field content
  void _updateHasText() {
    setState(() {
      _hasText = _textController.text.trim().isNotEmpty;
    });
  }

  // Handles sending message when send button is pressed
  void _handleSend() {
    final text = _textController.text.trim();
    // Only send if text is not empty and not currently loading
    if (text.isNotEmpty && !widget.isLoading) {
      widget.onSendMessage(text);  // Call parent callback
      _textController.clear();     // Clear input field
      _updateHasText();           // Update button state
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor,
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  SizedBox(width: 16),  // Left padding
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      focusNode: widget.focusNode,
                      decoration: InputDecoration(
                        hintText: 'Type your message...',
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                      maxLines: 5,      // Allows multiline input
                      minLines: 1,
                      textInputAction: TextInputAction.newline,  // Newline instead of send
                      keyboardType: TextInputType.multiline,     // Multiline keyboard
                      onSubmitted: (_) => _handleSend(),         // Handle enter key
                    ),
                  ),
                  SizedBox(width: 8),  // Right padding
                ],
              ),
            ),
          ),
          SizedBox(width: 8),  // Spacing between text field and send button
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              // Change color based on whether there's text and loading state
              color: _hasText && !widget.isLoading
                  ? Theme.of(context).primaryColor
                  : Theme.of(context).disabledColor,
            ),
            child: IconButton(
              icon: widget.isLoading
                  ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : Icon(Icons.send, color: Colors.white),
              onPressed: _hasText && !widget.isLoading ? _handleSend : null,  // Disable when loading or empty
              tooltip: 'Send message',
            ),
          ),
        ],
      ),
    );
  }
}