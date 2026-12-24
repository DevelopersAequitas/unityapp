import 'package:equatable/equatable.dart';

/// What the create and edit form returns.
class DiscussionDraftEntity extends Equatable {
  const DiscussionDraftEntity({
    required this.name,
    required this.topic,
    required this.allowChat,
    required this.allowRaisedHands,
    required this.scope,
    this.industryId,
    this.durationMinutes,
    this.startsAt,
    this.speakerIds = const [],
    this.moderatorIds = const [],
    this.guestIds = const [],
  });

  static bool isValidDuration(int? minutes) =>
      minutes != null && minutes >= 5 && minutes <= 4320;

  final String name, topic, scope;
  final bool allowChat, allowRaisedHands;
  final String? industryId;
  final int? durationMinutes;
  final DateTime? startsAt;
  final List<String> speakerIds, moderatorIds, guestIds;

  bool get isScheduled => startsAt != null;

  /// The optional values take a getter so they can be cleared.
  DiscussionDraftEntity copyWith({
    String? name,
    String? topic,
    String? scope,
    bool? allowChat,
    bool? allowRaisedHands,
    String? Function()? industryId,
    int? Function()? durationMinutes,
    DateTime? Function()? startsAt,
    List<String>? speakerIds,
    List<String>? moderatorIds,
    List<String>? guestIds,
  }) => DiscussionDraftEntity(
    name: name ?? this.name,
    topic: topic ?? this.topic,
    scope: scope ?? this.scope,
    allowChat: allowChat ?? this.allowChat,
    allowRaisedHands: allowRaisedHands ?? this.allowRaisedHands,
    industryId: industryId == null ? this.industryId : industryId(),
    durationMinutes: durationMinutes == null
        ? this.durationMinutes
        : durationMinutes(),
    startsAt: startsAt == null ? this.startsAt : startsAt(),
    speakerIds: speakerIds ?? this.speakerIds,
    moderatorIds: moderatorIds ?? this.moderatorIds,
    guestIds: guestIds ?? this.guestIds,
  );

  @override
  List<Object?> get props => [
    name,
    topic,
    scope,
    allowChat,
    allowRaisedHands,
    industryId,
    durationMinutes,
    startsAt,
    speakerIds,
    moderatorIds,
    guestIds,
  ];
}
