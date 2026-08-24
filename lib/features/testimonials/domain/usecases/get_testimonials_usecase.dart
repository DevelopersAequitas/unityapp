import '../entities/testimonial.dart';
import '../repositories/testimonial_repository.dart';

class GetTestimonialsUseCase {
  final TestimonialRepository repository;

  GetTestimonialsUseCase(this.repository);

  Future<List<Testimonial>> execute({required String filter}) {
    return repository.getTestimonials(filter: filter);
  }
}

class GetUserTestimonialsUseCase {
  final TestimonialRepository repository;

  GetUserTestimonialsUseCase(this.repository);

  Future<List<Testimonial>> execute({
    required String userId,
    int page = 1,
    int perPage = 10,
  }) {
    return repository.getUserTestimonials(
      userId: userId,
      page: page,
      perPage: perPage,
    );
  }
}
