import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/discussion_draft_entity.dart';
import '../../domain/entities/discussion_guest_entity.dart';
import '../../domain/entities/discussion_room_entity.dart';
import '../../domain/usecases/get_selectable_industries_use_case.dart';
import 'discussion_form_event.dart';
import 'discussion_form_state.dart';

/// Everything the form starts from.
typedef DiscussionFormSeed = ({
  DiscussionRoomEntity? existing,
  Map<String, String> industries,
  String? ownIndustryId,
  String? ownIndustryName,
});

class DiscussionFormBloc
    extends Bloc<DiscussionFormEvent, DiscussionFormState> {
  DiscussionFormBloc(
    DiscussionFormSeed seed, {
    required GetSelectableIndustriesUseCase getIndustries,
    required bool canInvite,
  }) : super(_initial(seed, getIndustries, canInvite)) {
    on<FormNameChanged>(
      (event, emit) => _edit(emit, (d) => d.copyWith(name: event.name.trim())),
    );
    on<FormTopicChanged>(
      (event, emit) =>
          _edit(emit, (d) => d.copyWith(topic: event.topic.trim())),
    );
    on<FormIndustrySelected>(
      (event, emit) =>
          _edit(emit, (d) => d.copyWith(industryId: () => event.industryId)),
    );
    on<FormChatToggled>(
      (event, emit) =>
          _edit(emit, (d) => d.copyWith(allowChat: event.isAllowed)),
    );
    on<FormHandsToggled>(
      (event, emit) =>
          _edit(emit, (d) => d.copyWith(allowRaisedHands: event.isAllowed)),
    );
    on<FormDurationSelected>(
      (event, emit) =>
          _edit(emit, (d) => d.copyWith(durationMinutes: () => event.minutes)),
    );
    on<FormDateSelected>(
      (event, emit) =>
          _edit(emit, (d) => d.copyWith(startsAt: () => event.date)),
    );
    on<FormScopeSelected>(_onScopeSelected);
    on<FormGuestSelected>(
      (event, emit) => emit(
        state.copyWith(
          guests: {
            ...state.guests,
            event.peer.id: DiscussionGuestEntity(event.peer, event.role),
          },
        ),
      ),
    );
    on<FormSubmitted>(_onSubmitted);
  }

  static DiscussionFormState _initial(
    DiscussionFormSeed seed,
    GetSelectableIndustriesUseCase getIndustries,
    bool canInvite,
  ) {
    final room = seed.existing;
    final industries = {
      // Keep the saved industry selectable, or the edit could not be saved.
      if (room?.industryId case final id?)
        id: seed.industries[id] ?? 'Current industry',
      ...getIndustries(
        seed.industries,
        ownId: seed.ownIndustryId,
        ownName: seed.ownIndustryName,
      ),
    };
    return DiscussionFormState(
      draft: DiscussionDraftEntity(
        name: room?.name ?? '',
        topic: room?.topic ?? '',
        scope: room?.scope ?? 'public',
        allowChat: room?.allowChat ?? true,
        allowRaisedHands: room?.allowRaisedHands ?? true,
        industryId: room?.industryId,
        durationMinutes: room?.durationMinutes,
        startsAt: room?.startsAt,
      ),
      industries: industries,
      showsIndustry: seed.industries.isNotEmpty || industries.isNotEmpty,
      isEditing: room != null,
      isLive: room?.isLive ?? false,
      canInvite: canInvite && room == null,
    );
  }

  void _edit(
    Emitter<DiscussionFormState> emit,
    DiscussionDraftEntity Function(DiscussionDraftEntity draft) change,
  ) => emit(state.copyWith(draft: change(state.draft)));

  /// The roles depend on who can join, so changing that starts over.
  void _onScopeSelected(
    FormScopeSelected event,
    Emitter<DiscussionFormState> emit,
  ) {
    if (event.scope == state.draft.scope) return;
    emit(
      state.copyWith(
        draft: state.draft.copyWith(scope: event.scope),
        guests: const {},
      ),
    );
  }

  void _onSubmitted(FormSubmitted event, Emitter<DiscussionFormState> emit) {
    if (!state.canSubmit) return;
    final date = state.draft.startsAt;
    final isPast = date != null && !date.isAfter(DateTime.now());
    List<String> withRole(DiscussionGuestRole role) => [
      for (final guest in state.guests.values)
        if (guest.role == role) guest.peer.id,
    ];
    emit(
      state.copyWith(
        outcome: !state.isLive && isPast
            ? const DiscussionFormProblem('Choose a future time.')
            : DiscussionFormCompleted(
                state.draft.copyWith(
                  speakerIds: withRole(DiscussionGuestRole.speaker),
                  moderatorIds: withRole(DiscussionGuestRole.moderator),
                  guestIds: state.isPrivate
                      ? state.guests.keys.toList()
                      : const [],
                ),
              ),
      ),
    );
    emit(state.copyWith());
  }
}
