import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/discussion_failure.dart';
import '../../domain/entities/discussion_highlights_entity.dart';
import '../../domain/entities/discussion_room_entity.dart';
import '../../domain/usecases/enter_discussion_use_case.dart';
import '../../domain/usecases/get_active_discussion_use_case.dart';
import '../../domain/usecases/get_discussion_highlights_use_case.dart';
import '../../domain/usecases/get_discussion_room_use_case.dart';
import '../../domain/usecases/minimize_discussion_use_case.dart';
import '../../domain/usecases/set_discussion_reminder_use_case.dart';
import 'discussion_action_state.dart';

class DiscussionHighlightState extends Equatable {
  const DiscussionHighlightState({
    this.highlights,
    this.isLoading = true,
    this.isBusy = false,
  });

  /// Null until the first answer, or when it could not be loaded.
  final DiscussionHighlightsEntity? highlights;
  final bool isLoading, isBusy;

  @override
  List<Object?> get props => [highlights, isLoading, isBusy];
}

/// The Group Discussion card on Home: what to show, joining, and reminders.
class DiscussionHighlightCubit extends Cubit<DiscussionHighlightState> {
  DiscussionHighlightCubit({
    required this.getHighlights,
    required this.getActive,
    required this.getRoom,
    required this.enter,
    required this.minimize,
    required this.setReminder,
  }) : super(const DiscussionHighlightState());

  final GetDiscussionHighlightsUseCase getHighlights;
  final GetActiveDiscussionUseCase getActive;
  final GetDiscussionRoomUseCase getRoom;
  final EnterDiscussionUseCase enter;
  final MinimizeDiscussionUseCase minimize;
  final SetDiscussionReminderUseCase setReminder;

  /// Raised by every load, so an older answer is dropped.
  int _load = 0;

  Future<void> load() async {
    final load = ++_load;
    var highlights = state.highlights;
    try {
      highlights = await getHighlights();
    } catch (_) {
      // The card keeps what it had, or simply opens the feature.
    }
    if (isClosed || load != _load) return;
    emit(
      DiscussionHighlightState(
        highlights: highlights,
        isLoading: false,
        isBusy: state.isBusy,
      ),
    );
  }

  Future<DiscussionEffect?> join(DiscussionRoomEntity room) => _run(() async {
    final active = getActive().roomId;
    if (active == room.id) return const DiscussionEnteredEffect();
    if (active != null) {
      return const DiscussionMessageEffect(
        'You’re already in a GD. Leave it to join this one.',
      );
    }
    if (!room.isGlobal) {
      // It may have ended since Home was loaded.
      final latest = await getRoom(room.id);
      if (!latest.isLive) {
        return const DiscussionMessageEffect('This GD has ended.');
      }
      if (!latest.can('join')) return DiscussionDetailsEffect(latest);
    }
    await enter(room.id, start: room.needsStart);
    // Home closed while connecting: keep the call in the mini player.
    if (isClosed) minimize();
    return const DiscussionEnteredEffect();
  });

  Future<DiscussionEffect?> remind(DiscussionRoomEntity room) => _run(() async {
    await setReminder(room.id, enabled: true);
    return const DiscussionChangedEffect();
  });

  /// Null when another action is still running.
  Future<DiscussionEffect?> _run(
    Future<DiscussionEffect> Function() action,
  ) async {
    if (state.isBusy) return null;
    _setBusy(true);
    try {
      return await action();
    } catch (error) {
      return DiscussionMessageEffect(discussionErrorMessage(error));
    } finally {
      if (!isClosed) {
        _setBusy(false);
        load();
      }
    }
  }

  void _setBusy(bool isBusy) => emit(
    DiscussionHighlightState(
      highlights: state.highlights,
      isLoading: state.isLoading,
      isBusy: isBusy,
    ),
  );
}
