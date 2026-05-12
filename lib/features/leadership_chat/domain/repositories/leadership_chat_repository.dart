import 'dart:io';
import 'package:unity/features/leadership_chat/domain/entities/leadership_message.dart';

abstract class LeadershipChatRepository {
  Future<List<LeadershipMessage>> getMessages(String circleId, {int page = 1});
  Future<LeadershipMessage> sendMessage(String circleId, String text, {List<File>? files});
  Future<void> deleteMessage(String circleId, String messageId, {bool forEveryone = false});
  Future<void> markAsRead(String circleId);
  Future<Map<String, dynamic>> getLeadershipMembers(String circleId);
}
