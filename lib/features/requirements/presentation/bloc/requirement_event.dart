import 'package:equatable/equatable.dart';

abstract class RequirementEvent extends Equatable {
  const RequirementEvent();

  @override
  List<Object?> get props => [];
}

class FetchIncompletedRequirementsEvent extends RequirementEvent {}

class FetchMyRequirementsEvent extends RequirementEvent {}

class CompleteRequirementEvent extends RequirementEvent {
  final String id;
  final String? subject;
  const CompleteRequirementEvent(this.id, {this.subject});

  @override
  List<Object?> get props => [id, subject];
}

class FulfillRequirementEvent extends RequirementEvent {
  final String id;
  final String message;
  const FulfillRequirementEvent(this.id, this.message);

  @override
  List<Object?> get props => [id, message];
}

class CreateRequirementEvent extends RequirementEvent {
  final String subject;
  final String description;
  final String category;
  final String regionLabel;
  final String cityName;
  final String? mediaId;

  const CreateRequirementEvent({
    required this.subject,
    required this.description,
    required this.category,
    required this.regionLabel,
    required this.cityName,
    this.mediaId,
  });

  @override
  List<Object?> get props => [subject, description, category, regionLabel, cityName, mediaId];
}

class FetchRequirementByIdEvent extends RequirementEvent {
  final String id;
  const FetchRequirementByIdEvent(this.id);

  @override
  List<Object?> get props => [id];
}

class FetchRequirementCommentsEvent extends RequirementEvent {
  final String id;
  final String? postId;
  const FetchRequirementCommentsEvent(this.id, {this.postId});

  @override
  List<Object?> get props => [id, postId];
}

class AddRequirementCommentEvent extends RequirementEvent {
  final String id;
  final String comment;
  final String? postId;
  const AddRequirementCommentEvent(this.id, this.comment, {this.postId});

  @override
  List<Object?> get props => [id, comment, postId];
}
