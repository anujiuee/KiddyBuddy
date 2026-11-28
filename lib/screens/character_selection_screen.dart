import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/character.dart';
import '../providers/app_provider.dart';
import '../widgets/character_card.dart';

class CharacterSelectionScreen extends StatelessWidget {
  final VoidCallback? onCharacterSelected;
  
  const CharacterSelectionScreen({super.key, this.onCharacterSelected});

  @override
  Widget build(BuildContext context) {
    final characters = Character.getAllCharacters();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
                decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFF6B6B), // Bright coral red
              Color(0xFFFFE066), // Bright yellow
              Color(0xFF4ECDC4), // Bright turquoise
              Color(0xFF45B7D1), // Bright blue
              Color(0xFF96CEB4), // Bright mint green
            ],
            stops: [0.0, 0.25, 0.5, 0.75, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // Fun floating decorative elements for kids
            Positioned(
              top: 80,
              right: 30,
              child: Text('🎪', style: TextStyle(fontSize: 35))
                  .animate(onPlay: (controller) => controller.repeat())
                  .fadeIn(duration: 300.ms)
                  .then()
                  .rotate(duration: 2000.ms)
                  .then()
                  .scale(begin: Offset(1.0, 1.0), end: Offset(1.2, 1.2), duration: 1000.ms)
                  .then()
                  .scale(begin: Offset(1.2, 1.2), end: Offset(1.0, 1.0), duration: 1000.ms),
            ),
            Positioned(
              top: 180,
              left: 25,
              child: Text('🎨', style: TextStyle(fontSize: 32))
                  .animate(onPlay: (controller) => controller.repeat())
                  .fadeIn(delay: 100.ms, duration: 300.ms)
                  .then()
                  .slideX(begin: 0, end: 10, duration: 1500.ms)
                  .then()
                  .slideX(begin: 10, end: 0, duration: 1500.ms),
            ),
            Positioned(
              top: 280,
              right: 40,
              child: Text('🎈', style: TextStyle(fontSize: 38))
                  .animate(onPlay: (controller) => controller.repeat())
                  .fadeIn(delay: 200.ms, duration: 300.ms)
                  .then()
                  .slideY(begin: 0, end: -15, duration: 2000.ms)
                  .then()
                  .slideY(begin: -15, end: 0, duration: 2000.ms),
            ),
            Positioned(
              top: 380,
              left: 35,
              child: Text('🌈', style: TextStyle(fontSize: 30))
                  .animate(onPlay: (controller) => controller.repeat())
                  .fadeIn(delay: 250.ms, duration: 300.ms)
                  .then()
                  .shimmer(duration: 2000.ms, color: Colors.white.withOpacity(0.5))
                  .then()
                  .fadeOut(duration: 500.ms)
                  .then()
                  .fadeIn(duration: 500.ms),
            ),
            Positioned(
              bottom: 250,
              right: 25,
              child: Text('🎭', style: TextStyle(fontSize: 33))
                  .animate(onPlay: (controller) => controller.repeat())
                  .fadeIn(delay: 300.ms, duration: 300.ms)
                  .then()
                  .rotate(duration: 3000.ms)
                  .then()
                  .scale(begin: Offset(1.0, 1.0), end: Offset(1.1, 1.1), duration: 1000.ms)
                  .then()
                  .scale(begin: Offset(1.1, 1.1), end: Offset(1.0, 1.0), duration: 1000.ms),
            ),
            Positioned(
              bottom: 180,
              left: 20,
              child: Text('🎵', style: TextStyle(fontSize: 28))
                  .animate(onPlay: (controller) => controller.repeat())
                  .fadeIn(delay: 350.ms, duration: 300.ms)
                  .then()
                  .slideX(begin: 0, end: 8, duration: 1000.ms)
                  .then()
                  .slideX(begin: 8, end: -8, duration: 2000.ms)
                  .then()
                  .slideX(begin: -8, end: 0, duration: 1000.ms),
            ),
            
            // Main content
            SafeArea(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
              children: [
                // Header section
                const SizedBox(height: 20),
                
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '🎭',
                      style: TextStyle(fontSize: 48),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        'Choose Your Buddy!',
                        style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                              color: Colors.white,
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              shadows: [
                                const Shadow(
                                  color: Color(0xFF0288D1),
                                  blurRadius: 15,
                                  offset: Offset(0, 3),
                                ),
                                const Shadow(
                                  color: Colors.black38,
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '🎮',
                      style: TextStyle(fontSize: 48),
                    ),
                  ],
                )
                                            .animate()
                        .fadeIn(duration: 200.ms)
                        .slideY(begin: -0.2, duration: 200.ms, curve: Curves.easeOut),

                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.4),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 15,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Text(
                    '🌟 Pick a friend to talk and play with! 🌟',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          shadows: [
                            Shadow(
                              color: Colors.black26,
                              blurRadius: 5,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                    textAlign: TextAlign.center,
                  ),
                )
                                            .animate()
                        .fadeIn(delay: 50.ms, duration: 200.ms)
                        .slideY(begin: -0.2, duration: 200.ms, curve: Curves.easeOut),

                const SizedBox(height: 40),

                // Character cards
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                      // First character (Tino)
                      CharacterCard(
                        character: characters[0],
                        onTap: () => _selectCharacter(context, characters[0]),
                      )
                                                  .animate()
                        .fadeIn(delay: 100.ms, duration: 200.ms)
                        .slideX(begin: -0.2, duration: 200.ms, curve: Curves.easeOut)
                        .scale(begin: Offset(0.95, 0.95), duration: 200.ms),

                      const SizedBox(height: 30),

                      // Second character (RoboRonny)
                      CharacterCard(
                        character: characters[1],
                        onTap: () => _selectCharacter(context, characters[1]),
                      )
                                                  .animate()
                        .fadeIn(delay: 150.ms, duration: 200.ms)
                        .slideX(begin: 0.2, duration: 200.ms, curve: Curves.easeOut)
                        .scale(begin: Offset(0.95, 0.95), duration: 200.ms),

                      const SizedBox(height: 40),

                      // Fun instruction text with rainbow effect
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFFFF6B6B).withOpacity(0.9), // Coral
                              Color(0xFF4ECDC4).withOpacity(0.9), // Turquoise
                              Color(0xFFFFE082).withOpacity(0.9), // Yellow
                            ],
                          ),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: Colors.white,
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 20,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.mic,
                                color: Color(0xFF6B73FF),
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Flexible(
                              child: Text(
                                '👆 Tap to choose, then start talking! 🎤',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black38,
                                          blurRadius: 3,
                                          offset: Offset(0, 1),
                                        ),
                                      ],
                                    ),
                              ),
                            ),
                          ],
                        ),
                      )
                          .animate()
                          .fadeIn(delay: 400.ms, duration: 400.ms)
                          .slideY(begin: 0.3, duration: 400.ms, curve: Curves.easeOut),
                    ],
                  ),

                const SizedBox(height: 30),

                // Bottom section with parent info
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        color: Colors.white.withOpacity(0.8),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Safe',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(width: 16),
                      Icon(
                        Icons.school_outlined,
                        color: Colors.white.withOpacity(0.8),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Educational',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(width: 16),
                      Icon(
                        Icons.celebration_outlined,
                        color: Colors.white.withOpacity(0.8),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Fun',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                )
                    .animate()
                    .fadeIn(delay: 500.ms, duration: 400.ms)
                    .scale(begin: Offset(0.9, 0.9), duration: 400.ms),
                  ],
                ),
              ),
            ),
          ),
          ],
        ),
      ),
    );
  }

  void _selectCharacter(BuildContext context, Character character) async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    
    // Reduce delay for faster transition
    await Future.delayed(const Duration(milliseconds: 50));
    
    // Select the character
    await appProvider.selectCharacter(character);
    
    // Call the callback to proceed to chat screen
    onCharacterSelected?.call();
  }
}