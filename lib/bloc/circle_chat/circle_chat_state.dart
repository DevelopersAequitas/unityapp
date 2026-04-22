import 'package:equatable/equatable.dart';
import 'package:unity/models/circle_chat_models.dart';

abstract class CircleChatState extends Equatable {
  const CircleChatState();

  @override
  List<Object?> get props => [];
}

class CircleChatInitial extends CircleChatState {}

class CircleChatLoading extends CircleChatState {}

class CircleChatLoaded extends CircleChatState {
  final List<CircleChatMessage> messages;
  final bool isSending;
  final String? error;

  const CircleChatLoaded({
    required this.messages,
    this.isSending = false,
    this.error,
  });

  CircleChatLoaded copyWith({
    List<CircleChatMessage>? messages,
    bool? isSending,
    String? error,
  }) {
    return CircleChatLoaded(
      messages: messages ?? this.messages,
      isSending: isSending ?? this.isSending,
      error: error,
    );
  }

  @override
  List<Object?> get props => [messages, isSending, error];
}

class CircleChatError extends CircleChatState {
  final String message;

  const CircleChatError(this.message);

  @override
  List<Object?> get props => [message];
}
