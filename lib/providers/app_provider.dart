import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/character.dart';
import '../models/message.dart';
import '../services/ai_service.dart';
import '../services/tts_service.dart';
import '../services/speech_service.dart';
import '../services/language_service.dart';

class AppProvider extends ChangeNotifier {
  // Current state
  Character? _selectedCharacter;
  final List<Message> _messages = [];
  bool _isLoading = false;
  bool _isListening = false;
  bool _isSpeaking = false;
  String _currentUserInput = '';
  bool _isFirstLaunch = true;
  bool _isRealtimeModeActive = false;

  // Services
  final AIService _aiService = AIService();
  final TTSService _ttsService = TTSService.instance;
  final SpeechService _speechService = SpeechService.instance;
  final LanguageService _languageService = LanguageService.instance;

  // Current detected language
  String _currentLanguage = 'en';

  // Getters
  Character? get selectedCharacter => _selectedCharacter;
  List<Message> get messages => List.unmodifiable(_messages);
  bool get isLoading => _isLoading;
  bool get isListening => _isListening;
  bool get isSpeaking => _isSpeaking;
  String get currentUserInput => _currentUserInput;
  bool get isFirstLaunch => _isFirstLaunch;
  bool get hasSelectedCharacter => _selectedCharacter != null;
  String get currentLanguage => _currentLanguage;
  String get currentLanguageName => _languageService.getLanguageName(_currentLanguage);
  bool get isRealtimeModeActive => _isRealtimeModeActive;

  Future<void> initialize() async {
    await _loadSettings();
    await _initializeServices();
    notifyListeners();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final characterId = prefs.getString('selected_character');
      _isFirstLaunch = prefs.getBool('is_first_launch') ?? true;

      if (characterId != null) {
        _selectedCharacter = Character.getAllCharacters()
            .firstWhere((char) => char.id == characterId,
                orElse: () => Character.getAllCharacters().first);
      }
    } catch (e) {
      print('Error loading settings: $e');
    }
  }

  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_selectedCharacter != null) {
        await prefs.setString('selected_character', _selectedCharacter!.id);
      }
      await prefs.setBool('is_first_launch', false);
    } catch (e) {
      print('Error saving settings: $e');
    }
  }

  Future<void> _initializeServices() async {
    // Initialize TTS service
    await _ttsService.initialize();

    // Initialize Speech service with callbacks
    _speechService.onRecognizedText = null; // Disable old callback to prevent duplicates
    _speechService.onRecognizedTextWithLanguage = _onSpeechRecognizedWithLanguage;
    _speechService.onPartialText = _onPartialSpeechRecognized;
    _speechService.onListeningStarted = () {
      _isListening = true;
      notifyListeners();
    };
    _speechService.onListeningStopped = () {
      _isListening = false;
      notifyListeners();
    };
    _speechService.onError = _onSpeechError;

    await _speechService.initialize();
  }

  Future<void> selectCharacter(Character character) async {
    _selectedCharacter = character;
    _messages.clear();
    _isFirstLaunch = false;
    
    // Add welcome message from character with completed status
    final welcomeMessage = Message.character(
      _getWelcomeMessage(character),
      character.id,
    ).copyWith(status: MessageStatus.completed);
    _messages.add(welcomeMessage);

    // Save selection
    await _saveSettings();
    notifyListeners();
    
    // Speak the welcome message
    await _speakMessage(welcomeMessage);
  }

  Future<void> selectCharacterById(String characterId) async {
    final character = Character.getAllCharacters()
        .firstWhere((char) => char.id == characterId,
            orElse: () => Character.getAllCharacters().first);
    await selectCharacter(character);
  }

  String _getWelcomeMessage(Character character) {
    if (character.id == 'sniffy') {
      return "Woof woof! Hi! I'm Sniffy! Wanna play and have fun? Yay!";
    } else if (character.id == 'luna') {
      return "Meow! Hi there! I'm Luna! I know cool things! Wanna learn? Meow!";
    } else {
      return "Hi there! Ready to chat and have some fun?";
    }
  }

  Future<void> startListening() async {
    if (_isListening || _isSpeaking || _isRealtimeModeActive) return;

    await _speechService.startListening();
  }

  Future<void> stopListening() async {
    if (!_isListening) return;

    await _speechService.stopListening();
  }


  
  Future<void> _onSpeechRecognizedWithLanguage(String text, String detectedLanguage) async {
    if (text.trim().isEmpty) return;

    print('🎤 Speech recognized: "$text" in language: $detectedLanguage');
    
    // Update detected language
    _currentLanguage = detectedLanguage;

    _currentUserInput = '';
    notifyListeners();

    // Add user message
    final userMessage = Message.user(text);
    _messages.add(userMessage);
    notifyListeners();

    // Get AI response with detected language
    await _getAIResponse(text);
  }

  void _onPartialSpeechRecognized(String text) {
    _currentUserInput = text;
    notifyListeners();
  }

  void _onSpeechError(String error) {
    _currentUserInput = '';
    
    // Don't add error messages for network/offline issues - they're handled gracefully
    if (!error.toLowerCase().contains('network') && 
        !error.toLowerCase().contains('offline') && 
        !error.toLowerCase().contains('working offline')) {
      
      // Add error message only for genuine speech recognition issues
      if (_selectedCharacter != null) {
        final errorMessage = Message.character(
          "Oops! I didn't catch that. Could you try again?",
          _selectedCharacter!.id,
        );
        _messages.add(errorMessage);
      }
    }
    notifyListeners();
  }

  Future<void> _getAIResponse(String userText) async {
    if (_selectedCharacter == null) return;

    // Language is already detected from speech service
    final languageName = _languageService.getLanguageName(_currentLanguage);
    print('🌐 Using detected language: $languageName ($_currentLanguage) for AI response');

    _isLoading = true;
    notifyListeners();

    try {
      String response;

      // Check if it's a story request
      if (_speechService.isStoryRequest(userText)) {
        print('Requesting story from AI for user text: "$userText"');
        response = await _aiService.generateStory(
          character: _selectedCharacter!,
          userRequest: userText,
        );
        print('Story response received: ${response.substring(0, response.length > 100 ? 100 : response.length)}...');
      } else {
        // Get conversation history
        final history = _messages
            .where((msg) => msg.type != MessageType.system)
            .map((msg) => msg.text)
            .toList();

        print('Requesting AI response for: "$userText"');
        final aiResult = await _aiService.getCharacterResponse(
          userMessage: userText,
          character: _selectedCharacter!,
          conversationHistory: history,
        );
        response = aiResult['response']!;
        
        // Update current language based on AI detection
        final aiDetectedLanguage = aiResult['detectedLanguage']!;
        if (_currentLanguage != aiDetectedLanguage) {
          print('🌐 Updating language from $_currentLanguage to $aiDetectedLanguage based on AI detection');
          _currentLanguage = aiDetectedLanguage;
        }
        
        print('AI response received: ${response.substring(0, response.length > 100 ? 100 : response.length)}...');
      }

      // Add AI response message with completed status
      final aiMessage = Message.character(response, _selectedCharacter!.id).copyWith(
        status: MessageStatus.completed,
      );
      _messages.add(aiMessage);
      print('Added AI message to list. Total messages: ${_messages.length}');
      print('AI message content: "${aiMessage.text}"');
      print('AI message status: ${aiMessage.status}');
      notifyListeners();

      // Speak the response
      await _speakMessage(aiMessage);

    } catch (e) {
      print('Error getting AI response: $e');
      
      // Better error message for offline/network issues
      String errorText;
      if (e.toString().toLowerCase().contains('network') || 
          e.toString().toLowerCase().contains('internet') ||
          e.toString().toLowerCase().contains('connection') ||
          e.toString().toLowerCase().contains('failed host lookup')) {
        errorText = "I can hear you perfectly! But I need internet to think of responses. I'll be here when you're back online! 🌐";
      } else {
        errorText = "Sorry, I'm having trouble thinking right now. Can you ask me again?";
      }
      
      final errorMessage = Message.character(
        errorText,
        _selectedCharacter!.id,
      );
      _messages.add(errorMessage);
      notifyListeners();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _speakMessage(Message message) async {
    if (message.type != MessageType.character || _selectedCharacter == null) return;

    _isSpeaking = true;
    notifyListeners();

    try {
      await _ttsService.speak(message.text, _selectedCharacter!, _currentLanguage);
    } catch (e) {
      print('Error speaking message: $e');
    } finally {
      _isSpeaking = false;
      notifyListeners();
    }
  }

  Future<void> stopSpeaking() async {
    await _ttsService.stop();
    _isSpeaking = false;
    notifyListeners();
  }

  Future<void> sendTextMessage(String text) async {
    if (text.trim().isEmpty || _selectedCharacter == null) return;

    // Add user message
    final userMessage = Message.user(text);
    _messages.add(userMessage);
    notifyListeners();

    // Get AI response
    await _getAIResponse(text);
  }

  Future<void> clearConversation({bool speakWelcome = true}) async {
    _messages.clear();
    if (_selectedCharacter != null) {
      final welcomeMessage = Message.character(
        _getWelcomeMessage(_selectedCharacter!),
        _selectedCharacter!.id,
      ).copyWith(status: MessageStatus.completed);
      _messages.add(welcomeMessage);
      
      // Speak welcome message if requested
      if (speakWelcome) {
        await _speakMessage(welcomeMessage);
      }
    }
    notifyListeners();
  }

  Future<void> requestStory() async {
    if (_selectedCharacter == null) return;

    final storyRequestMessage = Message.user("Please tell me a story!");
    _messages.add(storyRequestMessage);
    notifyListeners();

    await _getAIResponse("Please tell me a story!");
  }

  /// Add message directly to the chat (for real-time conversation)
  void addMessageDirectly(Message message) {
    _messages.add(message);
    notifyListeners();
  }

  /// Enable realtime mode (disables AppProvider speech handling)
  void enableRealtimeMode() {
    _isRealtimeModeActive = true;
    // Stop any active speech recognition
    if (_isListening) {
      stopListening();
    }
    notifyListeners();
  }

  /// Disable realtime mode (re-enables AppProvider speech handling)
  void disableRealtimeMode() {
    _isRealtimeModeActive = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _ttsService.dispose();
    _speechService.dispose();
    super.dispose();
  }
}