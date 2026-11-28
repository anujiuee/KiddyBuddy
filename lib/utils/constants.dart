class AppConstants {
  // App Info
  static const String appName = 'KiddyBuddy';
  static const String appVersion = '1.0.0';
  static const String appDescription = 'A voice-based AI companion for children aged 4-10';

  // Colors
  static const int primaryColorValue = 0xFF6B73FF;
  static const int tinoColorValue = 0xFFFFCC02;
  static const int ronnyColorValue = 0xFF4CAF50;

  // API Configuration
  static const String openaiBaseUrl = 'https://api.openai.com/v1/chat/completions';
  
  // Voice Settings
  static const double defaultSpeechRate = 0.4; // Slower for children
  static const double defaultVolume = 0.8;
  static const double defaultPitch = 1.1; // Slightly higher pitch

  // Safety Keywords (content to avoid)
  static const List<String> prohibitedKeywords = [
    'violence', 'scary', 'death', 'kill', 'hurt', 'blood', 'weapon',
    'adult', 'inappropriate', 'hate', 'bad words', 'drugs', 'alcohol',
    'cigarette', 'smoking', 'drinking', 'fighting', 'war', 'gun',
    'knife', 'dangerous', 'poison', 'suicide', 'murder'
  ];

  // Story Keywords
  static const List<String> storyKeywords = [
    'story', 'tell me', 'once upon', 'bedtime', 'fairy tale',
    'adventure', 'princess', 'dragon', 'magic', 'castle',
    'unicorn', 'forest', 'kingdom', 'treasure', 'quest'
  ];

  // Question Keywords
  static const List<String> questionStarters = [
    'what', 'why', 'how', 'where', 'when', 'who', 'which',
    'can you', 'do you', 'will you', 'are you', 'is it'
  ];

  // Default Responses
  static const Map<String, String> defaultResponses = {
    'tino_welcome': "Hello there, little friend! I'm Tino the Teddy, and I'm so happy to meet you! Would you like to hear a story, or do you have questions for me?",
    'ronny_welcome': "Beep beep! Hi there! I'm RoboRonny, your fun robot buddy! I know lots of cool facts and love to chat. What would you like to talk about?",
    'tino_safety': "Oh my! Let's talk about something nice and happy instead. How about I tell you about the friendly animals in the forest?",
    'ronny_safety': "Beep beep! My circuits say let's talk about something fun and positive! Did you know butterflies taste with their feet?",
    'tino_error': "Oh dear, I'm feeling a bit sleepy right now. Can you ask me again in a moment?",
    'ronny_error': "Oops! My circuits need a quick recharge. Can you try asking me again?",
  };

  // Default Stories
  static const Map<String, String> defaultStories = {
    'tino': '''Once upon a time, in a cozy meadow, there lived a little bunny named Luna. 
Every night, Luna would look up at the twinkling stars and make a wish. 
One special night, a gentle star came down to visit Luna and granted her wish - 
to help all the forest animals have the sweetest dreams. From that night on, 
Luna became the dream keeper of the forest, sprinkling magical stardust to give 
everyone wonderful dreams. And they all slept peacefully ever after. The end.''',
    
    'ronny': '''In a land of circuits and gears, there was a little robot named Spark who loved to learn. 
Every day, Spark would discover amazing facts about the world. One day, Spark learned that 
octopuses have three hearts! "Wow!" said Spark, "That means they have extra love to share!" 
Spark decided to share this fun fact with all the robot friends, and soon everyone was 
sharing cool facts and making new friends. Learning together made everything more fun! The end.''',
  };

  // Animations
  static const int splashDuration = 3000; // milliseconds
  static const int messageFadeDuration = 400; // milliseconds
  static const int typingIndicatorSpeed = 600; // milliseconds

  // UI Constants
  static const double characterAvatarSize = 120;
  static const double messageAvatarSize = 40;
  static const double voiceButtonHeight = 60;
  static const double maxMessageWidth = 0.75; // percentage of screen width

  // Audio Settings
  static const int maxListeningDuration = 30; // seconds
  static const int speechPauseDetection = 3; // seconds
  static const double minConfidenceLevel = 0.5; // speech recognition confidence

  // Development Settings
  static const bool isDevelopment = true;
  static const bool enableDebugLogs = true;
  static const bool enableMockAI = false; // For testing without API key
}