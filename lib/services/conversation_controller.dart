import 'dart:async';
import '../models/character.dart';
import '../models/message.dart';
import 'ai_service.dart';
import 'speech_service.dart';
import 'tts_service.dart';

/// Manages the two-way streaming voice conversation loop
class ConversationController {
  static ConversationController? _instance;
  static ConversationController get instance => _instance ??= ConversationController._internal();
  
  ConversationController._internal();

  final AIService _aiService = AIService();
  final SpeechService _speechService = SpeechService.instance;
  final TTSService _ttsService = TTSService.instance;

  bool _isActive = false;
  bool _isProcessingResponse = false;
  Character? _currentCharacter;
  String _currentLanguage = 'en';
  List<String> _conversationHistory = [];
  
  // Stream controllers for UI updates
  final StreamController<String> _partialTextController = StreamController<String>.broadcast();
  final StreamController<String> _finalTextController = StreamController<String>.broadcast();
  final StreamController<String> _aiResponseController = StreamController<String>.broadcast();
  final StreamController<bool> _listeningStateController = StreamController<bool>.broadcast();
  final StreamController<bool> _speakingStateController = StreamController<bool>.broadcast();
  
  // Public streams for UI to listen to
  Stream<String> get partialTextStream => _partialTextController.stream;
  Stream<String> get finalTextStream => _finalTextController.stream;
  Stream<String> get aiResponseStream => _aiResponseController.stream;
  Stream<bool> get listeningStateStream => _listeningStateController.stream;
  Stream<bool> get speakingStateStream => _speakingStateController.stream;

  // Callbacks for additional functionality
  Function(Message)? onMessageAdded;
  Function(String)? onError;

  /// Starts the continuous conversation loop
  Future<void> startConversation(Character character, {String? preferredLanguage}) async {
    if (_isActive) return;
    
    print('🎬 Starting streaming conversation with ${character.name}');
    
    _isActive = true;
    _currentCharacter = character;
    _currentLanguage = preferredLanguage ?? 'en';
    _conversationHistory.clear();
    _isProcessingResponse = false;
    
    // Initialize services
    await _speechService.initialize();
    await _ttsService.initialize();
    
    // Set up callbacks
    _setupSpeechCallbacks();
    _setupTTSCallbacks();
    
    // Start listening
    _startListening();
    
    // Send welcome message
    await _sendWelcomeMessage();
  }

  /// Stops the conversation loop
  Future<void> stopConversation() async {
    if (!_isActive) return;
    
    print('🛑 Stopping streaming conversation');
    
    _isActive = false;
    _isProcessingResponse = false;
    
    // Stop all services
    await _speechService.stopStreamingMode();
    await _ttsService.stop();
    
    // Clear state
    _currentCharacter = null;
    _conversationHistory.clear();
    
    // Notify UI
    _listeningStateController.add(false);
    _speakingStateController.add(false);
  }

  /// Toggles the conversation (start/stop)
  Future<void> toggleConversation(Character character, {String? preferredLanguage}) async {
    if (_isActive) {
      await stopConversation();
    } else {
      await startConversation(character, preferredLanguage: preferredLanguage);
    }
  }

  void _setupSpeechCallbacks() {
    // Partial speech results
    _speechService.onPartialResult = (partialText, language) {
      if (!_isActive || _isProcessingResponse) return;
      
      _currentLanguage = language;
      _partialTextController.add(partialText);
      print('🔄 Partial: "$partialText" ($_currentLanguage)');
    };

    // Final speech results
    _speechService.onFinalResult = (finalText, language) async {
      if (!_isActive || _isProcessingResponse) return;
      
      _currentLanguage = language;
      _finalTextController.add(finalText);
      
      print('✅ Final: "$finalText" ($_currentLanguage)');
      
      // Add user message to history
      _conversationHistory.add("User: $finalText");
      onMessageAdded?.call(Message.user(finalText));
      
      // Process the response
      await _processUserInput(finalText);
    };

    // Speech state changes
    _speechService.onListeningStarted = () {
      _listeningStateController.add(true);
    };

    _speechService.onListeningStopped = () {
      _listeningStateController.add(false);
    };

    _speechService.onError = (error) {
      onError?.call(error);
    };
  }

  void _setupTTSCallbacks() {
    _ttsService.onSpeechStarted = () {
      _speakingStateController.add(true);
    };

    _ttsService.onSpeechCompleted = () {
      _speakingStateController.add(false);
      // Resume listening after TTS completes
      if (_isActive && !_isProcessingResponse) {
        _resumeListening();
      }
    };
  }

  void _startListening() async {
    if (!_isActive) return;
    
    try {
      await _speechService.startStreamingMode(preferredLanguage: _currentLanguage);
    } catch (e) {
      print('Error starting listening: $e');
      onError?.call('Could not start listening: $e');
    }
  }

  void _resumeListening() async {
    if (!_isActive) return;
    
    // Small delay to ensure TTS has fully stopped
    await Future.delayed(const Duration(milliseconds: 300));
    
    if (_isActive && !_isProcessingResponse) {
      print('▶️ Resuming listening after TTS');
      _startListening();
    }
  }

  Future<void> _processUserInput(String userText) async {
    if (!_isActive || _isProcessingResponse) return;
    
    _isProcessingResponse = true;
    
    try {
      // Pause listening while processing
      await _speechService.pauseStreaming();
      
      // Start streaming AI response
      _ttsService.startStreaming(_currentCharacter!, _currentLanguage);
      
      String fullResponse = '';
      
      // Get streaming response from AI
      await for (final chunk in _aiService.getCharacterResponseStream(
        userMessage: userText,
        character: _currentCharacter!,
        conversationHistory: _conversationHistory,
      )) {
        if (!_isActive) break;
        
        fullResponse += chunk;
        _aiResponseController.add(chunk);
        
        // Speak partial chunks
        await _ttsService.speakPartial(chunk, _currentCharacter!, _currentLanguage);
      }
      
      // End streaming and speak any remaining content
      await _ttsService.endStreaming();
      
      // Add AI response to history
      if (fullResponse.isNotEmpty) {
        _conversationHistory.add("${_currentCharacter!.name}: $fullResponse");
        onMessageAdded?.call(Message.character(fullResponse, _currentCharacter!.id));
      }
      
    } catch (e) {
      print('Error processing user input: $e');
      onError?.call('Error processing response: $e');
    } finally {
      _isProcessingResponse = false;
    }
  }

  Future<void> _sendWelcomeMessage() async {
    if (_currentCharacter == null) return;
    
    final welcomeText = _getWelcomeMessage(_currentCharacter!);
    _conversationHistory.add("${_currentCharacter!.name}: $welcomeText");
    
    // Add to UI
    onMessageAdded?.call(Message.character(welcomeText, _currentCharacter!.id));
    _aiResponseController.add(welcomeText);
    
    // Speak welcome message
    await _ttsService.speak(welcomeText, _currentCharacter!, _currentLanguage);
  }

  String _getWelcomeMessage(Character character) {
    if (character.id == 'sniffy') {
      return "Woof woof! Hi! I'm Sniffy! Ready for a fun chat? Just start talking!";
    } else if (character.id == 'luna') {
      return "Meow! Hi there! I'm Luna! Let's have an amazing conversation together!";
    } else {
      return "Hi! Ready to chat? Just start talking and I'll respond!";
    }
  }

  /// Manual interrupt for when user starts speaking during TTS
  Future<void> interruptTTS() async {
    if (_ttsService.isSpeaking || _ttsService.isStreaming) {
      print('🛑 User interrupted TTS');
      await _ttsService.interrupt();
      _isProcessingResponse = false;
      
      if (_isActive) {
        _resumeListening();
      }
    }
  }

  // Getters for current state
  bool get isActive => _isActive;
  bool get isProcessingResponse => _isProcessingResponse;
  Character? get currentCharacter => _currentCharacter;
  String get currentLanguage => _currentLanguage;
  List<String> get conversationHistory => List.unmodifiable(_conversationHistory);

  void dispose() {
    _partialTextController.close();
    _finalTextController.close();
    _aiResponseController.close();
    _listeningStateController.close();
    _speakingStateController.close();
  }
}

