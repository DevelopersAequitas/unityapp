import '../repositories/discussion_rooms_repository.dart';

class GetDiscussionIndustriesUseCase {
  const GetDiscussionIndustriesUseCase(this._repository);
  final DiscussionRoomsRepository _repository;

  Future<Map<String, String>> call() => _repository.getIndustries();
}
