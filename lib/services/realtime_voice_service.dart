import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:record/record.dart';
import 'package:just_audio/just_audio.dart';
import '../models/character.dart';

/// Full-duplex real-time voice chat service
/// Implements true streaming audio: simultaneous recording + playback
class RealtimeVoiceService {
  static RealtimeVoiceService? _instance;
  static RealtimeVoiceService get instance => _instance ??= RealtimeVoiceService._internal();
  
  RealtimeVoiceService._internal();

  // WebSocket connections
  WebSocketChannel? _sttChannel;    // Mic audio → STT → AI
  WebSocketChannel? _ttsChannel;    // AI text → TTS → Audio
  
  // Audio components
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  
  // State
  bool _isActive = false;
  bool _isRecording = false;
  bool _isPlaying = false;
  Character? _currentCharacter;
  String _currentLanguage = 'en';
  
  // Stream controllers for UI updates
  final StreamController<String> _transcriptionController = StreamController<String>.broadcast();
  final StreamController<String> _aiResponseController = StreamController<String>.broadcast();
  final StreamController<bool> _recordingStateController = StreamController<bool>.broadcast();
  final StreamController<bool> _playingStateController = StreamController<bool>.broadcast();
  final StreamController<String> _errorController = StreamController<String>.broadcast();
  
  // Public streams
  Stream<String> get transcriptionStream => _transcriptionController.stream;
  Stream<String> get aiResponseStream => _aiResponseController.stream;
  Stream<bool> get recordingStateStream => _recordingStateController.stream;
  Stream<bool> get playingStateStream => _playingStateController.stream;
  Stream<String> get errorStream => _errorController.stream;
  
  // Callbacks
  Function(String, String)? onTranscription; // (text, language)
  Function(String)? onAIResponse;
  Function(String)? onError;

  /// Start full-duplex conversation
  Future<bool> startConversation(Character character, {String? preferredLanguage}) async {
    if (_isActive) return true;
    
    try {
      print('🎬 Starting full-duplex conversation with ${character.name}');
      
      _currentCharacter = character;
      _currentLanguage = preferredLanguage ?? 'en';
      _isActive = true;
      
      // Connect to WebSocket servers
      await _connectWebSockets();
      
      // Start continuous audio recording
      await _startContinuousRecording();
      
      // Setup audio playback
      await _setupAudioPlayback();
      
      print('✅ Full-duplex conversation started');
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
    
    print('🛑 Stopping full-duplex conversation');
    
    _isActive = false;
    
    // Stop recording
    await _stopRecording();
    
    // Stop playback
    await _stopPlayback();
    
    // Close WebSocket connections
    await _disconnectWebSockets();
    
    // Reset state
    _currentCharacter = null;
    _recordingStateController.add(false);
    _playingStateController.add(false);
    
    print('✅ Conversation stopped');
  }

  /// Connect to WebSocket servers for real-time streaming
  Future<void> _connectWebSockets() async {
    try {
      // Connect to STT service
      _sttChannel = WebSocketChannel.connect(
        Uri.parse('wss://your-stt-server.com/stream'), // Replace with your STT server
        protocols: ['audio-stream'],
      );
      
      // Connect to TTS service  
      _ttsChannel = WebSocketChannel.connect(
        Uri.parse('wss://your-tts-server.com/stream'), // Replace with your TTS server
        protocols: ['audio-stream'],
      );
      
      // Listen for transcriptions from STT
      _sttChannel!.stream.listen(
        (data) => _handleSTTResponse(data),
        onError: (error) => _handleSTTError(error),
        onDone: () => print('STT WebSocket closed'),
      );
      
      // Listen for audio from TTS
      _ttsChannel!.stream.listen(
        (data) => _handleTTSResponse(data),
        onError: (error) => _handleTTSError(error),
        onDone: () => print('TTS WebSocket closed'),
      );
      
      // Send initial connection data
      _sttChannel!.sink.add({
        'type': 'init',
        'language': _currentLanguage,
        'character': _currentCharacter?.id,
        'config': {
          'sampleRate': 16000,
          'channels': 1,
          'format': 'pcm16',
        }
      });
      
      _ttsChannel!.sink.add({
        'type': 'init',
        'character': _currentCharacter?.id,
        'language': _currentLanguage,
        'voice_config': {
          'pitch': _currentCharacter?.id == 'sniffy' ? 1.15 : 1.05,
          'speed': _currentCharacter?.id == 'sniffy' ? 0.55 : 0.45,
          'style': _currentCharacter?.personality ?? 'neutral',
        }
      });
      
      print('✅ WebSocket connections established');
      
    } catch (e) {
      throw Exception('Failed to connect WebSockets: $e');
    }
  }

  /// Start continuous audio recording and streaming
  Future<void> _startContinuousRecording() async {
    try {
      // Check permissions
      if (!await _recorder.hasPermission()) {
        throw Exception('Microphone permission required');
      }
      
      // Configure recording for real-time streaming
      const config = RecordConfig(
        encoder: AudioEncoder.pcm16bit,
        sampleRate: 16000,
        numChannels: 1,
        autoGain: true,
        echoCancel: true,
        noiseSuppress: true,
      );
      
      // Start recording
      final stream = await _recorder.startStream(config);
      _isRecording = true;
      _recordingStateController.add(true);
      
      // Stream audio data to STT WebSocket
      stream.listen(
        (audioData) {
          if (_isActive && _sttChannel != null) {
            _sttChannel!.sink.add({
              'type': 'audio',
              'data': audioData,
              'timestamp': DateTime.now().millisecondsSinceEpoch,
            });
          }
        },
        onError: (error) {
          print('❌ Recording error: $error');
          _errorController.add('Recording error: $error');
        },
        onDone: () {
          print('🔇 Recording stream ended');
          _isRecording = false;
          _recordingStateController.add(false);
        },
      );
      
      print('🎤 Continuous recording started');
      
    } catch (e) {
      throw Exception('Failed to start recording: $e');
    }
  }

  /// Setup audio playback for TTS responses
  Future<void> _setupAudioPlayback() async {
    try {
      // Configure audio player for real-time playback
      await _player.setAudioSource(
        AudioSource.uri(Uri.parse('data:audio/wav;base64,')), // Placeholder
        preload: false,
      );
      
      // Setup playback state listeners
      _player.playerStateStream.listen((state) {
        final isPlaying = state.playing;
        if (_isPlaying != isPlaying) {
          _isPlaying = isPlaying;
          _playingStateController.add(isPlaying);
        }
      });
      
      print('🔊 Audio playback setup complete');
      
    } catch (e) {
      throw Exception('Failed to setup audio playback: $e');
    }
  }

  /// Handle STT response (transcription)
  void _handleSTTResponse(dynamic data) {
    try {
      if (data is Map) {
        final type = data['type'];
        
        if (type == 'transcription') {
          final text = data['text'] as String?;
          final language = data['language'] as String? ?? _currentLanguage;
          final isFinal = data['is_final'] as bool? ?? false;
          
          if (text != null && text.isNotEmpty) {
            _transcriptionController.add(text);
            onTranscription?.call(text, language);
            
            if (isFinal) {
              print('📝 Final transcription: "$text" ($language)');
              
              // Send to AI for processing (via TTS channel)
              _ttsChannel?.sink.add({
                'type': 'user_message',
                'text': text,
                'language': language,
                'character': _currentCharacter?.id,
                'timestamp': DateTime.now().millisecondsSinceEpoch,
              });
            } else {
              print('🔄 Partial transcription: "$text"');
            }
          }
        }
      }
    } catch (e) {
      print('❌ Error handling STT response: $e');
    }
  }

  /// Handle TTS response (audio data)
  void _handleTTSResponse(dynamic data) {
    try {
      if (data is Map) {
        final type = data['type'];
        
        if (type == 'audio') {
          // Receive audio data and play immediately
          final audioBytes = data['data'] as Uint8List?;
          if (audioBytes != null) {
            _playAudioChunk(audioBytes);
          }
        } else if (type == 'text') {
          // Receive AI response text
          final text = data['text'] as String?;
          if (text != null) {
            _aiResponseController.add(text);
            onAIResponse?.call(text);
            print('🤖 AI response: "$text"');
          }
        } else if (type == 'speaking_start') {
          _playingStateController.add(true);
        } else if (type == 'speaking_end') {
          _playingStateController.add(false);
        }
      }
    } catch (e) {
      print('❌ Error handling TTS response: $e');
    }
  }

  /// Play audio chunk immediately
  Future<void> _playAudioChunk(Uint8List audioData) async {
    try {
      // Create audio source from bytes
      final audioSource = AudioSource.uri(
        Uri.dataFromBytes(audioData, mimeType: 'audio/wav'),
      );
      
      // Play immediately (overlapping with recording)
      await _player.setAudioSource(audioSource);
      await _player.play();
      
    } catch (e) {
      print('❌ Error playing audio chunk: $e');
    }
  }

  /// Stop recording
  Future<void> _stopRecording() async {
    if (_isRecording) {
      await _recorder.stop();
      _isRecording = false;
      _recordingStateController.add(false);
      print('🔇 Recording stopped');
    }
  }

  /// Stop playback
  Future<void> _stopPlayback() async {
    if (_isPlaying) {
      await _player.stop();
      _isPlaying = false;
      _playingStateController.add(false);
      print('🔇 Playback stopped');
    }
  }

  /// Disconnect WebSockets
  Future<void> _disconnectWebSockets() async {
    try {
      _sttChannel?.sink.add({'type': 'close'});
      _ttsChannel?.sink.add({'type': 'close'});
      
      await _sttChannel?.sink.close();
      await _ttsChannel?.sink.close();
      
      _sttChannel = null;
      _ttsChannel = null;
      
      print('🔌 WebSocket connections closed');
      
    } catch (e) {
      print('❌ Error closing WebSockets: $e');
    }
  }

  /// Handle STT errors
  void _handleSTTError(dynamic error) {
    print('❌ STT WebSocket error: $error');
    _errorController.add('Speech recognition error: $error');
    onError?.call('Speech recognition error: $error');
  }

  /// Handle TTS errors
  void _handleTTSError(dynamic error) {
    print('❌ TTS WebSocket error: $error');
    _errorController.add('Speech synthesis error: $error');
    onError?.call('Speech synthesis error: $error');
  }

  /// Manually interrupt/pause conversation
  Future<void> pauseConversation() async {
    if (_isActive) {
      await _stopRecording();
      await _stopPlayback();
    }
  }

  /// Resume conversation
  Future<void> resumeConversation() async {
    if (_isActive && !_isRecording) {
      await _startContinuousRecording();
    }
  }

  /// Send text message directly (for testing)
  void sendTextMessage(String text) {
    if (_ttsChannel != null) {
      _ttsChannel!.sink.add({
        'type': 'user_message',
        'text': text,
        'language': _currentLanguage,
        'character': _currentCharacter?.id,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  // Getters
  bool get isActive => _isActive;
  bool get isRecording => _isRecording;
  bool get isPlaying => _isPlaying;
  Character? get currentCharacter => _currentCharacter;
  String get currentLanguage => _currentLanguage;

  /// Dispose resources
  void dispose() {
    stopConversation();
    _recorder.dispose();
    _player.dispose();
    _transcriptionController.close();
    _aiResponseController.close();
    _recordingStateController.close();
    _playingStateController.close();
    _errorController.close();
  }
}
