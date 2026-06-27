import 'dart:io';
import 'package:unity/features/leadership_chat/domain/entities/leadership_message.dart';
import 'package:unity/features/leadership_chat/domain/repositories/leadership_chat_repository.dart';

class SendLeadershipMessage {
  final LeadershipChatRepository repository;
  SendLeadershipMessage(this.repository);

  Future<LeadershipMessage> call(String circleId, String text, {List<File>? files}) {
    return repository.sendMessage(circleId, text, files: files);
  }
}

class DeleteLeadershipMessages {
  final LeadershipChatRepository repository;
  DeleteLeadershipMessages(this.repository);

  Future<void> call(String circleId, List<String> messageIds, {bool forEveryone = false}) async {
    for (final id in messageIds) {
      await repository.deleteMessage(circleId, id, forEveryone: forEveryone);
    }
  }
}

class MarkLeadershipMessagesAsRead {
  final LeadershipChatRepository repository;
  MarkLeadershipMessagesAsRead(this.repository);

  Future<void> call(String circleId) {
    return repository.markAsRead(circleId);
  }
}

class GetLeadershipMembership {
  final LeadershipChatRepository repository;
  GetLeadershipMembership(this.repository);

  Future<Map<String, dynamic>> call(String circleId) {
    return repository.getLeadershipMembers(circleId);
  }
}
