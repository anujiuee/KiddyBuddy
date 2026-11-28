class LanguageService {
  static LanguageService? _instance;
  static LanguageService get instance => _instance ??= LanguageService._internal();
  
  LanguageService._internal();

  // Language code mappings - LIMITED TO HINDI AND ENGLISH ONLY
  static const Map<String, String> languageNames = {
    'en': 'English',
    'hi': 'Hindi',
  };

  /// Detects the language of the given text - LIMITED TO HINDI AND ENGLISH ONLY
  /// Simplified detection for faster performance
  Future<String> detectLanguage(String text) async {
    if (text.trim().isEmpty) return 'en'; // Default to English

    // Simple detection for Hindi vs English
    final hindiPattern = RegExp(r'[\u0900-\u097F]'); // Devanagari script
    if (hindiPattern.hasMatch(text)) {
      print('🔍 Fast detection: Hindi detected');
      return 'hi';
    }
    
    // Check for common Hindi romanized words
    final lowerText = text.toLowerCase().trim();
    final hindiRomanizedPatterns = [
      RegExp(r'\b(kya|aap|main|mein|kar|hai|hain|ho|hoon|kaise|kaun|kahan|kab|kyun)\b'),
      RegExp(r'\b(namaste|dhanyawad|accha|theek|haan|nahin|nahi|tum|tu|woh|wo|ye|yeh)\b'),
    ];
    
    if (hindiRomanizedPatterns.any((pattern) => pattern.hasMatch(lowerText))) {
      print('🔍 Fast detection: Hindi romanized detected');
      return 'hi';
    }
    
    print('🔍 Fast detection: English (default)');
    return 'en';
  }

  /// Gets the display name for a language code
  String getLanguageName(String languageCode) {
    return languageNames[languageCode] ?? 'English';
  }
}