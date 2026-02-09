import 'package:flutter/material.dart';
import '../models/persona_model.dart';
import '../screens/chat_screen.dart';

// Screen for selecting which AI persona to chat with
class PersonaSelectionScreen extends StatefulWidget {
  final Persona? initialPersona;      // Persona selected when opening screen
  final bool isFromHomeScreen;        // Track navigation origin (Home vs Chat)

  const PersonaSelectionScreen({
    Key? key,
    this.initialPersona,
    this.isFromHomeScreen = false,
    required Function(dynamic newPersona) onPersonaSelected,  // Callback for persona selection
  }) : super(key: key);

  @override
  _PersonaSelectionScreenState createState() => _PersonaSelectionScreenState();
}

class _PersonaSelectionScreenState extends State<PersonaSelectionScreen> {
  Persona? _selectedPersona;  // Currently selected persona in UI

  @override
  void initState() {
    super.initState();
    // Initialize with provided persona or default
    _selectedPersona = widget.initialPersona ?? Persona.getDefaultPersona();
  }

  // Starts chatting with selected persona
  void _startChatting() {
    if (widget.isFromHomeScreen) {
      // Coming from HomeScreen - return selected persona to parent
      Navigator.pop(context, _selectedPersona!);
    } else {
      // Coming from ChatScreen - replace current ChatScreen with new persona
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(initialPersona: _selectedPersona!),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final personas = Persona.getPersonas();  // Get all available personas

    return Scaffold(
      appBar: AppBar(
        title: Text('Choose Your AI Persona'),
        backgroundColor: Colors.teal[600],
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),  // Back navigation
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Screen title and description
            Text(
              'Select an AI persona to chat with:',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Each persona has specialized knowledge in their field',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 8),
            // Information box about disclaimers
            Container(
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.teal[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.teal[100]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.teal, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'All personas include relevant disclaimers for their expertise area',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.teal[800],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),
            // Grid view of persona cards
            Expanded(
              child: GridView.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,      // 2 columns
                  crossAxisSpacing: 12,   // Horizontal spacing
                  mainAxisSpacing: 12,    // Vertical spacing
                  childAspectRatio: 0.9,  // Width to height ratio
                ),
                itemCount: personas.length,
                itemBuilder: (context, index) {
                  final persona = personas[index];
                  final isSelected = _selectedPersona?.id == persona.id;  // Check if this persona is selected

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedPersona = persona;  // Update selection
                      });
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? persona.color.withOpacity(0.2)  // Selected: persona color with opacity
                            : Colors.grey[100],              // Not selected: grey background
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? persona.color      // Selected: colored border
                              : Colors.transparent, // Not selected: no border
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Persona icon in colored circle
                            Container(
                              padding: EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: persona.color,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                persona.icon,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                            SizedBox(height: 12),
                            // Persona name
                            Text(
                              persona.name,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.grey[800],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 6),
                            // Persona description
                            Text(
                              persona.description,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            // Show disclaimer indicator for health/safety personas
                            if (persona.id == 'fitness' || persona.id == 'zookeeper')
                              Container(
                                margin: EdgeInsets.only(top: 4),
                                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.orange[50],
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: Colors.orange[100]!),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.health_and_safety, size: 10, color: Colors.orange),
                                    SizedBox(width: 2),
                                    Text(
                                      'Includes safety disclaimer',
                                      style: TextStyle(
                                        fontSize: 8,
                                        color: Colors.orange[800],
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            SizedBox(height: 8),
                            // Checkmark for selected persona
                            if (isSelected)
                              Icon(
                                Icons.check_circle,
                                color: persona.color,
                                size: 20,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 24),
            // Show selected persona disclaimer preview
            if (_selectedPersona != null)
              Container(
                padding: EdgeInsets.all(12),
                margin: EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: _selectedPersona!.color.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _selectedPersona!.color.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: _selectedPersona!.color),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _selectedPersona!.disclaimer,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[700],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            // Start Chatting button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _selectedPersona != null
                    ? _startChatting  // Enable if persona is selected
                    : null,           // Disable if no persona selected
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal[600],
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Start Chatting',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}