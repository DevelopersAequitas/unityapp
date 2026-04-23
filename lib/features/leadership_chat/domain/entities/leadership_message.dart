import 'package:equatable/equatable.dart';

class LeadershipMessage extends Equatable {
  final String id;
  final String circleId;
  final String messageType;
  final String messageText;
  final String? attachment;
  final String senderId;
  final String senderName;
  final String? senderProfilePhoto;
  final bool isMine;
  final DateTime createdAt;

  const LeadershipMessage({
    required this.id,
    required this.circleId,
    required this.messageType,
    required this.messageText,
    this.attachment,
    required this.senderId,
    required this.senderName,
    this.senderProfilePhoto,
    required this.isMine,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, circleId, messageType, messageText, attachment, senderId, senderName, senderProfilePhoto, isMine, createdAt];

  LeadershipMessage copyWith({
    String? id,
    String? circleId,
    String? messageType,
    String? messageText,
    String? attachment,
    String? senderId,
    String? senderName,
    String? senderProfilePhoto,
    bool? isMine,
    DateTime? createdAt,
  }) {
    return LeadershipMessage(
      id: id ?? this.id,
      circleId: circleId ?? this.circleId,
      messageType: messageType ?? this.messageType,
      messageText: messageText ?? this.messageText,
      attachment: attachment ?? this.attachment,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderProfilePhoto: senderProfilePhoto ?? this.senderProfilePhoto,
      isMine: isMine ?? this.isMine,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
