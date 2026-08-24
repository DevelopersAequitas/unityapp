import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/testimonials/domain/entities/testimonial.dart';
import '../../domain/usecases/get_testimonials_usecase.dart';
import '../../domain/usecases/submit_testimonial_usecase.dart';
import '../../domain/usecases/upload_testimonial_media_usecase.dart';
import 'testimonial_event.dart';
import 'testimonial_state.dart';

class TestimonialBloc extends Bloc<TestimonialEvent, TestimonialState> {
  final GetTestimonialsUseCase getTestimonialsUseCase;
  final GetUserTestimonialsUseCase getUserTestimonialsUseCase;
  final SubmitTestimonialUseCase submitTestimonialUseCase;
  final UploadTestimonialMediaUseCase uploadTestimonialMediaUseCase;

  TestimonialBloc({
    required this.getTestimonialsUseCase,
    required this.getUserTestimonialsUseCase,
    required this.submitTestimonialUseCase,
    required this.uploadTestimonialMediaUseCase,
  }) : super(const TestimonialState()) {
    on<FetchTestimonialsEvent>(_onFetchTestimonials);
    on<FetchUserTestimonialsEvent>(_onFetchUserTestimonials);
    on<UploadTestimonialMediaEvent>(_onUploadMedia);
    on<SubmitTestimonialEvent>(_onSubmitTestimonial);
    on<ResetTestimonialFormEvent>(_onResetForm);
  }

  Future<void> _onFetchUserTestimonials(
    FetchUserTestimonialsEvent event,
    Emitter<TestimonialState> emit,
  ) async {
    final userId = event.userId;
    if (userId.isEmpty) return;

    final updatedLoading = Map<String, bool>.from(state.isUserLoadingMap);
    updatedLoading[userId] = true;
    emit(state.copyWith(isUserLoadingMap: updatedLoading, error: null));

    try {
      final testimonials =
          await getUserTestimonialsUseCase.execute(userId: userId);
      testimonials.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final updatedMap =
          Map<String, List<Testimonial>>.from(state.userTestimonialsMap);
      updatedMap[userId] = testimonials;

      final updatedLoadingFinish =
          Map<String, bool>.from(state.isUserLoadingMap);
      updatedLoadingFinish[userId] = false;

      emit(state.copyWith(
        userTestimonialsMap: updatedMap,
        isUserLoadingMap: updatedLoadingFinish,
      ));
    } catch (e) {
      final updatedLoadingFinish =
          Map<String, bool>.from(state.isUserLoadingMap);
      updatedLoadingFinish[userId] = false;

      emit(state.copyWith(
        isUserLoadingMap: updatedLoadingFinish,
        error: e.toString(),
      ));
    }
  }

  Future<void> _onFetchTestimonials(
    FetchTestimonialsEvent event,
    Emitter<TestimonialState> emit,
  ) async {
    final isGiven = event.filter == 'given';
    if (isGiven) {
      emit(state.copyWith(isGivenLoading: true, error: null));
    } else {
      emit(state.copyWith(isReceivedLoading: true, error: null));
    }

    try {
      final testimonials = await getTestimonialsUseCase.execute(filter: event.filter);
      
      // Sort by date (most recent first)
      testimonials.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      if (isGiven) {
        emit(state.copyWith(
          givenTestimonials: testimonials,
          isGivenLoading: false,
        ));
      } else {
        emit(state.copyWith(
          receivedTestimonials: testimonials,
          isReceivedLoading: false,
        ));
      }
    } catch (e) {
      if (isGiven) {
        emit(state.copyWith(
          isGivenLoading: false,
          error: e.toString(),
        ));
      } else {
        emit(state.copyWith(
          isReceivedLoading: false,
          error: e.toString(),
        ));
      }
    }
  }

  Future<void> _onUploadMedia(
    UploadTestimonialMediaEvent event,
    Emitter<TestimonialState> emit,
  ) async {
    emit(state.copyWith(
      isUploadingMedia: true,
      submissionSuccess: false,
      error: null,
    ));
    try {
      final fileId = await uploadTestimonialMediaUseCase.execute(event.file);
      emit(state.copyWith(
        isUploadingMedia: false,
        submissionSuccess: false,
        uploadedMediaId: fileId,
        successMessage: 'Media uploaded successfully!',
      ));
    } catch (e) {
      emit(state.copyWith(
        isUploadingMedia: false,
        submissionSuccess: false,
        error: e.toString(),
      ));
    }
  }

  Future<void> _onSubmitTestimonial(
    SubmitTestimonialEvent event,
    Emitter<TestimonialState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, submissionSuccess: false, error: null));
    try {
      await submitTestimonialUseCase.execute(
        toUserId: event.toUserId,
        content: event.content,
        mediaId: event.mediaId,
        referralId: event.referralId,
      );
      emit(state.copyWith(
        isSubmitting: false,
        submissionSuccess: true,
        successMessage: 'Testimonial submitted successfully!',
        uploadedMediaId: null, // Clear uploaded media on success
      ));

      // Refresh testimonials for this user so profile updates instantly
      if (event.toUserId.isNotEmpty) {
        add(FetchUserTestimonialsEvent(userId: event.toUserId, isRefresh: true));
      }
      add(const FetchTestimonialsEvent(filter: 'given', isRefresh: true));
    } catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        submissionSuccess: false,
        error: e.toString(),
      ));
    }
  }

  void _onResetForm(
    ResetTestimonialFormEvent event,
    Emitter<TestimonialState> emit,
  ) {
    emit(state.copyWith(
      isSubmitting: false,
      submissionSuccess: false,
      isUploadingMedia: false,
      uploadedMediaId: null,
      error: null,
      successMessage: null,
    ));
  }
}
