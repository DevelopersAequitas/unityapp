import 'dart:io';
import 'package:unity/features/leadership_chat/domain/entities/leadership_message.dart';

abstract class LeadershipChatRepository {
  Future<List<LeadershipMessage>> getMessages(String circleId, {int page = 1});
  Future<LeadershipMessage> sendMessage(String circleId, String text, {List<File>? files});
  Future<void> deleteMessages(String circleId, List<String> messageIds, {bool forEveryone = false});
  Future<Map<String, dynamic>> getLeadershipMembers(String circleId);
}
