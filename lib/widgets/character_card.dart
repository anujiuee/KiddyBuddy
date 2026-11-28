import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/character.dart';

class CharacterCard extends StatefulWidget {
  final Character character;
  final VoidCallback onTap;

  const CharacterCard({
    super.key,
    required this.character,
    required this.onTap,
  });

  @override
  State<CharacterCard> createState() => _CharacterCardState();
}

class _CharacterCardState extends State<CharacterCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _isPressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 150),
        child: Container(
          width: double.infinity,
          height: 160,
          margin: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: widget.character.id == 'sniffy' 
                  ? [
                      const Color(0xFFFF7043), // Warm coral-orange for Sniffy
                      const Color(0xFFFF8A65),
                      const Color(0xFFFFAB91),
                    ]
                  : widget.character.id == 'luna'
                    ? [
                        const Color(0xFF7E57C2), // Rich purple for Luna
                        const Color(0xFF9575CD),
                        const Color(0xFFB39DDB),
                      ]
                    : [
                        const Color(0xFF81C784),
                        const Color(0xFF4CAF50),
                        const Color(0xFF2E7D32),
                      ],
            ),
            borderRadius: BorderRadius.circular(25),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Background pattern (optional decorative elements)
              Positioned(
                top: -20,
                right: -20,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                bottom: -15,
                left: -15,
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    shape: BoxShape.circle,
                  ),
                ),
              ),

              // Main content
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  children: [
                    // Character avatar
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: _buildCharacterAvatar(),
                      ),
                    ),

                    const SizedBox(width: 20),

                    // Character info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            widget.character.name,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              shadows: [
                                Shadow(
                                  color: Colors.black26,
                                  blurRadius: 5,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.character.description,
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              widget.character.personality.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Tap indicator
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.3),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.touch_app,
                        color: Colors.white,
                        size: 24,
                      ),
                    )
                        .animate()
                        .fadeIn(duration: 300.ms),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCharacterAvatar() {
    if (widget.character.id == 'sniffy') {
      // Sniffy the Puppy - using dog emoji with decorative elements
      return Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            colors: [Color(0xFFFFF176), Color(0xFFFFD54F), Color(0xFFFFB74D)],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Main Sniffy dog emoji
            Text(
              '🐶',
              style: TextStyle(
                fontSize: 60,
                height: 1.0,
              ),
            ),
            // Playful sparkles around Sniffy
            Positioned(
              top: 10,
              right: 15,
              child: Text(
                '✨',
                style: TextStyle(fontSize: 16),
              ),
            ),
            Positioned(
              top: 20,
              left: 10,
              child: Text(
                '🎾',
                style: TextStyle(fontSize: 12),
              ),
            ),
            Positioned(
              bottom: 15,
              right: 10,
              child: Text(
                '💫',
                style: TextStyle(fontSize: 14),
              ),
            ),
          ],
        ),
      );
    } else if (widget.character.id == 'luna') {
      // Luna the Kitten - using cat emoji with magical elements
      return Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            colors: [Color(0xFFE8BBE8), Color(0xFFD1A3D1), Color(0xFFBA68C8)],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Main Luna cat emoji
            Text(
              '🐱',
              style: TextStyle(
                fontSize: 60,
                height: 1.0,
              ),
            ),
            // Magical elements around Luna
            Positioned(
              top: 10,
              right: 15,
              child: Text(
                '🌙',
                style: TextStyle(fontSize: 16),
              ),
            ),
            Positioned(
              top: 20,
              left: 10,
              child: Text(
                '⭐',
                style: TextStyle(fontSize: 12),
              ),
            ),
            Positioned(
              bottom: 15,
              right: 10,
              child: Text(
                '✨',
                style: TextStyle(fontSize: 14),
              ),
            ),
          ],
        ),
      );
    } else {
      // Default fallback
      return Container(
        color: const Color(0xFF4CAF50),
        child: const Icon(
          Icons.child_care,
          size: 60,
          color: Colors.white,
        ),
      );
    }
  }
}