import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/character.dart';

class TTSService {
  static TTSService? _instance;
  static TTSService get instance => _instance ??= TTSService._internal();
  
  TTSService._internal();

  late FlutterTts _flutterTts;
  bool _isInitialized = false;
  bool _isSpeaking = false;
  bool _isStreaming = false;
  String _currentStreamBuffer = '';
  Character? _currentCharacter;
  String? _currentLanguage;
  
  // Callbacks for streaming conversation
  VoidCallback? onSpeechCompleted;
  VoidCallback? onSpeechStarted;

  Future<void> initialize() async {
    if (_isInitialized) return;

    _flutterTts = FlutterTts();
    
    // Configure TTS settings for children - default child-friendly settings
    await _flutterTts.setSpeechRate(0.5); // Clear but not too slow
    await _flutterTts.setVolume(0.8); // Clear volume
    await _flutterTts.setPitch(1.3); // Higher pitch for child-like, friendly voice

    // Set up callbacks
    _flutterTts.setStartHandler(() {
      _isSpeaking = true;
      onSpeechStarted?.call();
    });

    _flutterTts.setCompletionHandler(() {
      _isSpeaking = false;
      onSpeechCompleted?.call();
    });

    _flutterTts.setErrorHandler((message) {
      print('TTS Error: $message');
      _isSpeaking = false;
      onSpeechCompleted?.call();
    });

    _isInitialized = true;
  }

  Future<void> speak(String text, Character character, [String? detectedLanguage]) async {
    try {
      if (!_isInitialized) await initialize();
      
      print('🗣️ TTS starting to speak: "${text.substring(0, text.length > 50 ? 50 : text.length)}..."');

      // Only stop if currently speaking something else
      if (_isSpeaking) {
        print('🛑 Stopping current TTS to speak new message');
        await stop();
        // Small delay to ensure stop completes
        await Future.delayed(const Duration(milliseconds: 100));
      }

      // Configure voice based on character and language
      await _configureVoiceForCharacter(character, detectedLanguage);

      // Clean text for better TTS with character-specific enhancements
      final cleanedText = _enhanceTextForCharacter(text, character);
      
      // Special handling for Luna to prevent voice breaking
      if (character.id == 'luna') {
        await _speakWithStabilityEnhancement(cleanedText);
      } else {
        print('🎵 TTS speaking enhanced text: "$cleanedText"');
        await _flutterTts.speak(cleanedText);
      }
    } catch (e) {
      print('TTS Error (continuing without speech): $e');
      _isSpeaking = false;
      // Don't throw error - app should continue working even if TTS fails
    }
  }

  Future<void> stop() async {
    if (_isInitialized) {
      await _flutterTts.stop();
      _isSpeaking = false;
      _isStreaming = false;
      _currentStreamBuffer = '';
    }
  }

  /// Speaks partial text chunks for streaming conversation
  Future<void> speakPartial(String partialText, Character character, [String? detectedLanguage]) async {
    try {
      if (!_isInitialized) await initialize();
      
      // Store current character and language for streaming
      _currentCharacter = character;
      _currentLanguage = detectedLanguage;
      
      // Add to buffer
      _currentStreamBuffer += partialText;
      
      // Configure voice if not already set for this character/language
      await _configureVoiceForCharacter(character, detectedLanguage);
      
      // Check if we have enough content to speak (complete sentence or clause)
      if (_shouldSpeakBuffer()) {
        final textToSpeak = _extractSpeakableText();
        if (textToSpeak.isNotEmpty) {
          print('🎵 TTS speaking partial: "$textToSpeak"');
          await _flutterTts.speak(_cleanTextForTTS(textToSpeak));
        }
      }
    } catch (e) {
      print('TTS Partial Error: $e');
    }
  }

  /// Starts streaming mode for continuous partial speaking
  void startStreaming(Character character, [String? detectedLanguage]) {
    _isStreaming = true;
    _currentCharacter = character;
    _currentLanguage = detectedLanguage;
    _currentStreamBuffer = '';
  }

  /// Ends streaming mode and speaks any remaining buffer
  Future<void> endStreaming() async {
    if (_isStreaming && _currentStreamBuffer.isNotEmpty) {
      final remaining = _currentStreamBuffer.trim();
      if (remaining.isNotEmpty) {
        print('🎵 TTS speaking final buffer: "$remaining"');
        await _flutterTts.speak(_cleanTextForTTS(remaining));
      }
    }
    _isStreaming = false;
    _currentStreamBuffer = '';
  }

  /// Checks if buffer has enough content to speak
  bool _shouldSpeakBuffer() {
    if (_currentStreamBuffer.length < 20) return false; // Minimum length
    
    // Look for natural breaking points
    final breakPoints = ['.', '!', '?', ',', ';', '\n'];
    return breakPoints.any((point) => _currentStreamBuffer.contains(point));
  }

  /// Extracts speakable text from buffer and updates buffer
  String _extractSpeakableText() {
    if (_currentStreamBuffer.isEmpty) return '';
    
    // Find the last complete sentence or clause
    final breakPoints = ['.', '!', '?'];
    int lastBreakIndex = -1;
    
    for (final point in breakPoints) {
      final index = _currentStreamBuffer.lastIndexOf(point);
      if (index > lastBreakIndex) {
        lastBreakIndex = index;
      }
    }
    
    // If no sentence break, look for comma or semicolon
    if (lastBreakIndex == -1) {
      final clauseBreaks = [',', ';'];
      for (final point in clauseBreaks) {
        final index = _currentStreamBuffer.lastIndexOf(point);
        if (index > lastBreakIndex && index > _currentStreamBuffer.length * 0.6) {
          lastBreakIndex = index;
        }
      }
    }
    
    if (lastBreakIndex > 0) {
      final textToSpeak = _currentStreamBuffer.substring(0, lastBreakIndex + 1);
      _currentStreamBuffer = _currentStreamBuffer.substring(lastBreakIndex + 1);
      return textToSpeak;
    }
    
    return '';
  }

  /// Interrupts current speech (for when user starts speaking)
  Future<void> interrupt() async {
    if (_isSpeaking || _isStreaming) {
      print('🛑 TTS interrupted by user speech');
      await stop();
    }
  }

  bool get isSpeaking => _isSpeaking;
  bool get isStreaming => _isStreaming;

  Future<void> _configureVoiceForCharacter(Character character, [String? detectedLanguage]) async {
    detectedLanguage ??= 'en';
    
    // Get specific voice configuration for language and character
    final voiceConfig = _getVoiceConfiguration(detectedLanguage, character);
    
    // Set language first
    await _flutterTts.setLanguage(voiceConfig['languageCode']);
    
    // Try to set specific voice if available
    if (voiceConfig['voiceName'] != null) {
      bool voiceSet = false;
      
      // Try primary voice first
      try {
        await _flutterTts.setVoice({
          "name": voiceConfig['voiceName'],
          "locale": voiceConfig['languageCode']
        });
        print('🎵 Set specific voice: ${voiceConfig['voiceName']} for ${voiceConfig['languageCode']}');
        voiceSet = true;
        
        // Add small delay to ensure voice is properly set
        await Future.delayed(const Duration(milliseconds: 50));
      } catch (e) {
        print('⚠️ Primary voice ${voiceConfig['voiceName']} not available: $e');
      }
      
      // If primary voice failed, try alternative voices
      if (!voiceSet && voiceConfig['alternativeVoices'] != null) {
        for (String altVoice in voiceConfig['alternativeVoices']) {
          try {
            await _flutterTts.setVoice({
              "name": altVoice,
              "locale": voiceConfig['languageCode']
            });
            print('🎵 Set alternative voice: $altVoice for ${voiceConfig['languageCode']}');
            voiceSet = true;
            break;
          } catch (e) {
            print('⚠️ Alternative voice $altVoice not available');
          }
        }
      }
      
      if (!voiceSet) {
        print('🔄 Using default system voice for ${voiceConfig['languageCode']}');
      }
    }
    
    // Set character-specific speech parameters
    await _flutterTts.setSpeechRate(voiceConfig['speechRate']);
    await _flutterTts.setPitch(voiceConfig['pitch']);
    await _flutterTts.setVolume(voiceConfig['volume']);
    
    print('🎤 Configured voice for ${character.name} in ${voiceConfig['languageCode']}: Voice=${voiceConfig['voiceName'] ?? 'default'}, Rate=${voiceConfig['speechRate']}, Pitch=${voiceConfig['pitch']}');
  }

  /// Get voice configuration with specific Google TTS voices for each language
  Map<String, dynamic> _getVoiceConfiguration(String languageCode, Character character) {
    // Base character settings
    double baseRate = 0.5;
    double basePitch = 1.3;
    double volume = 0.8;
    
    // Enhanced character personality voices - more human-like and resonant
    if (character.id == 'sniffy') {
      // Sniffy: Happy, playful puppy - warm, energetic, childlike voice
      baseRate = 0.55; // Moderate speed for clarity but with energy
      basePitch = 1.15; // Warmer, more natural pitch - not too high
      volume = 0.9; // Slightly louder for enthusiastic personality
    } else if (character.id == 'luna') {
      // Luna: Smart, curious kitten - gentle, thoughtful, wise voice
      baseRate = 0.48; // Slightly faster to reduce breaking, still deliberate
      basePitch = 1.1; // Slightly higher pitch for smoother speech flow
      volume = 0.9; // Increased volume for clarity and to prevent dropouts
    }
    
    // Language-specific voice configurations with Google TTS voice names
    switch (languageCode) {
      case 'hi':
        // Character-specific Hindi voices
        if (character.id == 'sniffy') {
          return {
            'languageCode': 'hi-IN',
            'voiceName': 'hi-IN-Neural2-A', // Energetic Hindi female voice
            'alternativeVoices': [
              'hi-IN-Standard-A', // Female Hindi voice
              'hi-IN-Standard-B', // Alternative female voice
              'hi-IN-Standard-D', // Fallback voice
            ],
            'speechRate': baseRate,
            'pitch': basePitch,
            'volume': volume,
          };
        } else { // Luna
          return {
            'languageCode': 'hi-IN',
            'voiceName': 'hi-IN-Standard-A', // More stable Hindi female voice
            'alternativeVoices': [
              'hi-IN-Neural2-A', // Backup neural voice
              'hi-IN-Standard-B', // Gentle female Hindi voice
              'hi-IN-Standard-D', // Fallback voice
              'hi-IN-Standard-C', // Additional fallback
            ],
            'speechRate': baseRate,
            'pitch': basePitch,
            'volume': volume,
          };
        }

      case 'en':
      default:
        // Character-specific voice selection for more human-like experience
        if (character.id == 'sniffy') {
          return {
            'languageCode': 'en-US',
            'voiceName': 'en-US-Neural2-G', // Young, energetic female voice
            'alternativeVoices': [
              'en-US-Neural2-F', // Warm female voice
              'en-US-Standard-E', // Friendly female voice
              'en-US-Standard-G', // Young female voice
              'en-US-Standard-C', // Default female voice
            ],
            'speechRate': baseRate,
            'pitch': basePitch,
            'volume': volume,
          };
        } else { // Luna
          return {
            'languageCode': 'en-US',
            'voiceName': 'en-US-Standard-C', // Stable, clear female voice
            'alternativeVoices': [
              'en-US-Standard-E', // Friendly female voice 
              'en-US-Standard-F', // Calm female voice
              'en-US-Neural2-F', // Backup neural voice
              'en-US-Standard-H', // Soft female voice
              'en-US-Neural2-C', // Additional neural option
            ],
            'speechRate': baseRate,
            'pitch': basePitch,
            'volume': volume,
          };
        }
    }
  }



  String _cleanTextForTTS(String text) {
    // Keep all text but remove only problematic symbols that break TTS
    String cleaned = text;
    
    // Remove common emojis that might break TTS
    cleaned = cleaned.replaceAll(RegExp(r'[\u{1F600}-\u{1F64F}]', unicode: true), ''); // Emoticons
    cleaned = cleaned.replaceAll(RegExp(r'[\u{1F300}-\u{1F5FF}]', unicode: true), ''); // Misc symbols
    cleaned = cleaned.replaceAll(RegExp(r'[\u{1F680}-\u{1F6FF}]', unicode: true), ''); // Transport symbols
    cleaned = cleaned.replaceAll(RegExp(r'[\u{2600}-\u{26FF}]', unicode: true), ''); // Misc symbols
    cleaned = cleaned.replaceAll(RegExp(r'[\u{2700}-\u{27BF}]', unicode: true), ''); // Dingbats
    
    // Remove only specific problematic characters but keep all language text
    cleaned = cleaned.replaceAll(RegExp(r'[#@\$%\^&\*_+=\[\]{}\\|~`]'), ' ');
    
    // Clean up multiple spaces
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ');
    
    // Expand common English abbreviations (only for English text)
    cleaned = cleaned.replaceAll(RegExp(r'\bDr\.'), 'Doctor');
    cleaned = cleaned.replaceAll(RegExp(r'\bMr\.'), 'Mister');
    cleaned = cleaned.replaceAll(RegExp(r'\bMrs\.'), 'Missus');
    
    // Add natural pauses for more human-like speech
    cleaned = _addNaturalPauses(cleaned);
    
    print('🧹 TTS Text Cleaning:');
    print('   Original: "${text.length > 50 ? text.substring(0, 50) + "..." : text}"');
    print('   Cleaned:  "${cleaned.length > 50 ? cleaned.substring(0, 50) + "..." : cleaned}"');
    
    return cleaned.trim();
  }

  String _enhanceTextForCharacter(String text, Character character) {
    // First apply basic cleaning
    String enhanced = _cleanTextForTTS(text);
    
    // Only apply character enhancements for English text to avoid breaking Hindi TTS
    // Check if text contains mostly English characters
    final isEnglish = _isEnglishText(enhanced);
    
    print('🌍 Language detection: "${enhanced.substring(0, enhanced.length > 30 ? 30 : enhanced.length)}..." -> ${isEnglish ? "English" : "Non-English"}');
    
    if (isEnglish) {
      // Character-specific speech enhancements for more personality (English only)
      if (character.id == 'sniffy') {
        // Sniffy: Add puppy-like enthusiasm and warmth
        enhanced = _addSniffyPersonality(enhanced);
      } else if (character.id == 'luna') {
        // Luna: Add thoughtful, gentle phrasing
        enhanced = _addLunaPersonality(enhanced);
      }
    } else {
      print('🌍 Non-English text detected, skipping personality enhancements to preserve TTS quality');
    }
    
    return enhanced;
  }

  /// Check if text is primarily in English
  bool _isEnglishText(String text) {
    if (text.trim().isEmpty) return true;
    
    // Check for Hindi/Devanagari characters (Unicode range: U+0900-U+097F)
    final hindiChars = RegExp(r'[\u0900-\u097F]').allMatches(text).length;
    
    // Only support Hindi as non-Latin script
    final nonLatinChars = hindiChars;
    
    // If any non-Latin characters are found, treat as non-English
    if (nonLatinChars > 0) {
      return false;
    }
    
    // Count English characters (A-Z, a-z)
    final englishChars = RegExp(r'[A-Za-z]').allMatches(text).length;
    final totalLetters = text.replaceAll(RegExp(r'[\s\.,\?!\-\d]'), '').length;
    
    // If more than 80% are English characters, treat as English
    return totalLetters == 0 || (englishChars / totalLetters) > 0.8;
  }

  String _addSniffyPersonality(String text) {
    String result = text;
    
    // Add extra enthusiasm to exclamations
    result = result.replaceAll('!', '!!');
    
    // Make questions more excited and curious
    result = result.replaceAllMapped(RegExp(r'(\w+)\?'), (match) => '${match.group(1)}?!');
    
    // Add warm greetings characteristic of Sniffy
    result = result.replaceAll(RegExp(r'\bHi\b'), 'Hi there');
    result = result.replaceAll(RegExp(r'\bHello\b'), 'Hello friend');
    
    return result;
  }

  String _addLunaPersonality(String text) {
    String result = text;
    
    // Reduce excessive punctuation that can cause voice breaking
    result = result.replaceAll(RegExp(r'\.{2,}'), '.');
    result = result.replaceAll(RegExp(r'\!{2,}'), '!');
    result = result.replaceAll(RegExp(r'\?{2,}'), '?');
    
    // Make questions more gentle and flowing
    result = result.replaceAll('?', '?');
    
    // Add gentle, flowing transitions for learning moments
    result = result.replaceAllMapped(RegExp(r'\b(amazing|wonderful|interesting|fascinating)\b'), 
        (match) => 'really ${match.group(0)}');
    
    // Smooth out choppy phrases
    result = result.replaceAll(RegExp(r'\s+'), ' '); // Clean multiple spaces
    
    return result;
  }

  String _addNaturalPauses(String text) {
    // Add slight pauses for more natural speech rhythm
    String result = text;
    
    // Add pause after exclamations for emphasis
    result = result.replaceAll('!', '! ');
    
    // Add pause after questions for natural rhythm
    result = result.replaceAll('?', '? ');
    
    // Add slight pause after sentences
    result = result.replaceAll('.', '. ');
    
    // Add pause after commas for better phrasing
    result = result.replaceAll(',', ', ');
    
    // Clean up any double spaces created
    result = result.replaceAll(RegExp(r'\s+'), ' ');
    
    return result;
  }

  /// Enhanced speech method specifically for Luna to prevent voice breaking
  Future<void> _speakWithStabilityEnhancement(String text) async {
    print('🎵 Luna TTS with stability enhancement: "$text"');
    
    // For very long text, break it into smaller chunks to prevent breaking
    if (text.length > 150) {
      final sentences = text.split(RegExp(r'[.!?]+\s*'));
      for (int i = 0; i < sentences.length; i++) {
        final sentence = sentences[i].trim();
        if (sentence.isNotEmpty) {
          print('🎵 Luna speaking chunk ${i + 1}/${sentences.length}: "$sentence"');
          await _flutterTts.speak(sentence + (i < sentences.length - 1 ? '.' : ''));
          
          // Small pause between sentences for natural flow
          if (i < sentences.length - 1) {
            await Future.delayed(const Duration(milliseconds: 200));
          }
        }
      }
    } else {
      // For shorter text, speak normally
      await _flutterTts.speak(text);
    }
  }

  void dispose() {
    _flutterTts.stop();
    _isInitialized = false;
    _isSpeaking = false;
  }
}