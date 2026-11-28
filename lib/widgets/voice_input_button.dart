import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class VoiceInputButton extends StatelessWidget {
  final bool isListening;
  final bool isLoading;
  final bool isSpeaking;
  final VoidCallback onPressed;

  const VoiceInputButton({
    super.key,
    required this.isListening,
    required this.isLoading,
    required this.isSpeaking,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    Color primaryColor;
    Color secondaryColor;
    IconData iconData;
    String label;
    String emoji;

    if (isListening) {
      primaryColor = const Color(0xFFFF6B6B);
      secondaryColor = const Color(0xFFFF8E8E);
      iconData = Icons.stop_circle_rounded;
      label = 'Stop Listening';
      emoji = '🛑';
    } else if (isSpeaking) {
      primaryColor = const Color(0xFFFFA726);
      secondaryColor = const Color(0xFFFFCC80);
      iconData = Icons.volume_up_rounded;
      label = 'I\'m Talking!';
      emoji = '🗣️';
    } else if (isLoading) {
      primaryColor = const Color(0xFF9C27B0);
      secondaryColor = const Color(0xFFBA68C8);
      iconData = Icons.psychology_rounded;
      label = 'Thinking...';
      emoji = '🤔';
    } else {
      primaryColor = const Color(0xFF4CAF50);
      secondaryColor = const Color(0xFF81C784);
      iconData = Icons.mic_rounded;
      label = 'Tap to Talk!';
      emoji = '🎤';
    }

    return GestureDetector(
      onTap: isLoading ? null : onPressed,
      child: Container(
        height: 80,
        margin: const EdgeInsets.symmetric(horizontal: 20),
        child: Stack(
          children: [
            // Outer glow ring (always visible)
            Center(
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      primaryColor.withOpacity(0.1),
                      primaryColor.withOpacity(0.3),
                      primaryColor.withOpacity(0.0),
                    ],
                    stops: const [0.0, 0.7, 1.0],
                  ),
                ),
              ),
            )
                .animate(onPlay: (controller) => controller.repeat())
                .scale(
                  begin: const Offset(0.8, 0.8),
                  end: const Offset(1.2, 1.2),
                  duration: 2000.ms,
                  curve: Curves.easeInOut,
                )
                .fadeIn(duration: 1000.ms)
                .then()
                .fadeOut(duration: 1000.ms),

            // Listening pulse rings
            if (isListening) ...[
              Center(
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: primaryColor.withOpacity(0.6),
                      width: 3,
                    ),
                  ),
                ),
              )
                  .animate(onPlay: (controller) => controller.repeat())
                  .scale(
                    begin: const Offset(1.0, 1.0),
                    end: const Offset(1.5, 1.5),
                    duration: 1500.ms,
                    curve: Curves.easeOut,
                  )
                  .fadeIn(duration: 200.ms)
                  .then()
                  .fadeOut(duration: 1300.ms),
              
              Center(
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: primaryColor.withOpacity(0.4),
                      width: 2,
                    ),
                  ),
                ),
              )
                  .animate(onPlay: (controller) => controller.repeat())
                  .scale(
                    delay: 500.ms,
                    begin: const Offset(1.0, 1.0),
                    end: const Offset(1.8, 1.8),
                    duration: 1500.ms,
                    curve: Curves.easeOut,
                  )
                  .fadeIn(duration: 200.ms)
                  .then()
                  .fadeOut(duration: 1300.ms),
            ],

            // Main button
            Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.elasticOut,
                width: isListening ? 85 : 75,
                height: isListening ? 85 : 75,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      primaryColor,
                      secondaryColor,
                      primaryColor.withOpacity(0.8),
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withOpacity(0.4),
                      blurRadius: isListening ? 30 : 15,
                      offset: const Offset(0, 8),
                      spreadRadius: isListening ? 5 : 2,
                    ),
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // Background sparkles
                    if (!isLoading) ..._buildSparkles(primaryColor),
                    
                    // Main icon
                    Center(
                      child: Icon(
                        iconData,
                        color: Colors.white,
                        size: isListening ? 35 : 32,
                        shadows: const [
                          Shadow(
                            color: Colors.black26,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      )
                          .animate(
                            onPlay: isListening || isSpeaking
                                ? (controller) => controller.repeat()
                                : null,
                          )
                          .scale(
                            begin: const Offset(1.0, 1.0),
                            end: const Offset(1.1, 1.1),
                            duration: 800.ms,
                            curve: Curves.easeInOut,
                          )
                          .then()
                          .scale(
                            begin: const Offset(1.1, 1.1),
                            end: const Offset(1.0, 1.0),
                            duration: 800.ms,
                            curve: Curves.easeInOut,
                          ),
                    ),

                    // Loading indicator
                    if (isLoading)
                      Center(
                        child: SizedBox(
                          width: 30,
                          height: 30,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white.withOpacity(0.9),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            )
                .animate()
                .scale(
                  begin: const Offset(0.8, 0.8),
                  duration: 300.ms,
                  curve: Curves.elasticOut,
                ),

            // Fun emoji indicator
            if (!isLoading)
              Positioned(
                top: 0,
                right: 0,
                left: 0,
                child: Center(
                  child: Text(
                    emoji,
                    style: const TextStyle(fontSize: 24),
                  )
                      .animate(onPlay: (controller) => controller.repeat())
                      .slideY(
                        begin: 0,
                        end: -10,
                        duration: 1000.ms,
                        curve: Curves.easeInOut,
                      )
                      .then()
                      .slideY(
                        begin: -10,
                        end: 0,
                        duration: 1000.ms,
                        curve: Curves.easeInOut,
                      ),
                ),
              ),

            // Label text below button
            Positioned(
              bottom: -25,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: primaryColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              )
                  .animate()
                  .fadeIn(delay: 200.ms, duration: 300.ms)
                  .slideY(begin: 0.5, duration: 300.ms),
            ),

            // Sound wave indicators for listening
            if (isListening) ..._buildSoundWaveIndicators(primaryColor),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSparkles(Color color) {
    return [
      // Top sparkle
      Positioned(
        top: 8,
        right: 15,
        child: Container(
          width: 4,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
        )
            .animate(onPlay: (controller) => controller.repeat())
            .fadeIn(duration: 500.ms)
            .then()
            .fadeOut(duration: 500.ms)
            .then()
            .fadeIn(duration: 800.ms)
            .then()
            .fadeOut(duration: 300.ms),
      ),
      
      // Left sparkle
      Positioned(
        left: 12,
        top: 25,
        child: Container(
          width: 3,
          height: 3,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.8),
            shape: BoxShape.circle,
          ),
        )
            .animate(onPlay: (controller) => controller.repeat())
            .fadeIn(delay: 200.ms, duration: 600.ms)
            .then()
            .fadeOut(duration: 400.ms)
            .then()
            .fadeIn(duration: 700.ms)
            .then()
            .fadeOut(duration: 500.ms),
      ),
      
      // Bottom right sparkle
      Positioned(
        bottom: 10,
        right: 8,
        child: Container(
          width: 3,
          height: 3,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            shape: BoxShape.circle,
          ),
        )
            .animate(onPlay: (controller) => controller.repeat())
            .fadeIn(delay: 400.ms, duration: 400.ms)
            .then()
            .fadeOut(duration: 600.ms)
            .then()
            .fadeIn(duration: 500.ms)
            .then()
            .fadeOut(duration: 400.ms),
      ),
    ];
  }

  List<Widget> _buildSoundWaveIndicators(Color color) {
    return [
      // Left side sound waves
      Positioned(
        left: 10,
        top: 20,
        child: Column(
          children: [
            _buildSoundBar(8, 0, color),
            const SizedBox(height: 3),
            _buildSoundBar(15, 100, color),
            const SizedBox(height: 3),
            _buildSoundBar(12, 200, color),
            const SizedBox(height: 3),
            _buildSoundBar(10, 300, color),
          ],
        ),
      ),

      // Right side sound waves
      Positioned(
        right: 10,
        top: 20,
        child: Column(
          children: [
            _buildSoundBar(12, 50, color),
            const SizedBox(height: 3),
            _buildSoundBar(8, 150, color),
            const SizedBox(height: 3),
            _buildSoundBar(14, 250, color),
            const SizedBox(height: 3),
            _buildSoundBar(9, 350, color),
          ],
        ),
      ),
    ];
  }

  Widget _buildSoundBar(double height, int delay, Color color) {
    return Container(
      width: 3,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withOpacity(0.8),
            color.withOpacity(0.6),
          ],
        ),
        borderRadius: BorderRadius.circular(2),
      ),
    )
        .animate(onPlay: (controller) => controller.repeat())
        .scaleY(
          delay: Duration(milliseconds: delay),
          duration: 600.ms,
          begin: 0.3,
          end: 1.0,
          curve: Curves.easeInOut,
        )
        .then()
        .scaleY(
          duration: 600.ms,
          begin: 1.0,
          end: 0.3,
          curve: Curves.easeInOut,
        );
  }
}