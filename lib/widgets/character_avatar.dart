import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/character.dart';

class CharacterAvatar extends StatelessWidget {
  final Character character;
  final double size;
  final bool isAnimated;

  const CharacterAvatar({
    super.key,
    required this.character,
    this.size = 80,
    this.isAnimated = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: character.id == 'sniffy'
              ? [
                  const Color(0xFFFFB085), // Vibrant warm orange for happy puppy
                  const Color(0xFFFF8E53),
                  const Color(0xFFFF6B35),
                ]
              : character.id == 'luna'
                ? [
                    const Color(0xFFB19CD9), // Rich purple gradient for smart kitten
                    const Color(0xFF8E6BAE),
                    const Color(0xFF6A4C93),
                  ]
                : [
                    const Color(0xFF81C784),
                    const Color(0xFF4CAF50),
                    const Color(0xFF2E7D32),
                  ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: size * 0.1,
            offset: Offset(0, size * 0.05),
          ),
        ],
      ),
      child: ClipOval(
        child: Stack(
          children: [
            // Main character icon - completely different for each character
            Center(
              child: _buildCharacterIcon(size),
            ),

            // Animated overlay for speaking/thinking
            if (isAnimated)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.2),
                  ),
                )
                    .animate(onPlay: (controller) => controller.repeat())
                    .fadeIn(duration: 500.ms)
                    .then()
                    .fadeOut(duration: 500.ms),
              ),

            // Speaking indicators (sound waves)
            if (isAnimated && character.id == 'sniffy')
              ..._buildSoundWaves(size, const Color(0xFFFF6B35)),
            if (isAnimated && character.id == 'luna')
              ..._buildSoundWaves(size, const Color(0xFF6A4C93)),
          ],
        ),
      ),
    );
  }

  Widget _buildCharacterIcon(double size) {
    if (character.id == 'sniffy') {
      // Happy puppy - use dog emoji
      return Text(
        '🐶',
        style: TextStyle(
          fontSize: size * 0.5,
          height: 1.0,
        ),
      );
    } else if (character.id == 'luna') {
      // Smart kitten - use cat emoji
      return Text(
        '🐱',
        style: TextStyle(
          fontSize: size * 0.5,
          height: 1.0,
        ),
      );
    } else {
      // Default fallback
      return Icon(
        Icons.child_care,
        size: size * 0.6,
        color: Colors.white,
      );
    }
  }

  List<Widget> _buildSoundWaves(double avatarSize, Color color) {
    return [
      // Sound wave 1
      Positioned(
        top: avatarSize * 0.2,
        right: -avatarSize * 0.15,
        child: Container(
          width: avatarSize * 0.3,
          height: 3,
          decoration: BoxDecoration(
            color: color.withOpacity(0.6),
            borderRadius: BorderRadius.circular(2),
          ),
        )
            .animate(onPlay: (controller) => controller.repeat())
            .fadeIn(duration: 300.ms)
            .then()
            .fadeOut(duration: 300.ms)
            .slideX(begin: -0.5, duration: 600.ms),
      ),

      // Sound wave 2
      Positioned(
        top: avatarSize * 0.35,
        right: -avatarSize * 0.1,
        child: Container(
          width: avatarSize * 0.2,
          height: 2,
          decoration: BoxDecoration(
            color: color.withOpacity(0.4),
            borderRadius: BorderRadius.circular(1),
          ),
        )
            .animate(onPlay: (controller) => controller.repeat())
            .fadeIn(delay: 150.ms, duration: 300.ms)
            .then()
            .fadeOut(duration: 300.ms)
            .slideX(begin: -0.5, duration: 600.ms),
      ),

      // Sound wave 3
      Positioned(
        top: avatarSize * 0.5,
        right: -avatarSize * 0.12,
        child: Container(
          width: avatarSize * 0.25,
          height: 2,
          decoration: BoxDecoration(
            color: color.withOpacity(0.5),
            borderRadius: BorderRadius.circular(1),
          ),
        )
            .animate(onPlay: (controller) => controller.repeat())
            .fadeIn(delay: 300.ms, duration: 300.ms)
            .then()
            .fadeOut(duration: 300.ms)
            .slideX(begin: -0.5, duration: 600.ms),
      ),
    ];
  }
}