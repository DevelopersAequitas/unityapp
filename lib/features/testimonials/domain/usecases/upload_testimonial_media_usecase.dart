import 'dart:io';
import '../repositories/testimonial_repository.dart';

class UploadTestimonialMediaUseCase {
  final TestimonialRepository repository;

  UploadTestimonialMediaUseCase(this.repository);

  Future<String> execute(File file) {
    return repository.uploadMedia(file);
  }
}
