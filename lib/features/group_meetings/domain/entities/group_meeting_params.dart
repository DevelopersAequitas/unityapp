import 'dart:io';
import 'package:equatable/equatable.dart';
import 'group_meeting_entity.dart';

export 'group_meeting_config.dart';
export 'group_meeting_draft.dart';
export 'group_meeting_type_entity.dart';

enum GroupMeetingTab {
  invitations,
  upcoming,
  past;

  static GroupMeetingTab at(int index) =>
      values[index.clamp(0, values.length - 1)];
}

/// Changes the host makes to a meeting. Only the given parts are sent.
class GroupMeetingChanges extends Equatable {
  final GroupMeetingPlaceEntity? place;
  final List<DateTime>? times;
  final GroupMeetingBilling? billing;
  final List<String> sponsorIds;
  final String? typeKey;

  const GroupMeetingChanges({
    this.typeKey,
    this.place,
    this.times,
    this.billing,
    this.sponsorIds = const [],
  });

  @override
  List<Object?> get props => [typeKey, place, times, billing, sponsorIds];
}

class GroupMeetingReply extends Equatable {
  final bool accept;
  final List<String> timeIds;

  /// Null when the guest was not asked to sponsor.
  final bool? sponsor;

  /// The food or drink, when the type asks for one.
  final String? choice;

  /// A note when accepting, the reason when declining.
  final String note;

  const GroupMeetingReply({
    this.choice,
    required this.accept,
    this.timeIds = const [],
    this.sponsor,
    this.note = '',
  });

  @override
  List<Object?> get props => [accept, timeIds, sponsor, choice, note];
}

class GroupMeetingOutcome extends Equatable {
  final List<String> attendedIds;
  final String note;
  final File? photo;

  const GroupMeetingOutcome({
    required this.attendedIds,
    this.note = '',
    this.photo,
  });

  @override
  List<Object?> get props => [attendedIds, note, photo?.path];
}

class GroupMeetingPage extends Equatable {
  final List<GroupMeetingEntity> items;
  final bool hasMore;

  const GroupMeetingPage({required this.items, required this.hasMore});

  @override
  List<Object?> get props => [items, hasMore];
}
