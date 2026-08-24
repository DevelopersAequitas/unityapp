import 'dart:io';
import 'package:equatable/equatable.dart';

abstract class TestimonialEvent extends Equatable {
  const TestimonialEvent();

  @override
  List<Object?> get props => [];
}

class ResetTestimonialFormEvent extends TestimonialEvent {
  const ResetTestimonialFormEvent();
}

class FetchTestimonialsEvent extends TestimonialEvent {
  final String filter;
  final bool isRefresh;

  const FetchTestimonialsEvent({
    required this.filter,
    this.isRefresh = false,
  });

  @override
  List<Object?> get props => [filter, isRefresh];
}

class UploadTestimonialMediaEvent extends TestimonialEvent {
  final File file;

  const UploadTestimonialMediaEvent(this.file);

  @override
  List<Object?> get props => [file];
}

class SubmitTestimonialEvent extends TestimonialEvent {
  final String toUserId;
  final String content;
  final String? mediaId;
  final String? referralId;

  const SubmitTestimonialEvent({
    required this.toUserId,
    required this.content,
    this.mediaId,
    this.referralId,
  });

  @override
  List<Object?> get props => [toUserId, content, mediaId, referralId];
}

class FetchUserTestimonialsEvent extends TestimonialEvent {
  final String userId;
  final bool isRefresh;

  const FetchUserTestimonialsEvent({
    required this.userId,
    this.isRefresh = false,
  });

  @override
  List<Object?> get props => [userId, isRefresh];
}
