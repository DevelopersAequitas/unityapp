import '../entities/testimonial.dart';
import '../repositories/testimonial_repository.dart';

class GetTestimonialsUseCase {
  final TestimonialRepository repository;

  GetTestimonialsUseCase(this.repository);

  Future<List<Testimonial>> execute({required String filter}) {
    return repository.getTestimonials(filter: filter);
  }
}
