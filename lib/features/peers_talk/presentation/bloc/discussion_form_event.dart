import 'package:equatable/equatable.dart';
import '../../../peers/domain/entities/peer_entity.dart';
import '../../domain/entities/discussion_guest_entity.dart';

sealed class DiscussionFormEvent extends Equatable {
  const DiscussionFormEvent(this.value);
  final Object? value;
  @override
  List<Object?> get props => [value];
}

final class FormNameChanged extends DiscussionFormEvent {
  const FormNameChanged(this.name) : super(name);
  final String name;
}

final class FormTopicChanged extends DiscussionFormEvent {
  const FormTopicChanged(this.topic) : super(topic);
  final String topic;
}

final class FormScopeSelected extends DiscussionFormEvent {
  const FormScopeSelected(this.scope) : super(scope);
  final String scope;
}

final class FormIndustrySelected extends DiscussionFormEvent {
  const FormIndustrySelected(this.industryId) : super(industryId);
  final String? industryId;
}

final class FormChatToggled extends DiscussionFormEvent {
  const FormChatToggled(this.isAllowed) : super(isAllowed);
  final bool isAllowed;
}

final class FormHandsToggled extends DiscussionFormEvent {
  const FormHandsToggled(this.isAllowed) : super(isAllowed);
  final bool isAllowed;
}

final class FormDurationSelected extends DiscussionFormEvent {
  const FormDurationSelected(this.minutes) : super(minutes);
  final int? minutes;
}

final class FormDateSelected extends DiscussionFormEvent {
  const FormDateSelected(this.date) : super(date);
  final DateTime? date;
}

final class FormGuestSelected extends DiscussionFormEvent {
  const FormGuestSelected(this.peer, this.role) : super((peer, role));
  final PeerEntity peer;
  final DiscussionGuestRole role;
}

final class FormSubmitted extends DiscussionFormEvent {
  const FormSubmitted() : super(null);
}
