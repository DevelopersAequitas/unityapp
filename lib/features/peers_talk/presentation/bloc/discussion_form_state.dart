import 'package:equatable/equatable.dart';
import '../../domain/entities/discussion_draft_entity.dart';
import '../../domain/entities/discussion_guest_entity.dart';

class DiscussionFormState extends Equatable {
  const DiscussionFormState({
    required this.draft,
    this.guests = const {},
    this.industries = const {},
    this.showsIndustry = false,
    this.isEditing = false,
    this.isLive = false,
    this.canInvite = false,
    this.outcome,
  });

  final DiscussionDraftEntity draft;

  /// Selected Peers by id, in the order they were added.
  final Map<String, DiscussionGuestEntity> guests;
  final Map<String, String> industries;
  final bool showsIndustry, isEditing, isLive, canInvite;
  final DiscussionFormOutcome? outcome;

  bool get isPrivate => draft.scope == 'private';

  bool get canSubmit {
    if (draft.name.length < 3 || draft.name.toLowerCase() == 'global room') {
      return false;
    }
    if (isEditing) {
      return draft.industryId == null ||
          industries.containsKey(draft.industryId);
    }
    return !isPrivate || guests.isNotEmpty && guests.length <= 50;
  }

  DiscussionFormState copyWith({
    DiscussionDraftEntity? draft,
    Map<String, DiscussionGuestEntity>? guests,
    DiscussionFormOutcome? outcome,
  }) => DiscussionFormState(
    draft: draft ?? this.draft,
    guests: guests ?? this.guests,
    industries: industries,
    showsIndustry: showsIndustry,
    isEditing: isEditing,
    isLive: isLive,
    canInvite: canInvite,
    outcome: outcome,
  );

  @override
  List<Object?> get props => [
    draft,
    guests,
    industries,
    showsIndustry,
    isEditing,
    isLive,
    canInvite,
    outcome,
  ];
}

/// Something the form should do once.
sealed class DiscussionFormOutcome extends Equatable {
  const DiscussionFormOutcome();
}

final class DiscussionFormProblem extends DiscussionFormOutcome {
  const DiscussionFormProblem(this.message);
  final String message;
  @override
  List<Object?> get props => [message];
}

final class DiscussionFormCompleted extends DiscussionFormOutcome {
  const DiscussionFormCompleted(this.draft);
  final DiscussionDraftEntity draft;
  @override
  List<Object?> get props => [draft];
}
