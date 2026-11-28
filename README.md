# 🧸 KiddyBuddy - Voice-Based AI Companion for Children

A Flutter mobile app that provides children aged 4-10 with cute, character-driven AI companions they can interact with using voice.

## 🎯 Features

- **🎤 Voice Input**: Kids can talk naturally to their AI buddy
- **🧸 Character Selection**: Choose between Tino the Teddy (gentle storyteller) and RoboRonny (curious fact-lover)
- **🧠 AI Conversations**: Powered by OpenAI GPT with child-safe responses
- **🗣️ Text-to-Speech**: Characters respond with warm, child-friendly voices
- **📖 Story Mode**: Generate magical bedtime stories on demand
- **🔒 Safety First**: Built-in content filtering and child-appropriate responses
- **🌙 Calm UI**: Soft colors and animations designed for young users

## 🛠️ Tech Stack

- **Frontend**: Flutter
- **Voice Recognition**: `speech_to_text`
- **Text-to-Speech**: `flutter_tts`
- **AI**: OpenAI GPT-4o-mini
- **State Management**: Provider
- **Animations**: `flutter_animate`, `lottie`

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (3.8.1+)
- Dart (3.8.1+)
- Android Studio / VS Code
- OpenAI API Key

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd kiddybuddy_app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Set up API Key**
   - Get your OpenAI API key from [OpenAI Platform](https://platform.openai.com)
   - Update `lib/services/ai_service.dart`:
     ```dart
     static const String _apiKey = 'YOUR_OPENAI_API_KEY';
     ```

4. **Run the app**
   ```bash
   flutter run
   ```

### Platform Setup

#### Android
- Microphone permissions are automatically handled
- Minimum SDK: 21

#### iOS
- Microphone permissions are configured in `Info.plist`
- Minimum iOS: 12.0

## 📱 App Structure

```
lib/
├── models/           # Data models (Character, Message)
├── services/         # AI, TTS, Speech services
├── providers/        # State management
├── screens/          # App screens
├── widgets/          # Reusable UI components
└── utils/           # Constants and utilities
```

## 🎨 Design Philosophy

- **Child-Friendly**: Large buttons, bright colors, simple navigation
- **Voice-First**: Minimal text, maximum voice interaction
- **Safe & Educational**: Content filtering and positive reinforcement
- **Engaging**: Smooth animations and character personalities

## 🧸 Characters

### Tino the Teddy
- **Personality**: Calm, gentle, loving
- **Specialty**: Bedtime stories and comfort
- **Voice**: Slow, warm, soothing

### RoboRonny
- **Personality**: Curious, energetic, smart
- **Specialty**: Fun facts and learning
- **Voice**: Enthusiastic, friendly

## 🔒 Safety Features

- Content filtering for inappropriate topics
- Age-appropriate language and responses
- No data storage without consent
- Offline voice recognition fallback

## 🚧 Development Status

**Current Version**: 1.0.0 (MVP)

### ✅ Completed
- Core app architecture
- Character selection
- Voice input/output
- AI integration
- Basic UI/UX
- Safety filtering

### 🔄 In Progress
- Story library expansion
- Enhanced animations
- Voice optimization

### 📋 Planned Features
- Parent dashboard
- Multiple languages
- Offline mode
- Sleep mode with lullabies
- Educational games
- Progress tracking

## 🧪 Testing

```bash
# Run tests
flutter test

# Test on device
flutter run --release
```

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📞 Support

For questions or support, please contact [your-email@example.com]

---

**Made with ❤️ for children's education and imagination**
