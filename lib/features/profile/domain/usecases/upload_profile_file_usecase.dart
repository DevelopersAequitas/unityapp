import 'dart:io';
import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class UploadProfileFileUseCase {
  final ProfileRepository repository;

  UploadProfileFileUseCase(this.repository);

  Future<String> call(File file) async {
    return await repository.uploadFile(file);
  }
}
