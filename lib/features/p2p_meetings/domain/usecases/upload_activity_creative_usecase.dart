import 'dart:io';
import '../repositories/p2p_meeting_repository.dart';

class UploadActivityCreativeUseCase {
  final P2PMeetingRepository repository;

  const UploadActivityCreativeUseCase(this.repository);

  Future<void> execute({
    required String activityId,
    required String postId,
    required File creativeImage,
  }) {
    return repository.uploadActivityCreative(
      activityId: activityId,
      postId: postId,
      creativeImage: creativeImage,
    );
  }
}
