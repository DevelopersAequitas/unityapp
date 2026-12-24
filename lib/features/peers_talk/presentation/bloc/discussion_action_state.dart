import 'package:equatable/equatable.dart';
import '../../domain/entities/discussion_room_entity.dart';

/// Shared by the blocs that open, change and create discussions.
class DiscussionActionState extends Equatable {
  const DiscussionActionState({this.isBusy = false, this.effect})
    : label = waiting;
  const DiscussionActionState.busy([this.effect, this.label = waiting])
    : isBusy = true;
  const DiscussionActionState.done([this.effect])
    : isBusy = false,
      label = waiting;

  static const String waiting = 'Please wait…';

  /// What the user is waiting for.
  final String label;
  final bool isBusy;
  final DiscussionEffect? effect;
  @override
  List<Object?> get props => [isBusy, effect, label];
}

/// Something the screen should do once.
sealed class DiscussionEffect extends Equatable {
  const DiscussionEffect();
  @override
  List<Object?> get props => [];
}

final class DiscussionMessageEffect extends DiscussionEffect {
  const DiscussionMessageEffect(this.message, {this.reload = false});
  final String message;
  final bool reload;
  @override
  List<Object?> get props => [message, reload];
}

final class DiscussionChangedEffect extends DiscussionEffect {
  const DiscussionChangedEffect();
}

final class DiscussionDetailsEffect extends DiscussionEffect {
  const DiscussionDetailsEffect(this.room);
  final DiscussionRoomEntity room;
  @override
  List<Object?> get props => [room];
}

final class DiscussionEnteredEffect extends DiscussionEffect {
  const DiscussionEnteredEffect({this.message, this.reload = false});
  final String? message;
  final bool reload;
  @override
  List<Object?> get props => [message, reload];
}

final class DiscussionCreatedEffect extends DiscussionEffect {
  const DiscussionCreatedEffect(
    this.roomId, {
    required this.message,
    required this.scheduled,
  });
  final String roomId, message;
  final bool scheduled;
  @override
  List<Object?> get props => [roomId, message, scheduled];
}
