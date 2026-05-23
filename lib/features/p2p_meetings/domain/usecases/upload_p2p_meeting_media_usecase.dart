import 'dart:io';
import '../repositories/p2p_meeting_repository.dart';

class UploadP2PMeetingMediaUseCase {
  final P2PMeetingRepository repository;

  const UploadP2PMeetingMediaUseCase(this.repository);

  Future<String> execute(File file) {
    return repository.uploadMedia(file);
  }
}
