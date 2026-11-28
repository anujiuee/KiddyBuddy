import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/app_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/character_selection_screen.dart';
import 'screens/chat_screen.dart';
import 'services/language_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Remove blocking language service initialization - will initialize when needed
  // This improves app startup time significantly
  
  runApp(const NoorKuApp());
}

class NoorKuApp extends StatelessWidget {
  const NoorKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => AppProvider()..initialize(),
      child: MaterialApp(
        title: 'NoorKu',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.purple,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6B73FF),
            brightness: Brightness.light,
          ),
          useMaterial3: true,
          fontFamily: 'Comic Sans MS', // Child-friendly font
          textTheme: const TextTheme(
            headlineLarge: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Color(0xFF4A4A4A),
            ),
            headlineMedium: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: Color(0xFF4A4A4A),
            ),
            bodyLarge: TextStyle(
              fontSize: 18,
              color: Color(0xFF666666),
            ),
            bodyMedium: TextStyle(
              fontSize: 16,
              color: Color(0xFF666666),
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6B73FF),
              foregroundColor: Colors.white,
              textStyle: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 32,
                vertical: 16,
              ),
            ),
          ),
        ),
        home: const AppRouter(),
      ),
    );
  }
}

class AppRouter extends StatefulWidget {
  const AppRouter({super.key});

  @override
  State<AppRouter> createState() => _AppRouterState();
}

class _AppRouterState extends State<AppRouter> {
  bool _showSplash = true;
  bool _showCharacterSelection = false;

  @override
  void initState() {
    super.initState();
    // Remove auto-navigation - user must click to proceed
  }
  
  void _proceedToApp() {
    setState(() {
      _showSplash = false;
      _showCharacterSelection = true;
    });
  }

  void _proceedToChat() {
    setState(() {
      _showCharacterSelection = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return SplashScreen(onEnterPressed: _proceedToApp);
    }

    if (_showCharacterSelection) {
      return CharacterSelectionScreen(onCharacterSelected: _proceedToChat);
    }

    return const ChatScreen();
  }
}
