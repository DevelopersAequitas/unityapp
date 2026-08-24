import 'dart:io';
import '../../domain/entities/testimonial.dart';
import '../../domain/repositories/testimonial_repository.dart';
import '../datasources/testimonial_remote_data_source.dart';

class TestimonialRepositoryImpl implements TestimonialRepository {
  final TestimonialRemoteDataSource remoteDataSource;

  const TestimonialRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<Testimonial>> getTestimonials({required String filter}) {
    return remoteDataSource.getTestimonials(filter: filter);
  }

  @override
  Future<List<Testimonial>> getUserTestimonials({
    required String userId,
    int page = 1,
    int perPage = 10,
  }) {
    return remoteDataSource.getUserTestimonials(
      userId: userId,
      page: page,
      perPage: perPage,
    );
  }

  @override
  Future<String> uploadMedia(File file) {
    return remoteDataSource.uploadMedia(file);
  }

  @override
  Future<void> submitTestimonial({
    required String toUserId,
    required String content,
    String? mediaId,
    String? referralId,
  }) {
    return remoteDataSource.submitTestimonial(
      toUserId: toUserId,
      content: content,
      mediaId: mediaId,
      referralId: referralId,
    );
  }
}
