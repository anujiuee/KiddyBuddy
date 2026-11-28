import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/character.dart';
import '../models/message.dart';
import 'ai_service.dart';
import 'speech_service.dart';
import 'tts_service.dart';

/// Simplified full-duplex conversation service
/// Works with existing local STT/TTS without requiring WebSocket servers
class SimplifiedDuplexService {
  static SimplifiedDuplexService? _instance;
  static SimplifiedDuplexService get instance => _instance ??= SimplifiedDuplexService._internal();
  
  SimplifiedDuplexService._internal();

  final AIService _aiService = AIService();
  final SpeechService _speechService = SpeechService.instance;
  final TTSService _ttsService = TTSService.instance;

  bool _isActive = false;
  Character? _currentCharacter;
  String _currentLanguage = 'en';
  
  // Stream controllers for UI updates
  final StreamController<String> _transcriptionController = StreamController<String>.broadcast();
  final StreamController<String> _aiResponseController = StreamController<String>.broadcast();
  final StreamController<bool> _listeningStateController = StreamController<bool>.broadcast();
  final StreamController<bool> _speakingStateController = StreamController<bool>.broadcast();
  final StreamController<String> _errorController = StreamController<String>.broadcast();
  
  // Public streams
  Stream<String> get transcriptionStream => _transcriptionController.stream;
  Stream<String> get aiResponseStream => _aiResponseController.stream;
  Stream<bool> get listeningStateStream => _listeningStateController.stream;
  Stream<bool> get speakingStateStream => _speakingStateController.stream;
  Stream<String> get errorStream => _errorController.stream;
  
  // Conversation state
  List<String> _conversationHistory = [];
  bool _isProcessingAI = false;
  Timer? _silenceTimer;

  /// Start simplified full-duplex conversation
  Future<bool> startConversation(Character character, {String? preferredLanguage}) async {
    if (_isActive) return true;
    
    try {
      print('🎬 Starting simplified duplex conversation with ${character.name}');
      
      _currentCharacter = character;
      _currentLanguage = preferredLanguage ?? 'en';
      _isActive = true;
      _conversationHistory.clear();
      _isProcessingAI = false;
      
      // Initialize services
      await _speechService.initialize();
      await _ttsService.initialize();
      
      // Setup callbacks for continuous operation
      _setupSpeechCallbacks();
      _setupTTSCallbacks();
      
      // Start continuous listening
      await _startContinuousListening();
      
      // Send welcome message
      await _sendWelcomeMessage();
      
      print('✅ Simplified duplex conversation started');
      return true;
      
    } catch (e) {
      print('❌ Failed to start conversation: $e');
      _errorController.add('Failed to start conversation: $e');
      await stopConversation();
      return false;
    }
  }

  /// Stop conversation
  Future<void> stopConversation() async {
    if (!_isActive) return;
    
    print('🛑 Stopping simplified duplex conversation');
    
    _isActive = false;
    _isProcessingAI = false;
    
    // Cancel silence timer
    _silenceTimer?.cancel();
    _silenceTimer = null;
    
    // Stop services
    await _speechService.stopListening();
    await _ttsService.stop();
    
    // Reset state
    _currentCharacter = null;
    _conversationHistory.clear();
    _listeningStateController.add(false);
    _speakingStateController.add(false);
    
    print('✅ Conversation stopped');
  }

  /// Setup speech recognition callbacks for continuous operation
  void _setupSpeechCallbacks() {
    // Handle partial speech recognition
    _speechService.onPartialText = (partialText) {
      if (!_isActive) return;
      
      _transcriptionController.add(partialText);
      
      // Reset silence timer when user is speaking
      _resetSilenceTimer();
      
      print('🔄 Partial: "$partialText"');
    };

    // Handle final speech recognition with auto-restart
    _speechService.onRecognizedTextWithLanguage = (finalText, language) async {
      print('🎯 FINAL SPEECH CALLBACK TRIGGERED: "$finalText" ($language)');
      
      if (!_isActive || finalText.trim().isEmpty) {
        print('⚠️ Skipping AI processing: isActive=$_isActive, text="${finalText.trim()}"');
        return;
      }
      
      _currentLanguage = language;
      _transcriptionController.add(finalText);
      
      print('✅ Final: "$finalText" ($language)');
      
      // Add to conversation history
      _conversationHistory.add("User: $finalText");
      
      // Process AI response immediately (non-blocking)
      print('🚀 Triggering AI processing for: "$finalText"');
      _processAIResponseAsync(finalText);
      
      // Continue listening without pause
      _restartListening();
    };

    // Also set up the old callback as fallback
    _speechService.onRecognizedText = (finalText) async {
      print('🎯 OLD FINAL SPEECH CALLBACK TRIGGERED: "$finalText"');
      
      if (!_isActive || finalText.trim().isEmpty) {
        print('⚠️ Skipping AI processing (old callback): isActive=$_isActive, text="${finalText.trim()}"');
        return;
      }
      
      _transcriptionController.add(finalText);
      
      print('✅ Final (old callback): "$finalText"');
      
      // Add to conversation history
      _conversationHistory.add("User: $finalText");
      
      // Process AI response immediately (non-blocking)
      print('🚀 Triggering AI processing (old callback) for: "$finalText"');
      _processAIResponseAsync(finalText);
      
      // Continue listening without pause
      _restartListening();
    };

    // Handle listening state changes
    _speechService.onListeningStarted = () {
      _listeningStateController.add(true);
    };

    _speechService.onListeningStopped = () {
      _listeningStateController.add(false);
      
      // Auto-restart listening if still active
      if (_isActive && !_isProcessingAI) {
        _restartListening();
      }
    };

    _speechService.onError = (error) {
      print('🚨 Speech error: $error');
      _errorController.add('Speech error: $error');
      
      // Restart listening on error
      if (_isActive) {
        _restartListening();
      }
    };
  }

  /// Setup TTS callbacks
  void _setupTTSCallbacks() {
    _ttsService.onSpeechStarted = () {
      _speakingStateController.add(true);
    };

    _ttsService.onSpeechCompleted = () {
      _speakingStateController.add(false);
      
      // Resume listening after TTS completes
      if (_isActive && !_speechService.isListening) {
        _restartListening();
      }
    };
  }

  /// Start continuous speech recognition
  Future<void> _startContinuousListening() async {
    if (!_isActive) return;
    
    try {
      await _speechService.startListening(preferredLanguage: _currentLanguage);
      print('🎤 Continuous listening started');
    } catch (e) {
      print('❌ Error starting listening: $e');
      _errorController.add('Could not start listening: $e');
    }
  }

  /// Restart listening after a delay
  void _restartListening() {
    if (!_isActive) return;
    
    // Small delay to prevent rapid restarts
    Future.delayed(const Duration(milliseconds: 200), () {
      if (_isActive && !_speechService.isListening) {
        _startContinuousListening();
      }
    });
  }

  /// Process AI response asynchronously (non-blocking)
  void _processAIResponseAsync(String userText) {
    print('🎯 _processAIResponseAsync called with: "$userText"');
    
    if (_isProcessingAI) {
      print('⏳ AI already processing, skipping...');
      return;
    }
    
    _isProcessingAI = true;
    print('📝 Starting AI processing (_isProcessingAI = true)');
    
    // Process in background without blocking listening
    Future(() async {
      try {
        print('🤖 Processing AI response for: "$userText"');
        print('🔧 Character: ${_currentCharacter?.name}, Language: $_currentLanguage');
        
        final aiResult = await _aiService.getCharacterResponse(
          userMessage: userText,
          character: _currentCharacter!,
          conversationHistory: _conversationHistory,
        );
        
        final response = aiResult['response']!;
        final detectedLanguage = aiResult['detectedLanguage']!;
        
        // Update current language if AI detected a different one
        if (_currentLanguage != detectedLanguage) {
          print('🌐 SimplifiedDuplexService: Updating language from $_currentLanguage to $detectedLanguage');
          _currentLanguage = detectedLanguage;
        }
        
        print('🎉 AI Service returned response: "${response.length > 100 ? response.substring(0, 100) + "..." : response}"');
        print('🌐 AI detected language: $detectedLanguage');
        
        if (response.isNotEmpty && _isActive) {
          // Add to conversation history
          _conversationHistory.add("${_currentCharacter!.name}: $response");
          
          // Notify UI
          print('📢 Adding AI response to stream...');
          _aiResponseController.add(response);
          
          // Speak response with correct detected language
          print('🗣️ Starting TTS for response with language: $detectedLanguage');
          await _ttsService.speak(response, _currentCharacter!, detectedLanguage);
          
          print('✅ AI response completed: "$response"');
        } else {
          print('⚠️ Response empty or service inactive: response.length=${response.length}, _isActive=$_isActive');
        }
        
      } catch (e) {
        print('❌ Error processing AI response: $e');
        _errorController.add('AI processing error: $e');
      } finally {
        _isProcessingAI = false;
        print('📝 AI processing completed (_isProcessingAI = false)');
      }
    });
  }

  /// Send welcome message
  Future<void> _sendWelcomeMessage() async {
    if (_currentCharacter == null) return;
    
    final welcomeText = _getWelcomeMessage(_currentCharacter!);
    _conversationHistory.add("${_currentCharacter!.name}: $welcomeText");
    
    // Notify UI
    _aiResponseController.add(welcomeText);
    
    // Speak welcome message
    await _ttsService.speak(welcomeText, _currentCharacter!, _currentLanguage);
  }

  /// Get character-specific welcome message
  String _getWelcomeMessage(Character character) {
    if (character.id == 'sniffy') {
      return "Woof woof! Hi there! I'm Sniffy! Ready for a fun chat? Just start talking anytime!";
    } else if (character.id == 'luna') {
      return "Meow! Hi sweetie! I'm Luna! Let's have an amazing conversation! Feel free to speak whenever you want!";
    } else {
      return "Hi! I'm ready to chat! Just start talking and I'll respond!";
    }
  }

  /// Reset silence timer
  void _resetSilenceTimer() {
    _silenceTimer?.cancel();
    _silenceTimer = Timer(const Duration(seconds: 5), () {
      if (_isActive && !_speechService.isListening && !_ttsService.isSpeaking) {
        print('🔇 Silence detected, restarting listening...');
        _restartListening();
      }
    });
  }

  /// Manually send text message
  void sendTextMessage(String text) {
    if (_isActive && _currentCharacter != null) {
      _conversationHistory.add("User: $text");
      _transcriptionController.add(text);
      _processAIResponseAsync(text);
    }
  }

  /// Interrupt current TTS and resume listening
  Future<void> interruptTTS() async {
    if (_ttsService.isSpeaking) {
      print('🛑 Interrupting TTS');
      await _ttsService.stop();
      _isProcessingAI = false;
      
      if (_isActive) {
        _restartListening();
      }
    }
  }

  // Getters
  bool get isActive => _isActive;
  bool get isListening => _speechService.isListening;
  bool get isSpeaking => _ttsService.isSpeaking;
  bool get isProcessingAI => _isProcessingAI;
  Character? get currentCharacter => _currentCharacter;
  String get currentLanguage => _currentLanguage;
  List<String> get conversationHistory => List.unmodifiable(_conversationHistory);

  /// Dispose resources
  void dispose() {
    stopConversation();
    _silenceTimer?.cancel();
    _transcriptionController.close();
    _aiResponseController.close();
    _listeningStateController.close();
    _speakingStateController.close();
    _errorController.close();
  }
}
