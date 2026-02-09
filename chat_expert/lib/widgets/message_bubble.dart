import 'package:flutter/material.dart';
import '../models/chat_message.dart';

// Widget for displaying individual chat messages
class MessageBubble extends StatelessWidget {
  final ChatMessage message;  // Message data to display

  const MessageBubble({Key? key, required this.message}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isUserMessage = message.isUserMessage;  // Check if message is from user
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;  // Theme detection

    return Container(
      margin: EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,  // Align avatars to bottom
        children: [
          if (!isUserMessage)  // AI avatar on left for AI messages
            Container(
              margin: EdgeInsets.only(right: 8),
              child: CircleAvatar(
                backgroundColor: Colors.teal,
                child: Icon(Icons.smart_toy, size: 18, color: Colors.white),
                radius: 14,
              ),
            ),

          Expanded(
            child: Column(
              crossAxisAlignment: isUserMessage
                  ? CrossAxisAlignment.end   // User messages align right
                  : CrossAxisAlignment.start, // AI messages align left
              children: [

                // Text message bubble
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isUserMessage
                        ? (isDarkMode ? Colors.teal[800] : Colors.teal)      // User bubble color
                        : (isDarkMode ? Colors.grey[800] : Colors.grey.shade200), // AI bubble color
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                      bottomLeft: isUserMessage
                          ? Radius.circular(16)
                          : Radius.circular(4),   // Different corner rounding based on sender
                      bottomRight: isUserMessage
                          ? Radius.circular(4)
                          : Radius.circular(16),
                    ),
                  ),
                  child: Text(
                    message.text,
                    style: TextStyle(
                      color: isUserMessage ? Colors.white : (isDarkMode ? Colors.white : Colors.black87),
                    ),
                  ),
                ),

                SizedBox(height: 4),  // Spacing between bubble and timestamp

                // Timestamp
                Text(
                  _formatTime(message.timestamp),
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),

          if (isUserMessage)  // User avatar on right for user messages
            Container(
              margin: EdgeInsets.only(left: 8),
              child: CircleAvatar(
                backgroundColor: isDarkMode ? Colors.grey[700] : Colors.grey.shade300,
                child: Icon(Icons.person, size: 18, color: isDarkMode ? Colors.white : Colors.grey.shade700),
                radius: 14,
              ),
            ),
        ],
      ),
    );
  }





  // Formats timestamp to HH:MM format
  String _formatTime(DateTime timestamp) {
    return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
  }
}