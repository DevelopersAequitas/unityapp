import '../repositories/testimonial_repository.dart';

class SubmitTestimonialUseCase {
  final TestimonialRepository repository;

  SubmitTestimonialUseCase(this.repository);

  Future<void> execute({
    required String toUserId,
    required String content,
    String? mediaId,
    String? referralId,
  }) {
    return repository.submitTestimonial(
      toUserId: toUserId,
      content: content,
      mediaId: mediaId,
      referralId: referralId,
    );
  }
}
