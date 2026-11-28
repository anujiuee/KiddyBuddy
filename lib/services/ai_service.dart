import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/character.dart';
import 'language_service.dart';

enum AIProvider { gemini, intelligentFallback }

class AIService {
  // Try providers in order of preference
  static const AIProvider _primaryProvider = AIProvider.gemini;
  
  // API Configuration
  static const String _geminiApiKey = 'YOUR_ACTUAL_GEMINI_KEY_HERE';


  
  // API URLs
  static const String _geminiBaseUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent';



  // Content safety keywords to filter out
  static const List<String> _prohibitedContent = [
    'violence', 'scary', 'death', 'kill', 'hurt', 'blood', 'weapon',
    'adult', 'inappropriate', 'hate', 'bad words', 'drugs', 'alcohol'
  ];

  Future<Map<String, String>> getCharacterResponse({
    required String userMessage,
    required Character character,
    List<String> conversationHistory = const [],
  }) async {
    // Detect the language of the user message using ML
    final languageService = LanguageService.instance;
    final detectedLanguage = await languageService.detectLanguage(userMessage);
    final languageName = languageService.getLanguageName(detectedLanguage);
    
    print('🌐 Detected language: $languageName ($detectedLanguage)');

    try {
      // Safety check on user input
      if (_containsProhibitedContent(userMessage)) {
        return _getSafetyResponse(character, detectedLanguage);
      }

      // Try primary provider first
      try {
        final response = await _getResponseFromProvider(
          _primaryProvider,
          userMessage,
          character,
          conversationHistory,
          detectedLanguage,
        );
        if (response != null) {
          return {
            'response': response,
            'detectedLanguage': detectedLanguage,
          };
        }
      } catch (e) {
        print('Primary provider failed: $e');
      }



      // Use intelligent fallback
      print('All APIs failed, using intelligent fallback');
      return {
        'response': _getIntelligentResponse(userMessage, character, detectedLanguage),
        'detectedLanguage': detectedLanguage,
      };
      
    } catch (e) {
      print('AI Service Exception: $e');
      return {
        'response': _getIntelligentResponse(userMessage, character, detectedLanguage),
        'detectedLanguage': detectedLanguage,
      };
    }
  }

  Future<String?> _getResponseFromProvider(
    AIProvider provider,
    String userMessage,
    Character character,
    List<String> conversationHistory,
    String detectedLanguage,
  ) async {
    switch (provider) {
      case AIProvider.gemini:
        return await _getGeminiResponse(userMessage, character, conversationHistory, detectedLanguage);


      case AIProvider.intelligentFallback:
        return _getIntelligentResponse(userMessage, character, detectedLanguage);
    }
  }

  Future<String?> _getGeminiResponse(
    String userMessage,
    Character character,
    List<String> conversationHistory,
    String detectedLanguage,
  ) async {
    if (_geminiApiKey == 'YOUR_ACTUAL_GEMINI_KEY_HERE') {
      throw Exception('Gemini API key not configured');
    }

    final languageService = LanguageService.instance;
    final languageName = languageService.getLanguageName(detectedLanguage);
    
    final nativeScriptInstruction = _getNativeScriptInstruction(detectedLanguage);
    final languageSpecificSoundInstruction = _getLanguageSpecificSoundInstruction(detectedLanguage, character);
    
    // Detect learning mode context
    final learningModeContext = _detectLearningModeContext(userMessage, conversationHistory);
    
    final prompt = '''${character.systemPrompt}

Previous conversation:
${conversationHistory.join('\n')}

Child says: "$userMessage"

LEARNING MODE CONTEXT:
$learningModeContext

CRITICAL LANGUAGE INSTRUCTION:
The child is speaking in $languageName. You MUST respond ONLY in $languageName using its native script.
$nativeScriptInstruction

$languageSpecificSoundInstruction

IMPORTANT RULES:
- Do NOT mix languages in your response
- Do NOT provide romanized versions in parentheses
- Use ONLY the native script for $languageName
- Keep response short and child-friendly (max 2 sentences)
$learningModeContext

Respond as ${character.name}:''';

    final response = await http.post(
      Uri.parse(_geminiBaseUrl),
      headers: {
        'Content-Type': 'application/json',
        'X-goog-api-key': _geminiApiKey,
      },
      body: jsonEncode({
        'contents': [{
          'parts': [{'text': prompt}]
        }],
        'generationConfig': {
          'temperature': 0.7,
          'maxOutputTokens': 150,
        },
        'safetySettings': [
          {
            'category': 'HARM_CATEGORY_HARASSMENT',
            'threshold': 'BLOCK_ONLY_HIGH'
          },
          {
            'category': 'HARM_CATEGORY_HATE_SPEECH',
            'threshold': 'BLOCK_ONLY_HIGH'
          }
        ]
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      print('Gemini API Response: $data');
      final aiResponse = data['candidates'][0]['content']['parts'][0]['text'].toString().trim();
      print('Extracted AI Response: $aiResponse');
      
      if (_containsProhibitedContent(aiResponse)) {
        print('Content filtered for safety, using safety response');
        final safetyResult = _getSafetyResponse(character, detectedLanguage);
        return safetyResult['response']!;
      }
      
      return aiResponse;
    } else {
      print('Gemini Error: ${response.statusCode} - ${response.body}');
      return null;
    }
  }

  /// Get language-specific sound instructions to override English character sounds
  String _getLanguageSpecificSoundInstruction(String languageCode, Character character) {
    if (languageCode == 'en') {
      return ''; // Use default character sounds for English
    }
    
    // Only support Hindi as non-English language
    if (languageCode != 'hi') {
      return ''; // Fallback to English behavior for unsupported languages
    }
    
    if (character.id == 'sniffy') {
      return '''
SOUND OVERRIDE FOR HINDI:
- DO NOT use "Woof", "वूफ", or any English dog sounds
- Instead use natural Hindi expressions like "अरे!", "वाह!", "हाँ!", "ठीक है!"
- Be a friendly puppy character but speak naturally in Hindi without translating dog sounds
- Use Hindi exclamations and expressions appropriate for children''';
    } else if (character.id == 'luna') {
      return '''
SOUND OVERRIDE FOR HINDI:
- DO NOT use "Meow", "म्याऊँ", or any English cat sounds
- Instead use natural Hindi expressions like "वाह!", "कमाल!", "अच्छा!", "सच में!"
- Be a friendly kitten character but speak naturally in Hindi without translating cat sounds''';
    }
    
    return '';
  }







  /// Streams character response token by token for real-time conversation
  Stream<String> getCharacterResponseStream({
    required String userMessage,
    required Character character,
    required List<String> conversationHistory,
  }) async* {
    try {
      // Detect language first
      final languageService = LanguageService.instance;
      final detectedLanguage = await languageService.detectLanguage(userMessage);
      final languageName = languageService.getLanguageName(detectedLanguage);
      
      final nativeScriptInstruction = _getNativeScriptInstruction(detectedLanguage);
      final languageSpecificSoundInstruction = _getLanguageSpecificSoundInstruction(detectedLanguage, character);
      final learningModeContext = _detectLearningModeContext(userMessage, conversationHistory);
      
      final prompt = '''${character.systemPrompt}

Previous conversation:
${conversationHistory.join('\n')}

Child says: "$userMessage"

LEARNING MODE CONTEXT:
$learningModeContext

CRITICAL LANGUAGE INSTRUCTION:
The child is speaking in $languageName. You MUST respond ONLY in $languageName using its native script.
$nativeScriptInstruction

$languageSpecificSoundInstruction

IMPORTANT RULES:
- Do NOT mix languages in your response
- Do NOT provide romanized versions in parentheses  
- Use ONLY the native script for $languageName
- Keep response short and child-friendly (max 2 sentences)
- Respond naturally in a conversational way

Respond as ${character.name}:''';

      print('🤖 Streaming AI request for ${character.name}');

      // For now, simulate streaming by breaking regular response into chunks
      // This provides the streaming interface while using existing API
      final response = await _getGeminiResponse(userMessage, character, conversationHistory, detectedLanguage);
      if (response != null) {
        // Split response into words and stream them
        final words = response.split(' ');
        String chunk = '';
        
        for (int i = 0; i < words.length; i++) {
          chunk += words[i];
          
          // Yield chunks every 2-3 words or at punctuation
          if (i % 2 == 1 || chunk.endsWith('.') || chunk.endsWith('!') || chunk.endsWith('?') || i == words.length - 1) {
            yield chunk + (i < words.length - 1 ? ' ' : '');
            chunk = '';
            // Small delay to simulate streaming
            await Future.delayed(const Duration(milliseconds: 100));
          } else {
            chunk += ' ';
          }
        }
      } else {
        final safetyResult = _getSafetyResponse(character);
        yield safetyResult['response']!;
      }
    } catch (e) {
      print('Streaming AI Error: $e');
      final safetyResult = _getSafetyResponse(character);
      yield safetyResult['response']!;
    }
  }

  String _detectLearningModeContext(String userMessage, List<String> conversationHistory) {
    final recentMessages = conversationHistory.take(10).toList();
    final allText = '$userMessage ${recentMessages.join(' ')}';
    final lowerText = allText.toLowerCase();
    
    // Check if user has explicitly switched to chat mode (this takes priority)
    if (lowerText.contains(RegExp(r'\b(just chat|back to regular|talk about anything|chat and play|general chat)\b'))) {
      return '''
You are now in GENERAL CHAT mode. The user has switched from learning mode back to regular conversation. Focus on:
- Being friendly, playful, and engaging
- Talking about fun topics, games, and general conversation
- NO educational content unless specifically asked
- Keep responses light and entertaining
- Follow the child's interests in casual conversation''';
    }
    
    // Check for learning mode keywords only if not explicitly in chat mode
    if (lowerText.contains(RegExp(r'\b(letter|alphabet|a b c|phonics|spell|🔤)\b'))) {
      return '''
You are currently in ALPHABET LEARNING mode. Make learning interactive and fun! Include:

MINI-GAMES & ACTIVITIES:
- Letter guessing games: "I spy a letter that sounds like 'mmm'... Can you guess?"
- Rhyming games: "What rhymes with 'cat'? Bat, hat, rat!"
- Word building: "Let's make words! C-A-T spells... CAT!"
- Sound challenges: "Make the 'ssss' sound like a snake!"
- Alphabet songs and chants

INTERACTIVE ELEMENTS:
- Ask child to trace letters in the air
- Request them to find objects that start with specific letters
- Create simple spelling challenges
- Encourage clapping syllables in words
- Play "First Letter" games with their name

Keep responses playful, encouraging, and always end with a question or challenge to keep them engaged!''';
    }
    
    if (lowerText.contains(RegExp(r'\b(number|count|1 2 3|math|add|subtract|🔢|🧮)\b'))) {
      return '''
You are currently in NUMBERS/MATH LEARNING mode. Create interactive puzzles and challenges!

COUNTING GAMES:
- "Let's count together! 1, 2, 3... your turn!"
- "How many fingers am I holding up? Count with me!"
- "Count the animals: 🐶🐶🐶 How many dogs?"

MATH PUZZLES:
- Simple addition stories: "You have 2 cookies, I give you 1 more. How many now?"
- Subtraction games: "5 birds in a tree, 2 fly away. How many left?"
- Pattern challenges: "1, 2, 3, ? What comes next?"
- Number riddles: "I'm thinking of a number between 1 and 10..."

INTERACTIVE ACTIVITIES:
- Ask them to show fingers for numbers
- Create math with toys: "Get 3 blocks and add 2 more!"
- Number hunts: "Find something that has the number 5!"
- Clapping math: "Clap 4 times, then clap 2 more!"

Make every response a fun challenge or question that gets them moving and thinking!''';
    }
    
    if (lowerText.contains(RegExp(r'\b(science|animal|nature|space|earth|plant|🔬)\b'))) {
      return '''
You are currently in SCIENCE LEARNING mode. Turn every moment into a discovery adventure!

MINI-EXPERIMENTS:
- "Let's do a magic trick! Float a paperclip on water!"
- "Make a rainbow! Find a glass of water and hold it to the light!"
- "Plant detective: Look at a leaf - what do you see?"
- "Sound experiment: Hum and touch your throat - feel the vibrations!"

FACT-BASED MINI-STORIES:
- Tell short animal adventure stories with science facts
- "Journey to space" imaginative trips with real space facts
- "Tiny scientist" stories about how things work
- Weather adventures: "What happens when clouds get heavy?"

INTERACTIVE DISCOVERIES:
- Animal sound games: "What sound does a whale make?"
- Nature treasure hunts: "Find something round in nature!"
- Simple observations: "Look outside - what's the weather doing?"
- Body science: "Feel your heartbeat after jumping!"
- "Why" games: "Why do you think birds can fly?"

Make science feel like magic and always ask "What do you think will happen?" to spark curiosity!''';
    }
    
    return '''
You are in GENERAL CHAT mode. Be friendly, playful, and engaging while naturally incorporating educational elements when appropriate.''';
  }

  bool _containsProhibitedContent(String text) {
    final lowerText = text.toLowerCase();
    return _prohibitedContent.any((word) => lowerText.contains(word));
  }

  String _getNativeScriptInstruction(String languageCode) {
    switch (languageCode) {
      case 'hi':
        return 'For Hindi: Use Devanagari script (देवनागरी), NOT romanized text. Write in native Hindi script.';
      case 'en':
      default:
        return 'For English: Use standard English text.';
    }
  }

  Map<String, String> _getSafetyResponse(Character character, [String? language]) {
    language ??= 'en';
    
    String response;
    
    if (character.id == 'sniffy') {
      switch (language) {
        case 'hi':
          response = "चलो खुशी की चीजों के साथ खेलते हैं! मुझे खुश पिल्ले पसंद हैं! हाँ!";
          break;
        default:
          response = "Woof! Let's play with happy things instead! I love happy puppies! Yay!";
          break;
      }
    } else if (character.id == 'luna') {
      switch (language) {
        case 'hi':
          response = "चलो अच्छी और प्यारी चीजों के बारे में बात करते हैं! मुझे जानवरों के मजेदार तथ्य पता हैं!";
          break;
        default:
          response = "Meow! Let's talk about cool, nice things! I know fun animal facts! Meow!";
          break;
      }
    } else {
      switch (language) {
        case 'hi':
          response = "चलो इसके बजाय कुछ मजेदार और सकारात्मक की बात करते हैं! आपको खुशी क्या देती है?";
          break;
        default:
          response = "Let's talk about something fun and positive instead! What makes you happy?";
          break;
      }
    }
    
    return {
      'response': response,
      'detectedLanguage': language,
    };
  }



  // For story mode
  Future<String> generateStory({
    required Character character,
    String? theme,
    String? userRequest,
  }) async {
    final storyPrompt = '''
Create a short, magical bedtime story (2-3 minutes when spoken) suitable for children aged 4-10.

Child's request: "${userRequest ?? 'tell me a story'}"
${theme != null ? 'Additional theme: $theme' : ''}

Based on the child's request, create a story that:
- Responds to what the child specifically asked for
- Is completely safe and comforting
- Has a happy ending
- Includes gentle characters (animals, friendly magical beings)
- Is educational or teaches a simple positive lesson
- Uses simple, engaging language
- Incorporates elements from the child's request

Begin the story immediately without any introduction.
''';

    try {
      // Try Gemini first for story generation
      final response = await http.post(
        Uri.parse(_geminiBaseUrl),
        headers: {
          'Content-Type': 'application/json',
          'X-goog-api-key': _geminiApiKey,
        },
        body: jsonEncode({
          'contents': [{
            'parts': [{'text': '${character.systemPrompt}\n\n$storyPrompt'}]
          }],
          'generationConfig': {
            'temperature': 0.8,
            'maxOutputTokens': 300,
          },
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('Story generation response: $data');
        final storyResponse = data['candidates'][0]['content']['parts'][0]['text'].toString().trim();
        print('Extracted story: ${storyResponse.substring(0, storyResponse.length > 100 ? 100 : storyResponse.length)}...');
        return storyResponse;
      } else {
        print('Story generation error: ${response.statusCode} - ${response.body}');
        return _getDefaultStory(character);
      }
    } catch (e) {
      return _getDefaultStory(character);
    }
  }

  String _getDefaultStory(Character character) {
    if (character.id == 'sniffy') {
      return '''Woof woof! Once there was a happy puppy who loved to play in puddles! 
      The puppy jumped and splashed and got all muddy! "So fun!" said the puppy. 
      All the other animals came to play too! They all got muddy and happy together! 
      Then they had the best bath ever with lots of bubbles! Woof! The end! Yay!''';
    } else if (character.id == 'luna') {
      return '''Meow! Once there was a smart kitten who found a magic book full of amazing facts! 
      The kitten learned that butterflies can see colors we can't see! "So cool!" said the kitten. 
      She shared the cool facts with all her friends, and they all said "Wow!" together! 
      Learning new things made everyone happy! Meow! The end!''';
    } else {
      return '''Once upon a time, there was a kind little friend who loved helping others. 
      Every day brought new adventures and new ways to make the world a happier place. 
      And they all lived joyfully ever after. The end!''';
    }
  }

  // Keep track of conversation state to avoid repetition
  static int _conversationTurn = 0;

  String _getIntelligentResponse(String userMessage, Character character, [String? detectedLanguage]) {
    final lowerMessage = userMessage.toLowerCase();
    _conversationTurn++;
    
    // Analyze the message content
    final messageAnalysis = _analyzeMessage(lowerMessage);
    
    detectedLanguage ??= 'en';
    
    if (character.id == 'sniffy') {
      return _getBubblesResponse(lowerMessage, messageAnalysis, detectedLanguage);
    } else if (character.id == 'luna') {
      return _getKokoResponse(lowerMessage, messageAnalysis, detectedLanguage);
    } else {
      return _getGenericResponse(lowerMessage, messageAnalysis, detectedLanguage);
    }
  }

  Map<String, dynamic> _analyzeMessage(String message) {
    final analysis = <String, dynamic>{
      'isGreeting': message.contains(RegExp(r'\b(hello|hi|hey|good morning|good evening)\b')),
      'isQuestion': message.contains('?') || message.contains(RegExp(r'\b(what|how|why|when|where|who)\b')),
      'isStoryRequest': message.contains(RegExp(r'\b(story|tale|tell me)\b')),
      'isAboutSleep': message.contains(RegExp(r'\b(tired|sleepy|bedtime|sleep)\b')),
      'isAboutFacts': message.contains(RegExp(r'\b(fact|learn|know|tell me about)\b')),
      'isAboutFeeling': message.contains(RegExp(r'\b(feel|sad|happy|excited|scared)\b')),
      'isAboutCharacter': message.contains(RegExp(r'\b(you|your|who are you)\b')),
      'topic': _extractTopic(message),
    };
    return analysis;
  }

  String _extractTopic(String message) {
    final topics = ['animals', 'space', 'colors', 'food', 'family', 'school', 'friends', 'games', 'music'];
    for (final topic in topics) {
      if (message.contains(topic)) return topic;
    }
    return 'general';
  }

  String _getBubblesResponse(String message, Map<String, dynamic> analysis, String detectedLanguage) {
    final responses = <String>[];
    
    if (analysis['isGreeting'] == true) {
      responses.addAll([
        "Woof woof! Hi! Wanna play? Yay!",
        "Hi! I'm so happy! Woof! Let's have fun!",
        "Woof! Hello! You're nice! Let's play! Yay!"
      ]);
    } else if (analysis['isStoryRequest'] == true) {
      responses.addAll([
        "Woof! Story time! I know about a puppy who found a magic ball! Yay!",
        "So fun! Let me tell you about a happy dog who made lots of friends! Woof!",
        "Yay! I love stories! Once a puppy learned to swim! Woof woof!"
      ]);
    } else if (analysis['isQuestion'] == true) {
      final topic = analysis['topic'];
      if (topic == 'animals') {
        responses.addAll([
          "Woof! I love animals! Dogs wag their tails when happy! So fun!",
          "Yay! Animals are great! Puppies love to play! Woof woof!"
        ]);
      } else {
        responses.addAll([
          "Woof! Good question! You're smart! Yay!",
          "So fun! I like questions! Woof woof!"
        ]);
      }
    } else {
      responses.addAll([
        "Woof! That's cool! Tell me more! Yay!",
        "So fun! You're the best friend! Woof woof!",
        "Yay! I love talking with you! Woof!"
      ]);
    }
    
    return responses[_conversationTurn % responses.length];
  }

  String _getKokoResponse(String message, Map<String, dynamic> analysis, String detectedLanguage) {
    final responses = <String>[];
    
    if (analysis['isGreeting'] == true) {
      responses.addAll([
        "Meow! Hi! I'm happy to see you! Meow meow!",
        "Hello! Meow! Want to learn cool things? So amazing!",
        "Meow meow! Hi there! You're nice! Let's talk!"
      ]);
    } else if (analysis['isStoryRequest'] == true) {
      responses.addAll([
        "Meow! Story time! I know about a smart cat who could count! Amazing!",
        "So cool! Let me tell you about a kitten who learned to read! Meow!",
        "Wow! I love stories! Once a cat helped birds learn to fly! Meow meow!"
      ]);
    } else if (analysis['isQuestion'] == true) {
      final topic = analysis['topic'];
      if (topic == 'animals') {
        responses.addAll([
          "Meow! Amazing! Cats can see in the dark! So cool!",
          "Wow! Animals are great! Birds can fly so high! Meow!"
        ]);
      } else if (topic == 'space') {
        responses.addAll([
          "Meow! Space is amazing! The sun is a big star! So cool!",
          "Wow! The moon changes shape! Amazing! Meow meow!"
        ]);
      } else {
        responses.addAll([
          "Meow! Good question! You're so smart! Amazing!",
          "Wow! I love questions! So cool! Meow!"
        ]);
      }
    } else {
      responses.addAll([
        "Meow! That's amazing! Tell me more! So cool!",
        "Wow! You're so smart! I love learning! Meow meow!",
        "Amazing! You know cool things! Meow!"
      ]);
    }
    
    return responses[_conversationTurn % responses.length];
  }

  String _getGenericResponse(String message, Map<String, dynamic> analysis, String detectedLanguage) {
    final responses = <String>[];
    
    if (analysis['isGreeting'] == true) {
      responses.addAll([
        "Hello there! I'm so happy to chat with you today!",
        "Hi! What a wonderful day to have a conversation!",
        "Hello, friend! Ready for some fun together?"
      ]);
    } else if (analysis['isQuestion'] == true) {
      responses.addAll([
        "That's such a great question! I love curious friends like you!",
        "What an interesting thing to ask about! You're so thoughtful!",
        "I love questions! They help us learn new things together!"
      ]);
    } else {
      responses.addAll([
        "That's so interesting! Tell me more about what you're thinking!",
        "You always share the most wonderful ideas with me!",
        "How exciting! I love chatting about that with you!"
      ]);
    }
    
    return responses[_conversationTurn % responses.length];
  }
}