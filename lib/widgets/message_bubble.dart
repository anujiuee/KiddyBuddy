import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/character.dart';
import '../models/message.dart';
import 'character_avatar.dart';

class MessageBubble extends StatelessWidget {
  final Message message;
  final Character character;

  const MessageBubble({
    super.key,
    required this.message,
    required this.character,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.type == MessageType.user;
    final isCharacter = message.type == MessageType.character;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isCharacter) ...[
            CharacterAvatar(
              character: character,
              size: 40,
              isAnimated: message.status == MessageStatus.sending ||
                  message.status == MessageStatus.playing,
            )
                .animate()
                .slideX(
                  begin: -0.3,
                  duration: 500.ms,
                  curve: Curves.easeOutBack,
                )
                .fadeIn(duration: 400.ms),
            const SizedBox(width: 12),
          ],
          
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: isUser
                    ? character.id == 'sniffy'
                        ? const LinearGradient(
                            colors: [Color(0xFFFF6B35), Color(0xFFFF8E53)], // Orange for Sniffy user
                          )
                        : const LinearGradient(
                            colors: [Color(0xFF6A4C93), Color(0xFF8E6BAE)], // Purple for Luna user
                          )
                    : const LinearGradient(
                        colors: [Colors.white, Color(0xFFF8F9FA)], // White for AI responses
                      ),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(isUser ? 20 : 8),
                  bottomRight: Radius.circular(isUser ? 8 : 20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isCharacter && message.status == MessageStatus.sending)
                    _buildTypingIndicator()
                  else
                    Text(
                      message.text,
                      style: TextStyle(
                        fontSize: 16,
                        color: isUser ? Colors.white : const Color(0xFF2D3748), // White for user, dark for AI
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  
                  if (message.status == MessageStatus.error)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 14,
                            color: Colors.red[300],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Failed to send',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.red[300],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            )
                .animate()
                .slideX(
                  begin: isUser ? 0.3 : -0.3,
                  duration: 500.ms,
                  curve: Curves.easeOutBack,
                )
                .fadeIn(duration: 400.ms)
                .scale(
                  begin: const Offset(0.8, 0.8),
                  duration: 400.ms,
                  curve: Curves.easeOutBack,
                ),
          ),
          
          if (isUser) ...[
            const SizedBox(width: 12),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: character.id == 'sniffy'
                      ? [const Color(0xFFFF6B35), const Color(0xFFFF8E53)] // Orange for Sniffy
                      : [const Color(0xFF6A4C93), const Color(0xFF8E6BAE)], // Purple for Luna
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (character.id == 'sniffy' 
                        ? const Color(0xFFFF6B35) 
                        : const Color(0xFF6A4C93)).withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  character.id == 'sniffy' ? '👦' : '👧', // Different child icons based on character
                  style: const TextStyle(fontSize: 20),
                ),
              ),
            )
                .animate()
                .slideX(
                  begin: 0.3,
                  duration: 500.ms,
                  curve: Curves.easeOutBack,
                )
                .fadeIn(duration: 400.ms),
          ],
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildTypingDot(0),
        const SizedBox(width: 4),
        _buildTypingDot(200),
        const SizedBox(width: 4),
        _buildTypingDot(400),
        const SizedBox(width: 8),
        Text(
          'thinking...',
          style: TextStyle(
            fontSize: 14,
            color: Colors.white.withOpacity(0.8),
            fontStyle: FontStyle.italic,
          ),
        )
            .animate(onPlay: (controller) => controller.repeat())
            .shimmer(duration: 1500.ms, color: Colors.white.withOpacity(0.3)),
      ],
    );
  }

  Widget _buildTypingDot(int delay) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
    )
        .animate(onPlay: (controller) => controller.repeat())
        .scale(
          begin: const Offset(0.8, 0.8),
          end: const Offset(1.2, 1.2),
          delay: Duration(milliseconds: delay),
          duration: 600.ms,
          curve: Curves.easeInOut,
        )
        .then()
        .scale(
          begin: const Offset(1.2, 1.2),
          end: const Offset(0.8, 0.8),
          duration: 600.ms,
          curve: Curves.easeInOut,
        );
  }
}