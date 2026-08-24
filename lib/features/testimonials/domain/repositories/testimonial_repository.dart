import 'dart:io';
import '../entities/testimonial.dart';

abstract class TestimonialRepository {
  Future<List<Testimonial>> getTestimonials({required String filter});
  Future<List<Testimonial>> getUserTestimonials({
    required String userId,
    int page = 1,
    int perPage = 10,
  });
  Future<String> uploadMedia(File file);
  Future<void> submitTestimonial({
    required String toUserId,
    required String content,
    String? mediaId,
    String? referralId,
  });
}
