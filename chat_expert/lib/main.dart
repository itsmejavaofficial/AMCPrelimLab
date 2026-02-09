import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';  // For persistent theme storage

import './screens/chat_screen.dart';
import './widgets/persona_selection.dart';
import './models/persona_model.dart';

// Main application entry point
void main() async {
  WidgetsFlutterBinding.ensureInitialized();  // Required for async main
  final prefs = await SharedPreferences.getInstance();  // Load shared preferences
  final savedTheme = prefs.getString('theme_mode') ?? 'system';  // Get saved theme or default

  runApp(MyApp(initialThemeMode: _themeModeFromString(savedTheme)));
}

// Converts string theme mode to ThemeMode enum
ThemeMode _themeModeFromString(String value) {
  switch (value) {
    case 'light':
      return ThemeMode.light;
    case 'dark':
      return ThemeMode.dark;
    default:
      return ThemeMode.system;
  }
}

class MyApp extends StatefulWidget {
  final ThemeMode initialThemeMode;

  const MyApp({super.key, required this.initialThemeMode});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late ThemeMode _themeMode;  // Current theme mode

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialThemeMode;  // Initialize with saved theme
  }

  // Changes theme and saves to shared preferences
  Future<void> _setThemeMode(ThemeMode mode) async {
    setState(() => _themeMode = mode);  // Update UI
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode', mode.name);  // Persist preference
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Multi-Persona AI Chat',
      debugShowCheckedModeBanner: false,

      // ── Light theme configuration ───────────────────────────────────────
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,  // Base color for theme generation
          brightness: Brightness.light,
        ),
        useMaterial3: true,  // Use Material 3 design system
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.teal[600],
          foregroundColor: Colors.white,
        ),
        cardColor: Colors.white,
        scaffoldBackgroundColor: null, // uses colorScheme background
      ),

      // ── Dark theme configuration ────────────────────────────────────────
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.teal[800],
          foregroundColor: Colors.white,
        ),
        cardColor: Colors.grey[900],
        scaffoldBackgroundColor: null,
      ),

      themeMode: _themeMode,  // Current theme mode (light/dark/system)

      // Home screen with theme switching capability
      home: HomeScreen(
        themeMode: _themeMode,
        onThemeChanged: _setThemeMode,
      ),
    );
  }
}

// Home screen widget with persona selection and theme toggle
class HomeScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;  // Callback for theme changes

  const HomeScreen({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Persona? _selectedPersona;  // Last selected persona

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;  // Current theme detection

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [Colors.teal.shade900, Colors.grey.shade900]  // Dark theme gradient
                : [Colors.teal.shade100, Colors.white],         // Light theme gradient
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // App icon
              Icon(
                Icons.smart_toy,
                size: 100,
                color: isDark ? Colors.teal[300] : Colors.teal[600],
              ),
              const SizedBox(height: 20),
              // App title
              Text(
                'Multi-Persona AI Chat',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.teal[200] : Colors.teal[800],
                ),
              ),
              const SizedBox(height: 10),
              // App subtitle
              Text(
                'Choose from 5 specialized AI personas',
                style: TextStyle(
                  fontSize: 18,
                  color: isDark ? Colors.teal[300] : Colors.teal[600],
                ),
              ),
              const SizedBox(height: 40),

              // Start button - opens persona selection
              ElevatedButton.icon(
                onPressed: () async {
                  // Navigate to persona selection and get result
                  final selectedPersona = await Navigator.push<Persona>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PersonaSelectionScreen(
                        initialPersona: _selectedPersona,
                        isFromHomeScreen: true,
                        onPersonaSelected: (newPersona) {  },
                      ),
                    ),
                  );

                  if (selectedPersona == null) return;  // User cancelled

                  setState(() => _selectedPersona = selectedPersona);  // Save selection

                  // Navigate to chat screen with selected persona
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(initialPersona: selectedPersona),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal[600],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.chat),
                label: const Text(
                  'Start Chatting',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),

              const SizedBox(height: 32),

              // Theme switcher row
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isDark ? Icons.dark_mode : Icons.light_mode,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isDark ? 'Dark Mode' : 'Light Mode',
                    style: TextStyle(
                      fontSize: 16,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Switch(
                    value: isDark,
                    onChanged: (value) {
                      // Toggle between dark and light mode
                      widget.onThemeChanged(value ? ThemeMode.dark : ThemeMode.light);
                    },
                    activeColor: Colors.teal[300],
                    inactiveThumbColor: Colors.teal[700],
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Persona chips showing available personas
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  _buildPersonaChip('🎌 Anime Expert', Colors.pink),
                  _buildPersonaChip('👨‍💻 WebDev Mentor', Colors.blue),
                  _buildPersonaChip('🎨 Creative Artist', Colors.purple),
                  _buildPersonaChip('💪 Fitness Coach', Colors.green),
                  _buildPersonaChip('🐾 Zookeeper', Colors.orange),
                ],
              ),

              const SizedBox(height: 32),

              // Info box about disclaimers
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.symmetric(horizontal: 40),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.grey[850]!.withOpacity(0.8)
                      : Colors.white.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? Colors.teal[700]! : Colors.teal[200]!,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: isDark ? Colors.teal[300] : Colors.teal,
                      size: 24,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'All personas now include relevant disclaimers',
                      style: TextStyle(
                        color: isDark ? Colors.teal[200] : Colors.teal[800],
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Look for the ℹ️ icon to toggle disclaimers',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.teal[300] : Colors.teal[600],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper to create persona chips
  Widget _buildPersonaChip(String text, Color color) {
    return Chip(
      label: Text(text, style: const TextStyle(color: Colors.white)),
      backgroundColor: color,
    );
  }
}