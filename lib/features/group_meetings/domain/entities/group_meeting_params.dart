import 'dart:io';
import 'package:equatable/equatable.dart';
import 'group_meeting_entity.dart';

/// What the admin panel allows right now.
class GroupMeetingConfig extends Equatable {
  final bool canCreate;

  /// Why this member cannot create a table.
  final String? createMessage;
  final int minGuests;
  final int maxGuests;
  final int maxTimes;
  final int maxDaysAhead;
  final List<GroupMeetingBilling> billingModes;

  const GroupMeetingConfig({
    this.canCreate = true,
    this.createMessage,
    this.minGuests = 2,
    this.maxGuests = 11,
    this.maxTimes = 3,
    this.maxDaysAhead = 365,
    this.billingModes = GroupMeetingBilling.values,
  });

  bool allowsSeats(int seats) => seats >= minGuests && seats <= maxGuests;

  String get seatsMessage => 'Enter a number from $minGuests to $maxGuests';

  @override
  List<Object?> get props => [
    canCreate,
    createMessage,
    minGuests,
    maxGuests,
    maxTimes,
    maxDaysAhead,
    billingModes,
  ];
}

enum GroupMeetingTab {
  invitations,
  upcoming,
  past;

  static GroupMeetingTab at(int index) =>
      values[index.clamp(0, values.length - 1)];
}

class GroupMeetingDraft extends Equatable {
  final String title;
  final String note;
  final int guestSeats;
  final List<GroupMeetingPeerEntity> guests;
  final GroupMeetingBilling billing;
  final List<String> sponsorIds;
  final List<DateTime> times;
  final GroupMeetingPlaceEntity? place;

  const GroupMeetingDraft({
    this.title = '',
    this.note = '',
    this.guestSeats = 4,
    this.guests = const [],
    this.billing = GroupMeetingBilling.host,
    this.sponsorIds = const [],
    this.times = const [],
    this.place,
  });

  /// The first thing still missing, in the order of the form.
  String? problem(GroupMeetingConfig config) {
    if (title.trim().length < 3) return 'Give your table a title';
    if (!config.allowsSeats(guestSeats)) return config.seatsMessage;
    if (guests.length > guestSeats) {
      return 'You selected ${guests.length} Peers for $guestSeats seats';
    }
    if (guests.length < config.minGuests) {
      return 'Select at least ${config.minGuests} Peers';
    }
    if (billing == GroupMeetingBilling.members && sponsorIds.isEmpty) {
      return 'Choose who will sponsor the bill';
    }
    if (times.isEmpty) return 'Add a date and time';
    if (times.any((t) => !t.isAfter(DateTime.now()))) {
      return 'Choose a time in the future';
    }
    return null;
  }

  GroupMeetingDraft copyWith({
    String? title,
    String? note,
    int? guestSeats,
    List<GroupMeetingPeerEntity>? guests,
    GroupMeetingBilling? billing,
    List<String>? sponsorIds,
    List<DateTime>? times,
    GroupMeetingPlaceEntity? place,
  }) => GroupMeetingDraft(
    title: title ?? this.title,
    note: note ?? this.note,
    guestSeats: guestSeats ?? this.guestSeats,
    guests: guests ?? this.guests,
    billing: billing ?? this.billing,
    sponsorIds: sponsorIds ?? this.sponsorIds,
    times: times ?? this.times,
    place: place ?? this.place,
  );

  @override
  List<Object?> get props => [
    title,
    note,
    guestSeats,
    guests,
    billing,
    sponsorIds,
    times,
    place,
  ];
}

/// Changes the host makes to a table. Only the given parts are sent.
class GroupMeetingChanges extends Equatable {
  final GroupMeetingPlaceEntity? place;
  final List<DateTime>? times;
  final GroupMeetingBilling? billing;
  final List<String> sponsorIds;

  const GroupMeetingChanges({
    this.place,
    this.times,
    this.billing,
    this.sponsorIds = const [],
  });

  @override
  List<Object?> get props => [place, times, billing, sponsorIds];
}

class GroupMeetingReply extends Equatable {
  final bool accept;
  final List<String> timeIds;

  /// Null when the guest was not asked to sponsor.
  final bool? sponsor;
  final String note;

  const GroupMeetingReply({
    required this.accept,
    this.timeIds = const [],
    this.sponsor,
    this.note = '',
  });

  @override
  List<Object?> get props => [accept, timeIds, sponsor, note];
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
