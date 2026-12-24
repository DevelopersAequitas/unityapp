import 'package:equatable/equatable.dart';

class DiscussionRoomEntity extends Equatable {
  const DiscussionRoomEntity({
    required this.id,
    this.name = 'Group Discussion',
    this.topic = '',
    this.scope = 'public',
    this.status = '',
    this.isGlobal = false,
    this.sessionId = '',
    this.startsAt,
    this.hasEndTime = false,
    this.durationMinutes,
    this.industryId,
    this.allowChat = true,
    this.allowRaisedHands = true,
    this.hasReminder = false,
    this.allowedActions = const {},
    this.host,
  });

  final String id, name, topic, scope, status, sessionId;
  final bool isGlobal, hasEndTime, allowChat, allowRaisedHands, hasReminder;
  final DateTime? startsAt;
  final int? durationMinutes;
  final String? industryId;
  final Set<String> allowedActions;
  final DiscussionHostEntity? host;

  String get title => isGlobal ? 'Open Mic' : name;
  bool get isLive => status == 'live';
  bool get isClosed =>
      const {'ended', 'cancelled', 'canceled'}.contains(status.toLowerCase());
  bool can(String action) => allowedActions.contains(action);

  @override
  List<Object?> get props => [
    id,
    name,
    topic,
    scope,
    status,
    isGlobal,
    sessionId,
    startsAt,
    hasEndTime,
    durationMinutes,
    industryId,
    allowChat,
    allowRaisedHands,
    hasReminder,
    allowedActions,
    host,
  ];
}

class DiscussionHostEntity extends Equatable {
  const DiscussionHostEntity({required this.name, this.photoUrl});
  final String name;
  final String? photoUrl;
  @override
  List<Object?> get props => [name, photoUrl];
}
