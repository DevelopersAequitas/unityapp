import '../../domain/entities/discussion_chat_entity.dart';
import '../../domain/repositories/discussion_chat_repository.dart';
import '../datasources/discussion_chat_data_source.dart';
import 'discussion_guard.dart';

class DiscussionChatRepositoryImpl implements DiscussionChatRepository {
  const DiscussionChatRepositoryImpl(this._dataSource);
  final DiscussionChatDataSource _dataSource;

  @override
  Stream<ChatAccessEntity> watchAccess() => _dataSource.watch().map(
    (_) => ChatAccessEntity(
      isAvailable: _dataSource.isAvailable,
      canPin: _dataSource.canPin,
      revision: _dataSource.revision,
      latest: _dataSource.latest
          .map((message) => message.toEntity())
          .toList(growable: false),
    ),
  );

  @override
  Future<ChatPageEntity> getPage(int page) =>
      guardDiscussion(() async => (await _dataSource.getPage(page)).toEntity());

  @override
  Future<void> send(String text, {required bool pinned}) =>
      guardDiscussion(() => _dataSource.send(text, pinned: pinned));

  @override
  Future<void> react(String messageId, String emoji) =>
      guardDiscussion(() => _dataSource.react(messageId, emoji));
}
