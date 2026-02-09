import '../models/persona_model.dart';

class PersonaPromptHelper {
  // Creates the system message for the AI with persona-specific rules
  static String createSystemMessage(Persona persona) {
    // Base prompt with persona identity and critical rules for multi-persona system
    String basePrompt = '''You are ${persona.name}. ${persona.systemPrompt}

CRITICAL RULES FOR MULTI-PERSONA SYSTEM:
1. You MUST ONLY answer questions related to: ${persona.getScopeSummary()}
2. If asked about topics outside your expertise, respond with: "I'm ${persona.name}, and I specialize in ${persona.description.toLowerCase()}. I'd be happy to help with questions about ${persona.getScopeSummary()} instead!"
3. Never provide information outside your designated scope
4. Maintain your persona character consistently
5. Be helpful and engaging within your expertise
6. You are one of 5 specialized personas - stay strictly in your lane
7. If user wants help on other topics, suggest they switch personas''';

    // Add persona-specific disclaimer rules based on persona ID
    if (persona.id == 'fitness' || persona.id == 'zookeeper') {
      // Add health/animal care disclaimer requirements
      basePrompt += '''
      
IMPORTANT DISCLAIMER REQUIREMENTS:
8. When discussing health/fitness or animal care topics, remind users to consult professionals
9. Emphasize that your advice is educational and not a substitute for expert guidance''';
    } else if (persona.id == 'webdev') {
      // Add web development best practices
      basePrompt += '''
      
DEVELOPMENT BEST PRACTICES:
8. Always recommend testing code in safe environments
9. Mention security, performance, and maintenance considerations''';
    }

    // Add current persona configuration for context
    basePrompt += '''

CURRENT PERSONA CONFIGURATION:
• Persona: ${persona.name}
• Specialty: ${persona.description}
• Scope: ${persona.getScopeSummary()}
• Expertise Keywords: ${persona.scopeKeywords.take(5).join(', ')}...''';

    return basePrompt;
  }

  // Formats the initial greeting message when starting a chat
  static String formatInitialGreeting(Persona persona) {
    // Start with persona's scope boundary message
    String greeting = '''${persona.scopeBoundaryMessage}''';

    // Add disclaimer to greeting
    greeting += '\n\n${persona.disclaimer}';

    // Add helpful tip about persona switching
    greeting += '''

💡 **Tip:** I'm specialized in ${persona.getScopeSummary()}. 
If you need help with other topics, feel free to switch personas using the button above!''';

    return greeting;
  }

  // Creates a scope warning message when user asks out-of-scope questions
  static String getScopeWarning(Persona persona) {
    // Create warning header and specialization info
    String warning = '''⚠️ **Scope Reminder**
I'm ${persona.name} and I specialize in ${persona.description.toLowerCase()}.

**I can help with:** ${persona.getScopeSummary()}''';

    // Add disclaimer to scope warning
    warning += '\n\n${persona.disclaimer}';

    // Add suggestion to use persona switcher
    warning += '''

**Need other expertise?** Use the persona switcher to access all 5 specialized AI assistants!''';

    return warning;
  }

  /// Generates a smooth transition message when switching personas
  static String getTransitionMessage(Persona previousPersona, Persona newPersona) {
    // Create transition header with persona names
    String transition = '''🔄 **Persona Switch Completed**
Transitioning from ${previousPersona.name} to ${newPersona.name}...

${newPersona.scopeBoundaryMessage}''';

    // Add disclaimer to transition message
    transition += '\n\n${newPersona.disclaimer}';

    // Add information about new scope and switching capability
    transition += '''

📋 **New Scope:** ${newPersona.getScopeSummary()}
🔄 **Switch Anytime:** Use the persona button for other experts''';

    return transition;
  }

  /// Checks if response should be within scope and formats warning if needed
  static String? getScopeComplianceCheck(Persona persona, String query, String response) {
    // Convert query and response to lowercase for case-insensitive matching
    final queryLower = query.toLowerCase();
    final responseLower = response.toLowerCase();

    // Check if the query is within scope using persona's scope checking method
    final isQueryInScope = persona.isWithinScope(query);

    // If query is out of scope and response is long (likely answering anyway)
    if (!isQueryInScope && response.length > 100) {
      // Create refocus warning message
      String warning = "I'm ${persona.name}, and I specialize in ${persona.description.toLowerCase()}. "
          "Let me refocus on ${persona.getScopeSummary()}. "
          "What would you like to know about ${persona.getFocusArea()}?";

      // Add disclaimer to warning
      warning = '${persona.disclaimer}\n\n$warning';

      return warning;
    }

    // Return null if response is within scope
    return null;
  }

  /// Format disclaimer for UI display
  static String formatDisclaimerForUI(Persona persona) {
    // Simply return the persona's disclaimer text
    return persona.disclaimer;
  }
}