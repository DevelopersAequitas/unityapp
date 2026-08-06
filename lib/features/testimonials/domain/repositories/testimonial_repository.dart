import 'dart:io';
import '../entities/testimonial.dart';

abstract class TestimonialRepository {
  Future<List<Testimonial>> getTestimonials({required String filter});
  Future<String> uploadMedia(File file);
  Future<void> submitTestimonial({
    required String toUserId,
    required String content,
    String? mediaId,
    String? referralId,
  });
}
