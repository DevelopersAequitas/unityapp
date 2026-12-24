import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/discussion_draft_entity.dart';
import '../../domain/entities/discussion_failure.dart';
import '../../domain/usecases/create_discussion_use_case.dart';
import '../../domain/usecases/enter_discussion_use_case.dart';
import '../../domain/usecases/get_active_discussion_use_case.dart';
import '../../domain/usecases/invite_discussion_guests_use_case.dart';
import '../../domain/usecases/message_discussion_guests_use_case.dart';
import '../../domain/usecases/minimize_discussion_use_case.dart';
import 'discussion_action_state.dart';

class DiscussionDraftSubmitted extends Equatable {
  const DiscussionDraftSubmitted(this.draft);
  final DiscussionDraftEntity draft;
  @override
  List<Object?> get props => [draft];
}

/// Creates a discussion, invites its guests and starts it.
class DiscussionCreationBloc
    extends Bloc<DiscussionDraftSubmitted, DiscussionActionState> {
  DiscussionCreationBloc({
    required GetActiveDiscussionUseCase getActive,
    required CreateDiscussionUseCase create,
    required InviteDiscussionGuestsUseCase invite,
    required EnterDiscussionUseCase enter,
    required MinimizeDiscussionUseCase minimize,
    required MessageDiscussionGuestsUseCase messageGuests,
  }) : _getActive = getActive,
       _create = create,
       _invite = invite,
       _enter = enter,
       _minimize = minimize,
       _messageGuests = messageGuests,
       super(const DiscussionActionState()) {
    on<DiscussionDraftSubmitted>(_onSubmitted);
  }

  final GetActiveDiscussionUseCase _getActive;
  final CreateDiscussionUseCase _create;
  final InviteDiscussionGuestsUseCase _invite;
  final EnterDiscussionUseCase _enter;
  final MinimizeDiscussionUseCase _minimize;
  final MessageDiscussionGuestsUseCase _messageGuests;

  Future<void> _onSubmitted(
    DiscussionDraftSubmitted event,
    Emitter<DiscussionActionState> emit,
  ) async {
    if (state.isBusy) return;
    emit(const DiscussionActionState.busy());
    try {
      final effect = await _submit(event.draft, emit);
      if (effect != null) emit(DiscussionActionState.done(effect));
    } catch (error) {
      emit(
        DiscussionActionState.done(
          DiscussionMessageEffect(discussionErrorMessage(error)),
        ),
      );
    }
  }

  /// Returns null when the screen closed before the work finished.
  Future<DiscussionEffect?> _submit(
    DiscussionDraftEntity draft,
    Emitter<DiscussionActionState> emit,
  ) async {
    final scheduled = draft.isScheduled;
    if (!scheduled && _getActive().isBusy) {
      throw const DiscussionFailure(
        'You’re already in a GD. Leave it to start a new one.',
      );
    }
    final id = await _create(draft);
    var message = scheduled
        ? 'Your GD is scheduled.'
        : 'Your GD is live! Say hi to your Peers.';
    var confirmed = <String>{};
    if (draft.guestIds.isNotEmpty) {
      try {
        final invites = await _invite(id, draft.guestIds);
        confirmed = invites.confirmed;
        message += ' Invitations sent: ${invites.sent ?? 0}.';
      } catch (_) {
        message += ' We couldn’t confirm the invitations.';
      }
    }
    if (emit.isDone) return null;
    var ready = scheduled;
    if (!scheduled) {
      try {
        await _enter(id, start: true);
        if (emit.isDone) {
          _minimize();
          return null;
        }
        ready = true;
        emit(const DiscussionActionState.busy(DiscussionEnteredEffect()));
      } catch (error) {
        message =
            'Your GD is created. ${discussionErrorMessage(error)} Open it from All to go live.';
      }
    }
    if (ready) {
      final failed = await _messageGuests(
        id,
        live: !scheduled,
        guestIds: confirmed,
      );
      if (failed > 0) message += ' Direct messages not sent: $failed.';
    }
    return DiscussionCreatedEffect(id, message: message, scheduled: scheduled);
  }
}
