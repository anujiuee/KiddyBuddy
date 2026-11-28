import 'package:uuid/uuid.dart';

enum MessageType {
  user,
  character,
  system,
}

enum MessageStatus {
  sending,
  sent,
  playing,
  completed,
  error,
}

class Message {
  final String id;
  final String text;
  final MessageType type;
  final DateTime timestamp;
  final String? characterId;
  final MessageStatus status;
  final String? audioPath; // For TTS audio file path
  final Duration? duration; // Audio duration

  const Message({
    required this.id,
    required this.text,
    required this.type,
    required this.timestamp,
    this.characterId,
    this.status = MessageStatus.sent,
    this.audioPath,
    this.duration,
  });

  Message copyWith({
    String? id,
    String? text,
    MessageType? type,
    DateTime? timestamp,
    String? characterId,
    MessageStatus? status,
    String? audioPath,
    Duration? duration,
  }) {
    return Message(
      id: id ?? this.id,
      text: text ?? this.text,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      characterId: characterId ?? this.characterId,
      status: status ?? this.status,
      audioPath: audioPath ?? this.audioPath,
      duration: duration ?? this.duration,
    );
  }

  factory Message.user(String text) {
    return Message(
      id: const Uuid().v4(),
      text: text,
      type: MessageType.user,
      timestamp: DateTime.now(),
    );
  }

  factory Message.character(String text, String characterId) {
    return Message(
      id: const Uuid().v4(),
      text: text,
      type: MessageType.character,
      timestamp: DateTime.now(),
      characterId: characterId,
      status: MessageStatus.sending,
    );
  }

  factory Message.system(String text) {
    return Message(
      id: const Uuid().v4(),
      text: text,
      type: MessageType.system,
      timestamp: DateTime.now(),
    );
  }
}