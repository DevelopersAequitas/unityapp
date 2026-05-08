import 'dart:io';
import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class DownloadImageUseCase {
  final ProfileRepository repository;

  DownloadImageUseCase(this.repository);

  Future<File?> call(String url) async {
    return await repository.downloadImageFromUrl(url);
  }
}
