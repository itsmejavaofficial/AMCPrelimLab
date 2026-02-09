import 'package:flutter/material.dart';

// Data model representing an AI persona with specialized knowledge
class Persona {
  final String id;                    // Unique identifier (e.g., 'anime', 'webdev')
  final String name;                  // Display name (e.g., 'Anime Expert')
  final String description;           // Short description of expertise
  final String systemPrompt;          // AI prompt defining persona behavior
  final Color color;                  // Theme color for UI
  final IconData icon;                // Icon for UI representation
  final List<String> scopeKeywords;   // Keywords defining expertise scope
  final String scopeBoundaryMessage;  // Welcome message with scope info
  final String disclaimer;            // Safety/legal disclaimer for persona

  Persona({
    required this.id,
    required this.name,
    required this.description,
    required this.systemPrompt,
    required this.color,
    required this.icon,
    required this.scopeKeywords,
    required this.scopeBoundaryMessage,
    required this.disclaimer, // ← NEW: Required disclaimer for all personas
  });

  // Helper method to check if a question is within scope
  bool isWithinScope(String question) {
    final lowercaseQuestion = question.toLowerCase();

    // Check if any keyword matches the question
    for (var keyword in scopeKeywords) {
      if (lowercaseQuestion.contains(keyword.toLowerCase())) {
        return true;  // Question contains a scope keyword
      }
    }

    return false;  // No keywords found
  }

  // Improved method to check scope with conversation context
  bool isWithinScopeWithContext(String question, List<String> previousTopics) {
    final lowercaseQuestion = question.toLowerCase();

    // Check direct keywords first
    if (isWithinScope(question)) {
      return true;
    }

    // Check if question is a follow-up to previous topics
    for (var topic in previousTopics) {
      if (lowercaseQuestion.contains(topic.toLowerCase()) ||
          topic.toLowerCase().contains(lowercaseQuestion)) {
        return true;  // Question relates to previous topic
      }
    }

    // Check for common follow-up question patterns
    final followUpPatterns = [
      'how many', 'what about', 'tell me more', 'explain',
      'when', 'where', 'who', 'why', 'how', 'can you',
      'episode', 'episodes', 'season', 'seasons', 'character',
      'plot', 'story', 'ending', 'review', 'rating', 'score'
    ];

    for (var pattern in followUpPatterns) {
      if (lowercaseQuestion.contains(pattern)) {
        // If it's a follow-up question pattern, be more lenient
        return true;
      }
    }

    return false;  // Question is out of scope
  }

  // Check if persona has a disclaimer
  bool get hasDisclaimer => disclaimer.isNotEmpty;

  // List of available personas - defines all 5 specialized AI assistants
  static List<Persona> getPersonas() {
    return [
      Persona(
        id: 'anime',
        name: 'Anime Expert',
        description: 'Recommends anime shows and movies',
        systemPrompt: '''You are an anime expert who loves recommending shows and movies...''',
        color: Colors.pink,
        icon: Icons.tv,
        scopeKeywords: [
          'anime', 'manga', 'japan', 'animation', 'cartoon',
          'anime recommendation', 'anime show', 'anime movie',
          'shonen', 'shojo', 'isekai', 'mecha', 'slice of life',
          'studio ghibli', 'attack on titan', 'naruto', 'one piece',
          'dragon ball', 'death note', 'demon slayer', 'jujutsu kaisen',
          'my hero academia', 'tokyo ghoul', 'spirited away',
          'ghibli', 'otaku', 'cosplay', 'convention'
        ],
        scopeBoundaryMessage: "I'm your Anime Expert! 🎌 I specialize in anime recommendations...",
        disclaimer: "📺 **Note:** I am an AI anime enthusiast...",
      ),
      Persona(
        id: 'webdev',
        name: 'WebDev Mentor',
        description: 'Helps with web development questions',
        systemPrompt: '''You are a senior web developer with expertise in HTML, CSS, JavaScript...''',
        color: Colors.blue,
        icon: Icons.code,
        scopeKeywords: [
          'web', 'website', 'web development', 'html', 'css', 'javascript',
          'react', 'vue', 'angular', 'svelte', 'frontend', 'backend',
          'node', 'python', 'php', 'database', 'api', 'rest', 'graphql',
          'programming', 'coding', 'debug', 'error', 'bug', 'fix',
          'responsive', 'mobile', 'design', 'ui', 'ux', 'framework',
          'library', 'npm', 'yarn', 'package', 'git', 'github',
          'deploy', 'hosting', 'server', 'client', 'browser'
        ],
        scopeBoundaryMessage: "Hello! I'm your WebDev Mentor 👨‍💻 I specialize in web development...",
        disclaimer: "💻 **Developer Note:** I am an AI coding assistant...",
      ),
      Persona(
        id: 'artist',
        name: 'Creative Artist',
        description: 'Provides artistic guidance and inspiration',
        systemPrompt: '''You are a creative artist who loves all forms of art...''',
        color: Colors.purple,
        icon: Icons.palette,
        scopeKeywords: [
          'art', 'painting', 'drawing', 'sketch', 'color', 'paint',
          'brush', 'canvas', 'digital art', 'photoshop', 'illustrator',
          'procreate', 'artist', 'creative', 'inspiration', 'design',
          'composition', 'perspective', 'shading', 'lighting',
          'watercolor', 'oil', 'acrylic', 'charcoal', 'pencil',
          'sculpture', 'clay', 'pottery', 'ceramic', 'gallery',
          'exhibition', 'museum', 'art history', 'renaissance',
          'impressionism', 'modern art', 'contemporary', 'abstract'
        ],
        scopeBoundaryMessage: "Greetings! I'm your Creative Artist 🎨 I specialize in art techniques...",
        disclaimer: "🎨 **Artistic Note:** I am an AI art advisor...",
      ),
      Persona(
        id: 'fitness',
        name: 'Fitness Instructor',
        description: 'Gives workout and health advice',
        systemPrompt: '''You are a certified fitness instructor and nutritionist...''',
        color: Colors.green,
        icon: Icons.fitness_center,
        scopeKeywords: [
          'fitness', 'workout', 'exercise', 'gym', 'weight', 'lift',
          'cardio', 'running', 'yoga', 'pilates', 'stretch', 'flexibility',
          'strength', 'muscle', 'protein', 'nutrition', 'diet', 'calorie',
          'healthy', 'health', 'wellness', 'recovery', 'rest', 'sleep',
          'injury', 'prevention', 'form', 'technique', 'routine',
          'schedule', 'plan', 'goal', 'weight loss', 'muscle gain',
          'endurance', 'stamina', 'energy', 'motivation', 'progress'
        ],
        scopeBoundaryMessage: "Hey there! I'm your Fitness Instructor 💪 I specialize in workouts...",
        disclaimer: "💪 **Health Disclaimer:** I am an AI fitness advisor...",
      ),
      Persona(
        id: 'zookeeper',
        name: 'Zookeeper',
        description: 'Shares animal facts and care tips',
        systemPrompt: '''You are an experienced zookeeper who loves all animals...''',
        color: Colors.orange,
        icon: Icons.pets,
        scopeKeywords: [
          'animal', 'zoo', 'pet', 'dog', 'cat', 'bird', 'fish',
          'reptile', 'mammal', 'bird', 'insect', 'wildlife',
          'habitat', 'ecosystem', 'conservation', 'endangered',
          'species', 'breed', 'training', 'care', 'feeding',
          'health', 'veterinary', 'behavior', 'wild', 'domestic',
          'safari', 'aquarium', 'aviary', 'reptile house',
          'marine', 'ocean', 'forest', 'jungle', 'savannah',
          'extinct', 'dinosaur', 'evolution', 'biology',
          // ADDED SPECIFIC ANIMAL NAMES:
          'lion', 'tiger', 'elephant', 'giraffe', 'zebra',
          'bear', 'wolf', 'fox', 'monkey', 'ape', 'gorilla',
          'panda', 'kangaroo', 'koala', 'penguin', 'dolphin',
          'whale', 'shark', 'snake', 'crocodile', 'turtle',
          'frog', 'butterfly', 'bee', 'spider', 'octopus',
          'rhino', 'hippo', 'cheetah', 'leopard', 'jaguar',
          'hyena', 'buffalo', 'antelope', 'deer', 'moose',
          'seal', 'otter', 'beaver', 'raccoon', 'squirrel',
          'rabbit', 'hamster', 'guinea pig', 'parrot', 'eagle',
          'owl', 'hawk', 'falcon', 'alligator', 'lizard',
          'iguana', 'chameleon', 'gecko', 'toad', 'salamander',
          'jellyfish', 'crab', 'lobster', 'shrimp', 'starfish',
        ],
        scopeBoundaryMessage: "Welcome! I'm your friendly Zookeeper 🐾 I specialize in animal facts...",
        disclaimer: "🐾 **Animal Care Note:** I am an AI animal advisor...",
      ),
    ];
  }

  // Default persona (first in list)
  static Persona getDefaultPersona() {
    return getPersonas().first;
  }

  // Get a summary of the persona's scope for display
  String getScopeSummary() {
    switch (id) {
      case 'anime':
        return 'anime recommendations, genres, studios, and Japanese animation';
      case 'webdev':
        return 'web development, coding, frameworks, and debugging';
      case 'artist':
        return 'art techniques, color theory, composition, and creative inspiration';
      case 'fitness':
        return 'workouts, nutrition, exercise form, and fitness goals';
      case 'zookeeper':
        return 'animal facts, habitats, pet care, and wildlife conservation';
      default:
        return description.toLowerCase();
    }
  }

  // Get the main focus area for conversational responses
  String getFocusArea() {
    switch (id) {
      case 'anime':
        return 'anime or manga';
      case 'webdev':
        return 'coding or web development';
      case 'artist':
        return 'art or creativity';
      case 'fitness':
        return 'fitness or health';
      case 'zookeeper':
        return 'animals or wildlife';
      default:
        return 'my area of expertise';
    }
  }
}