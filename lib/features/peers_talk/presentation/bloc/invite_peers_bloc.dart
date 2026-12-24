import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/discussion_failure.dart';
import '../../domain/usecases/invite_live_peers_use_case.dart';
import '../../domain/usecases/message_live_peers_use_case.dart';
import '../../domain/usecases/watch_invite_access_use_case.dart';
import 'invite_peers_event.dart';
import 'invite_peers_state.dart';

/// Lets the host add Peers to a live invite-only discussion.
class InvitePeersBloc extends Bloc<InvitePeersEvent, InvitePeersState> {
  InvitePeersBloc({
    required WatchInviteAccessUseCase watchAccess,
    required InviteLivePeersUseCase invite,
    required MessageLivePeersUseCase message,
  }) : _invite = invite,
       _message = message,
       super(const InvitePeersState()) {
    on<InvitePeersStarted>(
      (event, emit) => emit.forEach(
        watchAccess(),
        onData: (access) => state.copyWith(access: access),
      ),
    );
    on<InvitePeerToggled>(_onToggled);
    on<InvitePeersSubmitted>(_onSubmitted);
  }

  final InviteLivePeersUseCase _invite;
  final MessageLivePeersUseCase _message;

  void _onToggled(InvitePeerToggled event, Emitter<InvitePeersState> emit) {
    if (state.isSending) return;
    final selected = {...state.selected};
    if (selected.remove(event.peer.id) == null) {
      selected[event.peer.id] = event.peer;
    }
    emit(state.copyWith(selected: selected));
  }

  Future<void> _onSubmitted(
    InvitePeersSubmitted event,
    Emitter<InvitePeersState> emit,
  ) async {
    final ids = state.chosenIds;
    if (state.isSending || !state.access.canInvite || ids.isEmpty) return;
    emit(state.copyWith(status: InvitePeersStatus.sending, message: ''));
    try {
      final result = await _invite(ids);
      final count = result.sent ?? 0;
      if (count == 0) {
        throw DiscussionFailure(
          result.sent == null
              ? 'We couldn’t confirm the invitations.'
              : 'No new invitations were sent.',
        );
      }
      final failed = await _message(result.confirmed);
      final missed = count - result.confirmed.length + failed;
      emit(
        state.copyWith(
          status: InvitePeersStatus.sent,
          message:
              'Invitations sent: $count of ${ids.length}'
              '${missed > 0 ? '. Direct messages not sent: $missed.' : ''}',
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: InvitePeersStatus.error,
          message: discussionErrorMessage(error),
        ),
      );
    }
  }
}
