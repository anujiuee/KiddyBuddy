import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/character.dart';
import '../models/message.dart';
import '../providers/app_provider.dart';
import '../services/simplified_duplex_service.dart';
import '../widgets/character_avatar.dart';
import '../widgets/message_bubble.dart';
import '../widgets/voice_input_button.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ScrollController _scrollController = ScrollController();
  
  // Learning mode state
  String? _currentLearningMode; // null = chat mode, 'alphabet', 'numbers', 'math', 'science'
  
  // Real-time conversation controller
  final SimplifiedDuplexService _duplexService = SimplifiedDuplexService.instance;
  bool _isRealtimeMode = false;
  String _currentTranscription = '';
  String _currentAIResponse = '';

  @override
  void dispose() {
    _scrollController.dispose();
    _duplexService.dispose();
    super.dispose();
  }

  /// Toggles real-time conversation mode
  Future<void> _toggleRealtimeMode(AppProvider appProvider) async {
    if (_isRealtimeMode) {
      // Stop real-time mode
      await _duplexService.stopConversation();
      appProvider.disableRealtimeMode(); // Re-enable AppProvider speech handling
      setState(() {
        _isRealtimeMode = false;
        _currentTranscription = '';
        _currentAIResponse = '';
      });
    } else {
      // Start real-time mode
      final character = appProvider.selectedCharacter;
      if (character != null) {
        appProvider.enableRealtimeMode(); // Disable AppProvider speech handling
        
        final success = await _duplexService.startConversation(
          character,
          preferredLanguage: appProvider.currentLanguage,
        );
        
        if (success) {
          setState(() {
            _isRealtimeMode = true;
          });
          
          // Set up stream listeners
          _setupRealtimeListeners(appProvider);
        } else {
          appProvider.disableRealtimeMode(); // Re-enable AppProvider if failed
          _showErrorDialog('Failed to start real-time conversation');
        }
      }
    }
  }

  /// Sets up listeners for real-time conversation updates
  void _setupRealtimeListeners(AppProvider appProvider) {
    // Listen to transcriptions (user speaking)
    _duplexService.transcriptionStream.listen((transcription) {
      setState(() {
        _currentTranscription = transcription;
      });
      
      // Add final transcriptions as user messages
      if (transcription.isNotEmpty && !transcription.contains('...')) {
        final userMessage = Message.user(transcription);
        appProvider.addMessageDirectly(userMessage);
        _scrollToBottom();
      }
    });
    
    // Listen to AI responses
    _duplexService.aiResponseStream.listen((aiResponse) {
      setState(() {
        _currentAIResponse = aiResponse;
      });
      
      // Add AI message to chat
      if (appProvider.selectedCharacter != null) {
        final message = Message.character(aiResponse, appProvider.selectedCharacter!.id);
        appProvider.addMessageDirectly(message);
        _scrollToBottom();
      }
    });
    
    // Listen to errors
    _duplexService.errorStream.listen((error) {
      _showErrorDialog(error);
    });
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    }
  }

  void _showErrorDialog(String error) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(error),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, appProvider, child) {
        final character = appProvider.selectedCharacter;
        final messages = appProvider.messages;

        // Auto-scroll when new messages arrive
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (messages.isNotEmpty) {
            _scrollToBottom();
          }
        });

        if (character == null) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        return Scaffold(
          backgroundColor: character.id == 'sniffy'
              ? const Color(0xFFFFF8E7) // Warm peachy ivory for Sniffy
              : character.id == 'luna'
                  ? const Color(0xFFF8F5FF) // Soft lavender white for Luna
                  : const Color(0xFFFFFFFF), // White background for others
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            flexibleSpace: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: character.id == 'sniffy'
                      ? [
                          const Color(0xFFFF7043), // Warmer orange for Sniffy
                          const Color(0xFFFF8A65),
                          const Color(0xFFFFAB91),
                        ]
                      : character.id == 'luna'
                        ? [
                            const Color(0xFF7E57C2), // Brighter purple for Luna
                            const Color(0xFF9575CD),
                            const Color(0xFFB39DDB),
                          ]
                        : [
                            const Color(0xFF48CAE4),
                            const Color(0xFF00B4D8),
                          ],
                ),
              ),
            ),
            title: Row(
              children: [
                CharacterAvatar(
                  character: character,
                  size: 40,
                  isAnimated: appProvider.isSpeaking,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        character.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            appProvider.isSpeaking
                                ? 'Speaking...'
                                : appProvider.isListening
                                    ? 'Listening...'
                                    : appProvider.isLoading
                                        ? 'Thinking...'
                                        : 'Ready to chat!',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (appProvider.currentLanguage != 'en') ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                appProvider.currentLanguageName,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              // Character switch button - more prominent and fun!
              Container(
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: IconButton(
                  icon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        character.id == 'sniffy' ? '🐶' : '🐱',
                        style: const TextStyle(fontSize: 18),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.swap_horiz, color: Colors.white, size: 16),
                    ],
                  ),
                  onPressed: () => _showCharacterSwitcher(context, appProvider),
                  tooltip: 'Switch to ${character.id == 'sniffy' ? 'Luna the Kitten' : 'Sniffy the Puppy'}',
                ),
              ),
              // Settings button
              IconButton(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                onPressed: () => _showSettingsDialog(context, appProvider),
              ),
            ],
          ),
          body: Column(
            children: [
              // Messages area with subtle character background
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: character.id == 'sniffy'
                          ? [
                              const Color(0xFFFFF8E7), // Light peach
                              const Color(0xFFFFFBF0), // Ivory
                            ]
                          : character.id == 'luna'
                            ? [
                                const Color(0xFFF5F0FF), // Light purple
                                const Color(0xFFFAF8FF), // Almost white with purple tint
                              ]
                            : [
                                const Color(0xFFF0F8FF), // Alice blue
                                const Color(0xFFFFFFFF), // White
                              ],
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Floating background animations
                      ..._buildFloatingElements(character),
                      // Main chat content
                      messages.isEmpty
                          ? _buildEmptyState(character)
                          : ListView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              itemCount: messages.length,
                              itemBuilder: (context, index) {
                                final message = messages[index];
                                return MessageBubble(
                                  message: message,
                                  character: character,
                                ).animate().fadeIn(
                                  delay: Duration(milliseconds: index * 50),
                                  duration: 200.ms,
                                ).slideY(
                                  begin: 0.1,
                                  duration: 200.ms,
                                  curve: Curves.easeOut,
                                );
                              },
                            ),
                    ],
                  ),
                ),
              ),

              // Current user input display (for tap-to-talk mode)
              if (!_isRealtimeMode && appProvider.currentUserInput.isNotEmpty)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: character.id == 'sniffy'
                        ? const Color(0xFFFF6B35).withOpacity(0.1)
                        : const Color(0xFF6A4C93).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(
                      color: character.id == 'sniffy'
                          ? const Color(0xFFFF6B35).withOpacity(0.4)
                          : const Color(0xFF6A4C93).withOpacity(0.4),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: character.id == 'sniffy'
                            ? const Color(0xFFFF6B35).withOpacity(0.1)
                            : const Color(0xFF6A4C93).withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    appProvider.currentUserInput,
                    style: TextStyle(
                      fontSize: 16,
                      color: character.id == 'sniffy'
                          ? const Color(0xFFFF6B35)
                          : const Color(0xFF6A4C93),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
                    .animate()
                    .fadeIn(duration: 200.ms)
                    .shimmer(
                      duration: 1000.ms,
                      color: character.id == 'sniffy'
                          ? const Color(0xFFFF6B35).withOpacity(0.2)
                          : const Color(0xFF6A4C93).withOpacity(0.2),
                    ),

              // Real-time transcription display (for real-time mode)
              if (_isRealtimeMode && _currentTranscription.isNotEmpty)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(
                      color: Colors.blue.withOpacity(0.4),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.mic,
                        color: Colors.blue[600],
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _currentTranscription.endsWith('...') 
                              ? 'Speaking: $_currentTranscription'
                              : 'You said: $_currentTranscription',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.blue[600],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
                    .animate()
                    .fadeIn(duration: 200.ms)
                    .shimmer(
                      duration: 1500.ms,
                      color: Colors.blue.withOpacity(0.2),
                    ),

              // Learning Mode Buttons
              _buildLearningModeButtons(character),

              // Input area
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: character.id == 'sniffy'
                        ? [
                            const Color(0xFFFFF8E7), // Light peach
                            const Color(0xFFFFFBF0), // Ivory
                          ]
                        : character.id == 'luna'
                          ? [
                              const Color(0xFFF5F0FF), // Light purple
                              const Color(0xFFFAF8FF), // Almost white with purple tint
                            ]
                          : [
                              const Color(0xFFF0F8FF), // Alice blue
                              const Color(0xFFFFFFFF), // White
                            ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: character.id == 'sniffy'
                          ? const Color(0xFFFF6B35).withOpacity(0.1)
                          : const Color(0xFF6A4C93).withOpacity(0.1),
                      blurRadius: 15,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: SafeArea(
                  child: Row(
                    children: [
                      // Story button
                      IconButton(
                        onPressed: appProvider.isLoading || appProvider.isSpeaking
                            ? null
                            : () => appProvider.requestStory(),
                        icon: Icon(character.id == 'sniffy' ? Icons.menu_book : Icons.library_books),
                        iconSize: 28,
                        style: IconButton.styleFrom(
                          backgroundColor: character.id == 'sniffy'
                              ? const Color(0xFFFF6B35).withOpacity(0.15)
                              : const Color(0xFF6A4C93).withOpacity(0.15),
                          foregroundColor: character.id == 'sniffy'
                              ? const Color(0xFFFF6B35)
                              : const Color(0xFF6A4C93),
                        ),
                        tooltip: 'Tell me a story',
                      ),

                      const SizedBox(width: 12),

                      // Voice input button
                      Expanded(
                        child: VoiceInputButton(
                          isListening: appProvider.isListening,
                          isLoading: appProvider.isLoading,
                          isSpeaking: appProvider.isSpeaking,
                          onPressed: () {
                            if (appProvider.isListening) {
                              appProvider.stopListening();
                            } else if (appProvider.isSpeaking) {
                              appProvider.stopSpeaking();
                            } else {
                              appProvider.startListening();
                            }
                          },
                        ),
                      ),

                      const SizedBox(width: 12),

                      // Real-time conversation toggle button
                      IconButton(
                        onPressed: () => _toggleRealtimeMode(appProvider),
                        icon: Icon(_isRealtimeMode ? Icons.stop_circle : Icons.play_circle),
                        iconSize: 28,
                        style: IconButton.styleFrom(
                          backgroundColor: _isRealtimeMode 
                              ? Colors.red.withOpacity(0.1)
                              : Colors.green.withOpacity(0.1),
                          foregroundColor: _isRealtimeMode 
                              ? Colors.red[600]
                              : Colors.green[600],
                        ),
                        tooltip: _isRealtimeMode ? 'Stop Real-time Chat' : 'Start Real-time Chat',
                      ),

                      const SizedBox(width: 8),

                      // Clear chat button
                      IconButton(
                        onPressed: () => _showClearChatDialog(context, appProvider),
                        icon: const Icon(Icons.refresh),
                        iconSize: 28,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.grey.withOpacity(0.1),
                          foregroundColor: Colors.grey[600],
                        ),
                        tooltip: 'Start new chat',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(character) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Character-specific greeting with proper animal emoji
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                character.id == 'sniffy' ? '🐶' : '🐱',
                style: const TextStyle(fontSize: 48),
              ),
              const SizedBox(width: 12),
              Text(
                character.id == 'sniffy' ? 'Woof! Ready to play!' : 'Meow! Ready to learn!',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: character.id == 'sniffy' 
                          ? const Color(0xFFFF6B35) 
                          : const Color(0xFF6A4C93),
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            character.id == 'sniffy' 
                ? 'Tap the microphone and let\'s have fun together! 🎉'
                : 'Tap the microphone and let\'s discover amazing things! ✨',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: character.id == 'sniffy' 
                      ? const Color(0xFFFF6B35).withOpacity(0.8)
                      : const Color(0xFF6A4C93).withOpacity(0.8),
                  fontWeight: FontWeight.w500,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: character.id == 'sniffy'
                  ? const Color(0xFFFF6B35).withOpacity(0.1)
                  : const Color(0xFF6A4C93).withOpacity(0.1),
              border: Border.all(
                color: character.id == 'sniffy'
                    ? const Color(0xFFFF6B35).withOpacity(0.3)
                    : const Color(0xFF6A4C93).withOpacity(0.3),
                width: 2,
              ),
            ),
            child: Icon(
              Icons.keyboard_voice,
              size: 48,
              color: character.id == 'sniffy' 
                  ? const Color(0xFFFF6B35)
                  : const Color(0xFF6A4C93),
            ),
          )
              .animate(onPlay: (controller) => controller.repeat())
              .fadeIn(duration: 1000.ms)
              .then()
              .fadeOut(duration: 1000.ms)
              .scale(begin: const Offset(0.9, 0.9), end: const Offset(1.1, 1.1)),
        ],
      ),
    );
  }

  Widget _buildLearningModeButtons(character) {
    final learningModes = [
      {
        'id': 'alphabet',
        'emoji': '🔤',
        'title': 'Letters',
        'description': 'Learn alphabet & phonics',
      },
      {
        'id': 'numbers',
        'emoji': '🔢',
        'title': 'Numbers',
        'description': 'Count & basic math',
      },
      {
        'id': 'math',
        'emoji': '🧮',
        'title': 'Math',
        'description': 'Add, subtract & more',
      },
      {
        'id': 'science',
        'emoji': '🔬',
        'title': 'Science',
        'description': 'Nature & discoveries',
      },
    ];

    return Container(
      height: 80,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          // Chat mode button
          Expanded(
            child: _buildModeButton(
              character: character,
              modeId: null, // null represents chat mode
              emoji: character.id == 'sniffy' ? '🐶' : '🐱',
              title: 'Chat',
              description: 'Just talk & play',
              isSelected: _currentLearningMode == null,
              onTap: () => _selectLearningMode(null),
            ),
          ),
          const SizedBox(width: 8),
          // Learning dropdown button
          Expanded(
            child: _buildLearningDropdown(character, learningModes),
          ),
        ],
      ),
    );
  }

  Widget _buildModeButton({
    required character,
    required String? modeId,
    required String emoji,
    required String title,
    required String description,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final primaryColor = character.id == 'sniffy'
        ? const Color(0xFFFF6B35)
        : const Color(0xFF6A4C93);
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [primaryColor, primaryColor.withOpacity(0.8)],
                  )
                : null,
            color: isSelected ? null : primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? primaryColor : primaryColor.withOpacity(0.3),
              width: isSelected ? 2 : 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: primaryColor.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                emoji,
                style: TextStyle(
                  fontSize: isSelected ? 20 : 18,
                  height: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : primaryColor,
                ),
                textAlign: TextAlign.center,
              ),
              Text(
                description,
                style: TextStyle(
                  fontSize: 8,
                  color: isSelected 
                      ? Colors.white.withOpacity(0.9) 
                      : primaryColor.withOpacity(0.7),
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLearningDropdown(character, List<Map<String, String>> learningModes) {
    final primaryColor = character.id == 'sniffy'
        ? const Color(0xFFFF6B35)
        : const Color(0xFF6A4C93);
    
    final learningModeIds = learningModes.map((mode) => mode['id']).toList();
    final isLearningModeSelected = learningModeIds.contains(_currentLearningMode);
    
    // Find the selected learning mode for display
    final selectedMode = isLearningModeSelected 
        ? learningModes.firstWhere((mode) => mode['id'] == _currentLearningMode)
        : null;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: PopupMenuButton<String>(
        onSelected: _selectLearningMode,
        elevation: 8,
        shadowColor: primaryColor.withOpacity(0.3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        offset: const Offset(0, 8),
        itemBuilder: (BuildContext context) => learningModes
            .map((mode) => PopupMenuItem<String>(
                  value: mode['id'],
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              mode['emoji']!, 
                              style: TextStyle(fontSize: 18),
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                mode['title']!,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                              Text(
                                mode['description']!,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey.shade600,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ))
            .toList(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: isLearningModeSelected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [primaryColor, primaryColor.withOpacity(0.8)],
                  )
                : null,
            color: isLearningModeSelected ? null : primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isLearningModeSelected ? primaryColor : primaryColor.withOpacity(0.3),
              width: isLearningModeSelected ? 2 : 1,
            ),
            boxShadow: isLearningModeSelected
                ? [
                    BoxShadow(
                      color: primaryColor.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Text(
                      selectedMode?['emoji'] ?? '📚',
                      key: ValueKey(selectedMode?['emoji'] ?? '📚'),
                      style: TextStyle(
                        fontSize: isLearningModeSelected ? 18 : 16,
                        height: 1,
                      ),
                    ),
                  ),
                  SizedBox(width: 4),
                  AnimatedRotation(
                    duration: const Duration(milliseconds: 200),
                    turns: 0, // Could animate this on tap for extra smoothness
                    child: Icon(
                      Icons.arrow_drop_down,
                      color: isLearningModeSelected ? Colors.white : primaryColor,
                      size: 18,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  selectedMode?['title'] ?? 'Learning',
                  key: ValueKey(selectedMode?['title'] ?? 'Learning'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isLearningModeSelected ? Colors.white : primaryColor,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  selectedMode?['description'] ?? 'Choose mode',
                  key: ValueKey(selectedMode?['description'] ?? 'Choose mode'),
                  style: TextStyle(
                    fontSize: 8,
                    color: isLearningModeSelected 
                        ? Colors.white.withOpacity(0.9) 
                        : primaryColor.withOpacity(0.7),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _selectLearningMode(String? modeId) {
    setState(() {
      _currentLearningMode = modeId;
    });
    
    // Send context message to AI when switching modes
    if (modeId != null) {
      _sendLearningModeMessage(modeId);
    } else {
      // Switch back to chat mode - send a reset message
      _sendChatModeMessage();
    }
  }

  void _sendLearningModeMessage(String modeId) {
    final character = context.read<AppProvider>().selectedCharacter;
    if (character == null) return;

    String contextMessage = '';
    switch (modeId) {
      case 'alphabet':
        contextMessage = character.id == 'sniffy'
            ? "Woof! Let's play letter games! I spy a letter that sounds like 'woof'... Can you guess which one? Let's make learning letters super fun! 🔤"
            : "Meow! Time for alphabet adventures! Let's play word games and spell magic words together! What letter makes the 'meow' sound? 🔤";
        break;
      case 'numbers':
        contextMessage = character.id == 'sniffy'
            ? "Woof! Let's count my tennis balls! 🎾🎾🎾 How many do you see? Let's play number games and counting puzzles! 🔢"
            : "Meow! Let's solve number mysteries! I'm thinking of a number between 1 and 5... Can you guess it? Let's make math magical! 🔢";
        break;
      case 'math':
        contextMessage = character.id == 'sniffy'
            ? "Woof! Here's a puppy puzzle! If I have 2 bones and find 1 more, how many bones do I have? Math is like solving fun puzzles! 🧮"
            : "Meow! Let's solve this kitty challenge! 5 yarn balls minus 2 that rolled away... How many are left? Math is purrfect! 🧮";
        break;
      case 'science':
        contextMessage = character.id == 'sniffy'
            ? "Woof! Let's be science detectives! Why do you think my tail wags when I'm happy? Let's discover amazing secrets about animals and nature! 🔬"
            : "Meow! Time for science magic! Did you know cats land on their feet? Let's explore amazing facts and do fun experiments together! 🔬";
        break;
    }

    if (contextMessage.isNotEmpty) {
      context.read<AppProvider>().sendTextMessage(contextMessage);
    }
  }

  void _sendChatModeMessage() {
    final character = context.read<AppProvider>().selectedCharacter;
    if (character == null) return;

    String contextMessage = character.id == 'sniffy'
        ? "Woof! Let's just chat and play now! Back to regular chatting! What do you want to talk about? I'm ready for anything fun! 🐶"
        : "Meow! Back to regular chatting! What's on your mind? Let's just chat and play! I'm here to talk about anything you'd like! 🐱";

    context.read<AppProvider>().sendTextMessage(contextMessage);
  }

  void _showSettingsDialog(BuildContext context, AppProvider appProvider) {
    // TODO: Implement settings dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Settings'),
        content: const Text('Settings coming soon!\n\nFeatures:\n• Voice speed\n• Volume control\n• Parent dashboard'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showCharacterSwitcher(BuildContext context, AppProvider appProvider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(25),
            topRight: Radius.circular(25),
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            
            // Title
            const Text(
              '🎭 Choose Your Buddy!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2C3E50),
              ),
            ),
            const SizedBox(height: 20),
            
            // Character options
            Row(
              children: [
                // Sniffy option
                Expanded(
                  child: _buildCharacterOption(
                    context: context,
                    appProvider: appProvider,
                    characterId: 'sniffy',
                    name: 'Sniffy',
                    emoji: '🐶',
                    description: 'Happy & Playful Puppy',
                    color: const Color(0xFFFF6B35),
                    isSelected: appProvider.selectedCharacter?.id == 'sniffy',
                  ),
                ),
                const SizedBox(width: 16),
                // Luna option
                Expanded(
                  child: _buildCharacterOption(
                    context: context,
                    appProvider: appProvider,
                    characterId: 'luna',
                    name: 'Luna',
                    emoji: '🐱',
                    description: 'Smart & Curious Kitten',
                    color: const Color(0xFF6A4C93),
                    isSelected: appProvider.selectedCharacter?.id == 'luna',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildCharacterOption({
    required BuildContext context,
    required AppProvider appProvider,
    required String characterId,
    required String name,
    required String emoji,
    required String description,
    required Color color,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () {
        if (!isSelected) {
          // Switch character (this already clears conversation and speaks welcome)
          appProvider.selectCharacterById(characterId);
        }
        Navigator.pop(context);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isSelected
                ? [color, color.withOpacity(0.8)]
                : [color.withOpacity(0.1), color.withOpacity(0.05)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : color.withOpacity(0.3),
            width: isSelected ? 3 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            // Character emoji/icon
            Text(
              emoji,
              style: TextStyle(
                fontSize: isSelected ? 48 : 40,
                height: 1,
              ),
            ),
            const SizedBox(height: 12),
            // Character name
            Text(
              name,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : color,
              ),
            ),
            const SizedBox(height: 4),
            // Character description
            Text(
              description,
              style: TextStyle(
                fontSize: 14,
                color: isSelected ? Colors.white.withOpacity(0.9) : color.withOpacity(0.7),
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            if (isSelected) ...[
              const SizedBox(height: 8),
              const Icon(
                Icons.check_circle,
                color: Colors.white,
                size: 20,
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showClearChatDialog(BuildContext context, AppProvider appProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Chat'),
        content: const Text('Start a fresh conversation with your buddy?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await appProvider.clearConversation();
            },
            child: const Text('Start New'),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildFloatingElements(Character character) {
    final primaryColor = character.id == 'sniffy' 
        ? const Color(0xFFFF6B35) 
        : const Color(0xFF6A4C93);
    
    return [
      // Top floating emoji
      Positioned(
        top: 50,
        right: 30,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: primaryColor.withOpacity(0.15),
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            character.id == 'sniffy' ? '🎾' : '🧶',
            style: const TextStyle(fontSize: 24),
          ),
        )
            .animate(onPlay: (controller) => controller.repeat())
            .moveY(
              begin: 0,
              end: -10,
              duration: 3000.ms,
              curve: Curves.easeInOut,
            )
            .then()
            .moveY(
              begin: -10,
              end: 0,
              duration: 3000.ms,
              curve: Curves.easeInOut,
            )
            .fadeIn(duration: 1000.ms)
            .scale(
              begin: const Offset(0.8, 0.8),
              end: const Offset(1.2, 1.2),
              duration: 6000.ms,
              curve: Curves.easeInOut,
            ),
      ),

      // Bottom left floating emoji
      Positioned(
        bottom: 80,
        left: 20,
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: primaryColor.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            character.id == 'sniffy' ? '🐕' : '🐾',
            style: const TextStyle(fontSize: 20),
          ),
        )
            .animate(onPlay: (controller) => controller.repeat())
            .moveX(
              begin: 0,
              end: 10,
              duration: 4000.ms,
              curve: Curves.easeInOut,
            )
            .then()
            .moveX(
              begin: 10,
              end: 0,
              duration: 4000.ms,
              curve: Curves.easeInOut,
            )
            .fadeIn(duration: 1500.ms),
      ),

      // Floating circles
      Positioned(
        top: 200,
        left: 50,
        child: Container(
          width: 15,
          height: 15,
          decoration: BoxDecoration(
            color: primaryColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
        )
            .animate(onPlay: (controller) => controller.repeat())
            .moveY(
              begin: 0,
              end: -15,
              duration: 5000.ms,
              curve: Curves.easeInOut,
            )
            .then()
            .moveY(
              begin: -15,
              end: 0,
              duration: 5000.ms,
              curve: Curves.easeInOut,
            )
            .fadeIn(duration: 2000.ms),
      ),

      // Another floating circle
      Positioned(
        bottom: 200,
        right: 80,
        child: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: primaryColor.withOpacity(0.08),
            shape: BoxShape.circle,
          ),
        )
            .animate(onPlay: (controller) => controller.repeat())
            .scale(
              begin: const Offset(0.8, 0.8),
              end: const Offset(1.3, 1.3),
              duration: 6000.ms,
              curve: Curves.easeInOut,
            )
            .then()
            .scale(
              begin: const Offset(1.3, 1.3),
              end: const Offset(0.8, 0.8),
              duration: 6000.ms,
              curve: Curves.easeInOut,
            )
            .fadeIn(duration: 2500.ms),
      ),

      // Sparkle effect
      Positioned(
        top: 150,
        right: 100,
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.3),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '✨',
            style: const TextStyle(fontSize: 16),
          ),
        )
            .animate(onPlay: (controller) => controller.repeat())
            .fadeIn(duration: 1000.ms)
            .then()
            .fadeOut(duration: 1000.ms)
            .scale(
              begin: const Offset(0.5, 0.5),
              end: const Offset(1.5, 1.5),
              duration: 2000.ms,
            ),
      ),
    ];
  }
}