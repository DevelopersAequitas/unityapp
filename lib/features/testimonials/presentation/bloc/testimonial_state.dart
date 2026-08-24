import 'package:equatable/equatable.dart';
import '../../domain/entities/testimonial.dart';

class TestimonialState extends Equatable {
  final List<Testimonial> givenTestimonials;
  final List<Testimonial> receivedTestimonials;
  final Map<String, List<Testimonial>> userTestimonialsMap;
  final Map<String, bool> isUserLoadingMap;
  final bool isGivenLoading;
  final bool isReceivedLoading;
  final bool isSubmitting;
  final bool submissionSuccess;
  final bool isUploadingMedia;
  final String? uploadedMediaId;
  final String? error;
  final String? successMessage;

  const TestimonialState({
    this.givenTestimonials = const [],
    this.receivedTestimonials = const [],
    this.userTestimonialsMap = const {},
    this.isUserLoadingMap = const {},
    this.isGivenLoading = false,
    this.isReceivedLoading = false,
    this.isSubmitting = false,
    this.submissionSuccess = false,
    this.isUploadingMedia = false,
    this.uploadedMediaId,
    this.error,
    this.successMessage,
  });

  TestimonialState copyWith({
    List<Testimonial>? givenTestimonials,
    List<Testimonial>? receivedTestimonials,
    Map<String, List<Testimonial>>? userTestimonialsMap,
    Map<String, bool>? isUserLoadingMap,
    bool? isGivenLoading,
    bool? isReceivedLoading,
    bool? isSubmitting,
    bool? submissionSuccess,
    bool? isUploadingMedia,
    String? uploadedMediaId,
    String? error,
    String? successMessage,
  }) {
    return TestimonialState(
      givenTestimonials: givenTestimonials ?? this.givenTestimonials,
      receivedTestimonials: receivedTestimonials ?? this.receivedTestimonials,
      userTestimonialsMap: userTestimonialsMap ?? this.userTestimonialsMap,
      isUserLoadingMap: isUserLoadingMap ?? this.isUserLoadingMap,
      isGivenLoading: isGivenLoading ?? this.isGivenLoading,
      isReceivedLoading: isReceivedLoading ?? this.isReceivedLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submissionSuccess: submissionSuccess ?? this.submissionSuccess,
      isUploadingMedia: isUploadingMedia ?? this.isUploadingMedia,
      uploadedMediaId: uploadedMediaId ?? this.uploadedMediaId,
      error: error,
      successMessage: successMessage,
    );
  }

  @override
  List<Object?> get props => [
        givenTestimonials,
        receivedTestimonials,
        userTestimonialsMap,
        isUserLoadingMap,
        isGivenLoading,
        isReceivedLoading,
        isSubmitting,
        submissionSuccess,
        isUploadingMedia,
        uploadedMediaId,
        error,
        successMessage,
      ];
}
