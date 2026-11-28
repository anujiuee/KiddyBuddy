import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onEnterPressed;
  
  const SplashScreen({super.key, required this.onEnterPressed});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // No auto-navigation - user must click Enter button
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Fun custom app logo
                Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFF4081), // Bright pink
                        Color(0xFFFF9800), // Bright orange
                        Color(0xFFE91E63), // Deep pink
                      ],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 35,
                        offset: const Offset(0, 18),
                      ),
                      BoxShadow(
                        color: Color(0xFFFF4081).withOpacity(0.7),
                        blurRadius: 50,
                        offset: const Offset(0, 0),
                        spreadRadius: 8,
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Background sparkles
                      Positioned(
                        top: 20,
                        left: 25,
                        child: Text('✨', style: TextStyle(fontSize: 16))
                            .animate(onPlay: (controller) => controller.repeat())
                            .fadeIn(duration: 1000.ms)
                            .then()
                            .fadeOut(duration: 1000.ms),
                      ),
                      Positioned(
                        top: 35,
                        right: 20,
                        child: Text('⭐', style: TextStyle(fontSize: 14))
                            .animate(onPlay: (controller) => controller.repeat())
                            .fadeIn(delay: 500.ms, duration: 1000.ms)
                            .then()
                            .fadeOut(duration: 1000.ms),
                      ),
                      Positioned(
                        bottom: 25,
                        left: 20,
                        child: Text('💫', style: TextStyle(fontSize: 12))
                            .animate(onPlay: (controller) => controller.repeat())
                            .fadeIn(delay: 800.ms, duration: 1000.ms)
                            .then()
                            .fadeOut(duration: 1000.ms),
                      ),
                      
                      // Main characters
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Microphone at top
                            Text('🎤', style: TextStyle(fontSize: 24))
                                .animate(onPlay: (controller) => controller.repeat())
                                .scale(
                                  begin: Offset(1.0, 1.0),
                                  end: Offset(1.2, 1.2),
                                  duration: 1500.ms,
                                  curve: Curves.easeInOut,
                                )
                                .then()
                                .scale(
                                  begin: Offset(1.2, 1.2),
                                  end: Offset(1.0, 1.0),
                                  duration: 1500.ms,
                                  curve: Curves.easeInOut,
                                ),
                            
                            SizedBox(height: 8),
                            
                            // Characters row
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('🐶', style: TextStyle(fontSize: 36))
                                    .animate(onPlay: (controller) => controller.repeat())
                                    .rotate(
                                      begin: -0.1,
                                      end: 0.1,
                                      duration: 2000.ms,
                                      curve: Curves.easeInOut,
                                    )
                                    .then()
                                    .rotate(
                                      begin: 0.1,
                                      end: -0.1,
                                      duration: 2000.ms,
                                      curve: Curves.easeInOut,
                                    ),
                                SizedBox(width: 12),
                                Text('🐱', style: TextStyle(fontSize: 36))
                                    .animate(onPlay: (controller) => controller.repeat())
                                    .rotate(
                                      begin: 0.1,
                                      end: -0.1,
                                      duration: 2000.ms,
                                      curve: Curves.easeInOut,
                                    )
                                    .then()
                                    .rotate(
                                      begin: -0.1,
                                      end: 0.1,
                                      duration: 2000.ms,
                                      curve: Curves.easeInOut,
                                    ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
                    .animate()
                    .scale(
                      duration: 400.ms,
                      curve: Curves.easeOutBack,
                    )
                    .fadeIn(duration: 200.ms),

                const SizedBox(height: 40),

                // App name - colorful and fun
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white,
                        Color(0xFFFFF176), // Bright light yellow
                      ],
                    ),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: Color(0xFFFF9800), // Bright orange border
                      width: 4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 30,
                        offset: const Offset(0, 15),
                      ),
                      BoxShadow(
                        color: Color(0xFFFF9800).withOpacity(0.5),
                        blurRadius: 35,
                        offset: const Offset(0, 0),
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('🌟', style: TextStyle(fontSize: 32)),
                      SizedBox(width: 10),
                      Text(
                        'NoorKu',
                        style: TextStyle(
                          color: Color(0xFF2E7D32), // Dark green - very visible
                          fontSize: 52,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          shadows: [
                            Shadow(
                              color: Colors.white,
                              blurRadius: 8,
                              offset: Offset(0, 0),
                            ),
                            Shadow(
                              color: Color(0xFFFF6B6B),
                              blurRadius: 12,
                              offset: Offset(2, 2),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 10),
                      Text('🌈', style: TextStyle(fontSize: 32)),
                    ],
                  ),
                )
                    .animate()
                    .fadeIn(delay: 50.ms, duration: 300.ms)
                    .slideY(begin: 0.2, delay: 50.ms, duration: 300.ms)
                    .scale(begin: const Offset(0.8, 0.8), delay: 50.ms, duration: 300.ms),

                const SizedBox(height: 20),

                // Simple tagline
                const Text(
                  'Your Voice AI Friend',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1,
                    shadows: [
                      Shadow(
                        color: Colors.black26,
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                )
                    .animate()
                    .fadeIn(delay: 100.ms, duration: 300.ms)
                    .slideY(begin: 0.2, delay: 100.ms, duration: 300.ms),

                const SizedBox(height: 50),

                // Mirrored animations - Sniffy left, Luna right
                Container(
                  width: 280,
                  height: 60,
                  child: Stack(
                    children: [
                      // LEFT HALF - Sniffy chasing tennis ball
                      Positioned(
                        top: 20,
                        left: 10,
                        child: Text('🎾', style: const TextStyle(fontSize: 22))
                            .animate(onPlay: (controller) => controller.repeat())
                            .moveX(
                              begin: 0,
                              end: 80,
                              duration: 2000.ms,
                              curve: Curves.easeInOut,
                            )
                            .moveY(
                              begin: 0,
                              end: -8,
                              duration: 1000.ms,
                              curve: Curves.easeInOut,
                            )
                            .then()
                            .moveY(
                              begin: -8,
                              end: 0,
                              duration: 1000.ms,
                              curve: Curves.easeInOut,
                            ),
                      ),
                      
                      Positioned(
                        top: 20,
                        left: -20,
                        child: Text('🐶', style: const TextStyle(fontSize: 22))
                            .animate(onPlay: (controller) => controller.repeat())
                            .moveX(
                              begin: 0,
                              end: 80,
                              duration: 2000.ms,
                              curve: Curves.easeInOut,
                              delay: 200.ms,
                            ),
                      ),

                      // RIGHT HALF - Luna chasing yarn ball (mirrored)
                      Positioned(
                        top: 20,
                        right: 10,
                        child: Text('🧶', style: const TextStyle(fontSize: 22))
                            .animate(onPlay: (controller) => controller.repeat())
                            .moveX(
                              begin: 0,
                              end: -80,
                              duration: 2000.ms,
                              curve: Curves.easeInOut,
                            )
                            .moveY(
                              begin: 0,
                              end: -8,
                              duration: 1000.ms,
                              curve: Curves.easeInOut,
                            )
                            .then()
                            .moveY(
                              begin: -8,
                              end: 0,
                              duration: 1000.ms,
                              curve: Curves.easeInOut,
                            ),
                      ),
                      
                      Positioned(
                        top: 20,
                        right: -20,
                        child: Text('🐱', style: const TextStyle(fontSize: 22))
                            .animate(onPlay: (controller) => controller.repeat())
                            .moveX(
                              begin: 0,
                              end: -80,
                              duration: 2000.ms,
                              curve: Curves.easeInOut,
                              delay: 200.ms,
                            ),
                      ),
                    ],
                  ),
                )
                    .animate()
                    .fadeIn(delay: 150.ms, duration: 300.ms),

                const SizedBox(height: 25),

                // Combined loading text for both characters
                Text(
                  'Sniffy and Luna are getting ready to play!',
                  style: const TextStyle(
                    color: Color(0xFFFFB74D), // Same orange for both
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    shadows: [
                      Shadow(
                        color: Colors.black26,
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                )
                    .animate()
                    .fadeIn(delay: 200.ms, duration: 300.ms),

                const SizedBox(height: 50),

                // Enhanced Enter button with bounce animation
                GestureDetector(
                  onTapDown: (_) {},
                  onTapUp: (_) {},
                  onTap: widget.onEnterPressed,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF4ECDC4), // Turquoise
                          Color(0xFF44A08D), // Green-blue
                          Color(0xFF093637), // Dark teal
                        ],
                      ),
                      borderRadius: BorderRadius.circular(35),
                      border: Border.all(
                        color: Colors.white,
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.25),
                          blurRadius: 25,
                          offset: const Offset(0, 12),
                        ),
                        BoxShadow(
                          color: const Color(0xFF4ECDC4).withOpacity(0.5),
                          blurRadius: 35,
                          offset: const Offset(0, 0),
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 20),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('🚀', style: const TextStyle(fontSize: 24)),
                          const SizedBox(width: 12),
                          Text(
                            'Enter NoorKu',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 1,
                              shadows: [
                                Shadow(
                                  color: Colors.black26,
                                  blurRadius: 8,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text('✨', style: const TextStyle(fontSize: 24)),
                        ],
                      ),
                    ),
                  ),
                )
                    .animate()
                    .fadeIn(delay: 250.ms, duration: 300.ms)
                    .slideY(begin: 0.2, delay: 250.ms, duration: 300.ms)
                    .scale(
                      begin: const Offset(0.8, 0.8),
                      delay: 250.ms,
                      duration: 500.ms,
                      curve: Curves.elasticOut,
                    )
                    .then()
                    .animate(onPlay: (controller) => controller.repeat(reverse: true))
                    .scale(
                      begin: const Offset(1.0, 1.0),
                      end: const Offset(1.05, 1.05),
                      duration: 1000.ms,
                      curve: Curves.easeInOut,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}