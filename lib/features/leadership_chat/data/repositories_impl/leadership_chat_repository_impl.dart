import 'dart:io';
import 'package:unity/features/leadership_chat/data/datasources/leadership_chat_remote_datasource.dart';
import 'package:unity/features/leadership_chat/domain/entities/leadership_message.dart';
import 'package:unity/features/leadership_chat/domain/repositories/leadership_chat_repository.dart';

class LeadershipChatRepositoryImpl implements LeadershipChatRepository {
  final LeadershipChatRemoteDataSource remoteDataSource;

  LeadershipChatRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<LeadershipMessage>> getMessages(String circleId, {int page = 1}) {
    return remoteDataSource.getMessages(circleId, page: page);
  }

  @override
  Future<LeadershipMessage> sendMessage(String circleId, String text, {List<File>? files}) {
    return remoteDataSource.sendMessage(circleId, text, files: files);
  }

  @override
  Future<void> deleteMessage(String circleId, String messageId, {bool forEveryone = false}) {
    return remoteDataSource.deleteMessage(circleId, messageId, forEveryone: forEveryone);
  }

  @override
  Future<void> markAsRead(String circleId) {
    return remoteDataSource.markAsRead(circleId);
  }

  @override
  Future<Map<String, dynamic>> getLeadershipMembers(String circleId) {
    return remoteDataSource.getLeadershipMembers(circleId);
  }
}
