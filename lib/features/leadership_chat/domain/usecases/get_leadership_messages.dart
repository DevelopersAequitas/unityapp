import 'package:unity/features/leadership_chat/domain/entities/leadership_message.dart';
import 'package:unity/features/leadership_chat/domain/repositories/leadership_chat_repository.dart';

class GetLeadershipMessages {
  final LeadershipChatRepository repository;
  GetLeadershipMessages(this.repository);

  Future<List<LeadershipMessage>> call(String circleId, {int page = 1}) {
    return repository.getMessages(circleId, page: page);
  }
}
