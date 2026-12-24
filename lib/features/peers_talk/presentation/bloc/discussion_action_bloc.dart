import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/discussion_failure.dart';
import '../../domain/usecases/cancel_discussion_use_case.dart';
import '../../domain/usecases/enter_discussion_use_case.dart';
import '../../domain/usecases/get_active_discussion_use_case.dart';
import '../../domain/usecases/get_discussion_room_use_case.dart';
import '../../domain/usecases/minimize_discussion_use_case.dart';
import '../../domain/usecases/set_discussion_reminder_use_case.dart';
import '../../domain/usecases/update_discussion_use_case.dart';
import 'discussion_action_event.dart';
import 'discussion_action_state.dart';

typedef _Emit = Emitter<DiscussionActionState>;

/// Opens, joins and changes one discussion at a time.
class DiscussionActionBloc
    extends Bloc<DiscussionActionEvent, DiscussionActionState> {
  DiscussionActionBloc({
    required GetActiveDiscussionUseCase getActive,
    required GetDiscussionRoomUseCase getRoom,
    required EnterDiscussionUseCase enter,
    required MinimizeDiscussionUseCase minimize,
    required SetDiscussionReminderUseCase setReminder,
    required CancelDiscussionUseCase cancel,
    required UpdateDiscussionUseCase update,
  }) : _getActive = getActive,
       _getRoom = getRoom,
       _enter = enter,
       _minimize = minimize,
       super(const DiscussionActionState()) {
    on<DiscussionDetailsRequested>(
      (event, emit) => _run(emit, () => _details(event.roomId)),
    );
    on<GlobalDiscussionJoinRequested>(
      (event, emit) => _run(
        emit,
        () => _joinGlobal(event, emit),
        label: 'Joining Open Mic…',
      ),
    );
    on<DiscussionEnterRequested>(
      (event, emit) => _run(emit, () async {
        await _enterRoom(event.roomId, emit, start: event.start);
        return DiscussionEnteredEffect(
          message: event.start
              ? 'Your GD is live! Say hi to your Peers.'
              : null,
          reload: true,
        );
      }, label: event.start ? 'Starting your GD…' : 'Joining…'),
    );
    on<DiscussionReminderToggled>(
      (event, emit) => _change(
        emit,
        () => setReminder(event.room.id, enabled: !event.room.hasReminder),
      ),
    );
    on<DiscussionCancelRequested>(
      (event, emit) => _change(emit, () => cancel(event.roomId)),
    );
    on<DiscussionUpdateSubmitted>(
      (event, emit) => _change(emit, () => update(event.room, event.draft)),
    );
  }

  final GetActiveDiscussionUseCase _getActive;
  final GetDiscussionRoomUseCase _getRoom;
  final EnterDiscussionUseCase _enter;
  final MinimizeDiscussionUseCase _minimize;

  Future<void> _run(
    _Emit emit,
    Future<DiscussionEffect> Function() action, {
    String label = DiscussionActionState.waiting,
  }) async {
    if (state.isBusy) return;
    emit(DiscussionActionState.busy(null, label));
    try {
      emit(DiscussionActionState.done(await action()));
    } catch (error) {
      emit(
        DiscussionActionState.done(
          DiscussionMessageEffect(discussionErrorMessage(error)),
        ),
      );
    }
  }

  Future<void> _change(_Emit emit, Future<void> Function() change) =>
      _run(emit, () async {
        await change();
        return const DiscussionChangedEffect();
      });

  /// True when the user is already in this discussion.
  bool _isInside(String roomId) {
    final active = _getActive().roomId;
    if (active == null) return false;
    if (active == roomId) return true;
    throw const DiscussionFailure(
      'You’re already in a GD. Leave it to join this one.',
    );
  }

  Future<DiscussionEffect> _details(String roomId) async => _isInside(roomId)
      ? const DiscussionEnteredEffect()
      : DiscussionDetailsEffect(await _getRoom(roomId));

  Future<DiscussionEffect> _joinGlobal(
    GlobalDiscussionJoinRequested event,
    _Emit emit,
  ) async {
    final room = event.room;
    if (_isInside(room.id)) return const DiscussionEnteredEffect();
    if (!room.isOpen) {
      return const DiscussionMessageEffect(
        'Open Mic isn’t live right now.',
        reload: true,
      );
    }
    if (room.isLive && room.sessionId.isEmpty && !room.can('start')) {
      return const DiscussionMessageEffect(
        'Open Mic is reconnecting. Try again soon.',
        reload: true,
      );
    }
    await _enterRoom(room.id, emit, start: room.needsStart);
    return const DiscussionEnteredEffect();
  }

  Future<void> _enterRoom(String id, _Emit emit, {required bool start}) async {
    await _enter(id, start: start);
    // The screen closed while connecting: keep the call in the mini player.
    if (emit.isDone) _minimize();
  }
}
