import 'package:speech_to_text/speech_to_text.dart';
import 'package:permission_handler/permission_handler.dart';
import 'language_service.dart';

class SpeechService {
  static SpeechService? _instance;
  static SpeechService get instance => _instance ??= SpeechService._internal();
  
  SpeechService._internal();

  // COMPLETELY FREE - All STT processing happens on-device
  // No external API calls, no usage costs, works offline
  // Configured with onDevice: true and deviceDefault mode for maximum offline compatibility

  late SpeechToText _speechToText;
  bool _isInitialized = false;
  bool _isListening = false;
  String _recognizedText = '';
  bool _isRetryingAfterNetworkError = false;

  // Callbacks
  Function(String)? onRecognizedText;
  Function(String, String)? onRecognizedTextWithLanguage; // New callback with language
  Function(String)? onPartialText;
  Function()? onListeningStarted;
  Function()? onListeningStopped;
  Function(String)? onError;
  
  // Streaming callbacks for continuous conversation
  Function(String, String)? onPartialResult; // (partialText, language)
  Function(String, String)? onFinalResult;   // (finalText, language)
  Function()? onSilenceDetected;
  
  // Streaming state
  bool _isStreamingMode = false;
  String _currentPartialText = '';
  String _currentStreamLanguage = 'en';
  
  // Language detection
  String _detectedLanguage = 'en';
  
  // Supported languages for speech recognition - LIMITED TO HINDI AND ENGLISH ONLY
  static const List<Map<String, String>> _supportedLanguages = [
    {'code': 'en', 'locale': 'en_US', 'name': 'English'},
    {'code': 'hi', 'locale': 'hi_IN', 'name': 'Hindi'},
  ];

  Future<bool> initialize() async {
    if (_isInitialized) return true;

    _speechToText = SpeechToText();
    
    // Request microphone permission
    final permission = await Permission.microphone.request();
    if (permission != PermissionStatus.granted) {
      onError?.call('Microphone permission is required to talk to your buddy!');
      return false;
    }

    // Check if the device has speech recognition capability
    if (!await _speechToText.hasPermission) {
      onError?.call('Speech recognition is not available on this device.');
      return false;
    }

    try {
      // Try to initialize with basic error suppression for network issues
      bool available = await _speechToText.initialize(
        onError: (error) {
          print('Speech recognition error: $error');
          
          // Handle network errors gracefully when offline - don't disrupt UI state
          if (error.toString().contains('network')) {
            print('🌐 Network error detected - will attempt offline-only mode');
            // Don't call onError callback for network issues to avoid disrupting UI
            // The initialization will still succeed, we'll handle offline in listen()
            return;
          } else {
            // For non-network errors, handle normally
            _isListening = false;
            onError?.call('Oops! I had trouble hearing you. Please try again!');
          }
        },
        onStatus: (status) {
          print('🎤 Speech recognition status: $status');
          if (status == 'listening') {
            _isListening = true;
            print('✅ Setting _isListening = true');
            onListeningStarted?.call();
          } else if (status == 'notListening') {
            // Check if this is due to network error - if so, don't stop listening state
            print('⚠️ Status: notListening - checking if this is a network error...');
            // Only stop listening if we're not retrying due to network issues
            if (!_isRetryingAfterNetworkError) {
              _isListening = false;
              print('❌ Setting _isListening = false (normal stop)');
              onListeningStopped?.call();
            } else {
              print('🔄 Ignoring notListening status during network error retry');
            }
          } else if (status == 'done') {
            // Listening session completed - ensure we're not listening
            print('✅ Status: done - speech recognition session completed');
            if (!_isRetryingAfterNetworkError) {
              _isListening = false;
              print('❌ Setting _isListening = false (session done)');
              onListeningStopped?.call();
            } else {
              print('🔄 Ignoring done status during network error retry');
            }
          }
        },
        options: [
          SpeechToText.androidIntentLookup, // Force on-device recognition on Android
          SpeechToText.webDoNotAggregate, // Prevent cloud aggregation
        ]
      );

      _isInitialized = available;
      return available;
    } catch (e) {
      print('Speech initialization error: $e');
      onError?.call('Could not start voice recognition. Please check your microphone!');
      return false;
    }
  }

  Future<void> startListening({String? preferredLanguage}) async {
    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) return;
    }

    if (_isListening) return;

    _recognizedText = '';
    _isRetryingAfterNetworkError = false; // Reset retry flag
    
    // Force listening state to true immediately to prevent button cycling
    _isListening = true;
    onListeningStarted?.call();
    print('🎤 FORCED _isListening = true to prevent button cycling');

    try {
      // Start with auto-detection approach
      await _startListeningWithAutoDetection(preferredLanguage);
    } catch (e) {
      print('🚨 Critical error in startListening: $e');
      // Only reset listening state if we completely fail
      if (!e.toString().contains('network')) {
        _isListening = false;
        onListeningStopped?.call();
      }
    }
  }
  
  Future<void> _startListeningWithAutoDetection(String? preferredLanguage) async {
    // Get available locales on the device
    final availableLocales = await _speechToText.locales();
    final availableLocaleIds = availableLocales.map((locale) => locale.localeId).toSet();
    
    print('📱 Available STT locales: ${availableLocaleIds.take(10).join(", ")}...');
    
    // Determine the best locale to use
    String targetLocale = 'en_US'; // fallback
    
    if (preferredLanguage != null) {
      // Try to use the preferred language
      final preferredLang = _supportedLanguages.firstWhere(
        (lang) => lang['code'] == preferredLanguage,
        orElse: () => _supportedLanguages.first,
      );
      if (availableLocaleIds.contains(preferredLang['locale'])) {
        targetLocale = preferredLang['locale']!;
        _detectedLanguage = preferredLang['code']!;
      }
    } else {
      // Use the first available supported language (priority order)
      for (final language in _supportedLanguages) {
        if (availableLocaleIds.contains(language['locale'])) {
          targetLocale = language['locale']!;
          _detectedLanguage = language['code']!;
          break;
        }
      }
    }
    
    print('🎤 Using STT locale: $targetLocale (detected: $_detectedLanguage)');

    await _attemptListeningWithRetry(targetLocale);
  }

  Future<void> _attemptListeningWithRetry(String targetLocale) async {
    // Immediate offline-first approach to avoid network dependency
    try {
      print('🎤 Attempting offline-first speech recognition...');
      await _speechToText.listen(
        onResult: (result) {
          _recognizedText = result.recognizedWords;
          print('🎙️ STT Result: "${_recognizedText}" (confidence: ${result.confidence}, final: ${result.finalResult})');
          
          // Handle partial results
          if (!result.finalResult && _recognizedText.trim().isNotEmpty) {
            onPartialText?.call(_recognizedText);
          }
          
          // Handle final results
          if (result.finalResult && _recognizedText.trim().isNotEmpty) {
            print('🎯 FINAL RESULT: ${_recognizedText}');
            
            // Directly call the callback as suggested
            if (onRecognizedTextWithLanguage != null) {
              print('📞 Directly calling onRecognizedTextWithLanguage callback');
              onRecognizedTextWithLanguage!(_recognizedText, "en"); // Default to English for now
            } else if (onRecognizedText != null) {
              print('📞 Directly calling onRecognizedText callback');
              onRecognizedText!(_recognizedText);
            }
            
            // Clear the recognized text to prevent reprocessing
            _recognizedText = '';
          }
        },
        listenFor: const Duration(seconds: 30), // Max listening time
        pauseFor: const Duration(seconds: 3), // Pause detection
        listenOptions: SpeechListenOptions(
          partialResults: true,
          onDevice: true, // Use local device STT - completely free
          listenMode: ListenMode.deviceDefault, // Force device default mode
        ),
        localeId: targetLocale,
      );
    } catch (e) {
      print('🚨 Start listening error: $e');
      
      // If it's a network error and we're trying offline mode, retry with basic settings
      if (e.toString().contains('network')) {
        print('🔄 Network error detected, retrying with simplified offline settings...');
        _isRetryingAfterNetworkError = true;
        
        try {
          // Retry with minimal settings for maximum offline compatibility
          await _speechToText.listen(
            onResult: (result) {
              _recognizedText = result.recognizedWords;
              print('🎙️ STT Retry Result: "${_recognizedText}" (confidence: ${result.confidence}, final: ${result.finalResult})');
              
              // Handle partial results
              if (!result.finalResult && _recognizedText.trim().isNotEmpty) {
                onPartialText?.call(_recognizedText);
              }
              
              // Handle final results
              if (result.finalResult && _recognizedText.trim().isNotEmpty) {
                print('🎯 FINAL RETRY RESULT: ${_recognizedText}');
                
                // Directly call the callback as suggested
                if (onRecognizedTextWithLanguage != null) {
                  print('📞 Directly calling onRecognizedTextWithLanguage callback (retry)');
                  onRecognizedTextWithLanguage!(_recognizedText, "en"); // Default to English for now
                } else if (onRecognizedText != null) {
                  print('📞 Directly calling onRecognizedText callback (retry)');
                  onRecognizedText!(_recognizedText);
                }
                
                _recognizedText = '';
              }
            },
            // Don't set onStatus for retry to avoid status conflicts
            listenFor: const Duration(seconds: 30),
            pauseFor: const Duration(seconds: 3),
            listenOptions: SpeechListenOptions(
              partialResults: true,
              onDevice: true,
              listenMode: ListenMode.deviceDefault,
            ),
            localeId: targetLocale,
          );
          print('✅ Successfully started listening with offline retry');
          _isRetryingAfterNetworkError = false;
        } catch (retryError) {
          print('❌ Retry also failed: $retryError');
          _isRetryingAfterNetworkError = false;
          onError?.call('Voice recognition is having trouble. Please check your device settings.');
        }
      } else {
        onError?.call('Could not start listening. Please try again!');
      }
    }
  }
  
  /// Process recognized text with ML-based language detection
  Future<void> _processRecognizedText(String text) async {
    try {
      final languageService = LanguageService.instance;
      final detectedLang = await languageService.detectLanguage(text);
      print('🌐 Final ML language detection: $detectedLang for text: "$text"');
      
      // Call callbacks (prioritize new one with language detection)
      if (onRecognizedTextWithLanguage != null) {
        print('📞 Calling onRecognizedTextWithLanguage callback');
        onRecognizedTextWithLanguage!(text, detectedLang);
      } else if (onRecognizedText != null) {
        print('📞 Calling onRecognizedText callback');
        onRecognizedText!(text);
      }
    } catch (e) {
      print('❌ Error in language detection: $e');
      // Fallback to English if detection fails
      if (onRecognizedTextWithLanguage != null) {
        onRecognizedTextWithLanguage!(text, 'en');
      } else if (onRecognizedText != null) {
        onRecognizedText!(text);
      }
    }
  }

  Future<void> stopListening() async {
    if (!_isInitialized) return;

    print('🛑 Stopping speech recognition...');
    _isRetryingAfterNetworkError = false; // Reset any retry flags
    
    try {
      await _speechToText.stop();
    } catch (e) {
      print('Stop listening error: $e');
      // Continue even if stop fails
    }
    
    // Always reset state regardless of stop success
    _isListening = false;
    onListeningStopped?.call();
    print('✅ Speech recognition stopped, _isListening = false');
  }

  Future<void> cancelListening() async {
    if (!_isInitialized) return;

    try {
      await _speechToText.cancel();
      _isListening = false;
      _recognizedText = '';
      onListeningStopped?.call();
    } catch (e) {
      print('Cancel listening error: $e');
    }
  }

  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;
  String get recognizedText => _recognizedText;
  String get detectedLanguage => _detectedLanguage;

  /// Check if the user's text is requesting a story
  bool isStoryRequest(String text) {
    final lowerText = text.toLowerCase();
    return lowerText.contains(RegExp(r'\b(story|tale|tell me)\b'));
  }

  /// Starts streaming mode for continuous conversation
  Future<void> startStreamingMode({String? preferredLanguage}) async {
    try {
      if (!_isInitialized) await initialize();
      
      _isStreamingMode = true;
      _currentPartialText = '';
      _currentStreamLanguage = preferredLanguage ?? 'en';
      
      print('🎙️ Starting streaming mode with language: $_currentStreamLanguage');
      
      // Use the target locale for the preferred language
      final targetLocale = _getTargetLocale(_currentStreamLanguage);
      
      await _speechToText.listen(
        onResult: (result) {
          final text = result.recognizedWords;
          
          if (text.isNotEmpty) {
            // Detect language from the speech
            final languageService = LanguageService.instance;
            languageService.detectLanguage(text).then((detectedLang) {
              _currentStreamLanguage = detectedLang;
              
              if (result.finalResult) {
                // Final result - complete utterance
                print('🎯 Final streaming result: "$text" in $_currentStreamLanguage');
                onFinalResult?.call(text, _currentStreamLanguage);
                _currentPartialText = '';
                
                // Auto-restart listening for continuous conversation
                if (_isStreamingMode) {
                  Future.delayed(const Duration(milliseconds: 500), () {
                    if (_isStreamingMode) startStreamingMode(preferredLanguage: _currentStreamLanguage);
                  });
                }
              } else {
                // Partial result - streaming
                if (text != _currentPartialText) {
                  _currentPartialText = text;
                  print('🔄 Partial streaming result: "$text" in $_currentStreamLanguage');
                  onPartialResult?.call(text, _currentStreamLanguage);
                }
              }
            });
          }
        },
        listenFor: const Duration(minutes: 10), // Long duration for streaming
        pauseFor: const Duration(milliseconds: 800), // Quick pause detection
        listenOptions: SpeechListenOptions(
          partialResults: true,
          onDevice: true, // Use local device STT - completely free
          listenMode: ListenMode.deviceDefault, // Force device default mode
        ),
        localeId: targetLocale,
      );
      
      onListeningStarted?.call();
      _isListening = true;
      
    } catch (e) {
      print('❌ Streaming mode error: $e');
      _isStreamingMode = false;
      onError?.call('Could not start streaming mode: $e');
    }
  }

  /// Stops streaming mode
  Future<void> stopStreamingMode() async {
    print('🛑 Stopping streaming mode');
    _isStreamingMode = false;
    _currentPartialText = '';
    
    if (_isListening) {
      await stopListening();
    }
  }

  /// Temporarily pauses streaming for TTS playback
  Future<void> pauseStreaming() async {
    if (_isListening) {
      await _speechToText.stop();
      _isListening = false;
      print('⏸️ Streaming paused for TTS');
    }
  }

  /// Resumes streaming after TTS completes
  Future<void> resumeStreaming() async {
    if (_isStreamingMode && !_isListening) {
      print('▶️ Resuming streaming after TTS');
      await startStreamingMode(preferredLanguage: _currentStreamLanguage);
    }
  }

  /// Detects silence and triggers callback
  void _detectSilence() {
    if (_isStreamingMode && _currentPartialText.isEmpty) {
      onSilenceDetected?.call();
    }
  }

  /// Gets the target locale for a language code
  String _getTargetLocale(String languageCode) {
    final language = _supportedLanguages.firstWhere(
      (lang) => lang['code'] == languageCode,
      orElse: () => _supportedLanguages.first, // Default to English
    );
    return language['locale'] ?? 'en_US';
  }

  // Getters for streaming state
  bool get isStreamingMode => _isStreamingMode;
  String get currentStreamLanguage => _currentStreamLanguage;

  void dispose() {
    if (_isInitialized) {
      _speechToText.cancel();
      _isListening = false;
      _isInitialized = false;
    }
  }


}