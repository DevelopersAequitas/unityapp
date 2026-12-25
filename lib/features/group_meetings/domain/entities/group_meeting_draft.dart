import 'package:equatable/equatable.dart';
import 'group_meeting_config.dart';
import 'group_meeting_entity.dart';
import 'group_meeting_type_entity.dart';

/// The steps of the create flow, in order.
enum GroupMeetingStep {
  occasion,
  guests,
  schedule,
  payment,
  review;

  bool get isFirst => index == 0;
  bool get isLast => index == values.length - 1;
}

class GroupMeetingDraft extends Equatable {
  final GroupMeetingType? type;

  /// The host's own food or drink.
  final String? hostChoice;
  final String title;
  final String note;
  final int guestSeats;
  final List<GroupMeetingPeerEntity> guests;
  final GroupMeetingBilling billing;
  final List<String> sponsorIds;
  final List<DateTime> times;
  final GroupMeetingPlaceEntity? place;

  const GroupMeetingDraft({
    this.type,
    this.hostChoice,
    this.title = '',
    this.note = '',
    this.guestSeats = 4,
    this.guests = const [],
    this.billing = GroupMeetingBilling.host,
    this.sponsorIds = const [],
    this.times = const [],
    this.place,
  });

  /// Something would be lost by leaving the form.
  bool get isStarted =>
      type != null ||
      title.trim().isNotEmpty ||
      guests.isNotEmpty ||
      times.isNotEmpty ||
      place != null;

  /// What is still missing in [step], or null when it is complete.
  String? problemIn(GroupMeetingStep step, GroupMeetingConfig config) =>
      switch (step) {
        GroupMeetingStep.occasion => _occasionProblem(config),
        GroupMeetingStep.guests => _guestsProblem(config),
        GroupMeetingStep.schedule => _scheduleProblem(),
        GroupMeetingStep.payment =>
          billing == GroupMeetingBilling.members && sponsorIds.isEmpty
              ? 'Choose who will sponsor the bill'
              : null,
        GroupMeetingStep.review => null,
      };

  /// The first step that is not complete.
  GroupMeetingStep? firstIncomplete(GroupMeetingConfig config) {
    for (final step in GroupMeetingStep.values) {
      if (problemIn(step, config) != null) return step;
    }
    return null;
  }

  String? _occasionProblem(GroupMeetingConfig config) {
    if (type == null && config.types.isNotEmpty) {
      return 'Choose what kind of Table you are planning';
    }
    if (title.trim().length < 3) return 'Give your Table a title';
    return null;
  }

  String? _guestsProblem(GroupMeetingConfig config) {
    if (!config.allowsSeats(guestSeats)) return config.seatsMessage;
    if (guests.length > guestSeats) {
      return 'You selected ${guests.length} Peers, but chose $guestSeats guests';
    }
    if (guests.length < config.minGuests) {
      return 'Select at least ${config.minGuests} Peers';
    }
    return null;
  }

  String? _scheduleProblem() {
    if (times.isEmpty) return 'Add a date and time';
    if (times.any((t) => !t.isAfter(DateTime.now()))) {
      return 'Choose a time in the future';
    }
    return null;
  }

  /// A food choice means nothing for another type, so it is cleared.
  GroupMeetingDraft withType(GroupMeetingType type) =>
      type.key == this.type?.key
      ? this
      : _copy(type: type, hostChoice: () => null);

  GroupMeetingDraft withHostChoice(String? choice) =>
      _copy(hostChoice: () => choice);

  GroupMeetingDraft copyWith({
    String? title,
    String? note,
    int? guestSeats,
    List<GroupMeetingPeerEntity>? guests,
    GroupMeetingBilling? billing,
    List<String>? sponsorIds,
    List<DateTime>? times,
    GroupMeetingPlaceEntity? place,
  }) => _copy(
    title: title,
    note: note,
    guestSeats: guestSeats,
    guests: guests,
    billing: billing,
    sponsorIds: sponsorIds,
    times: times,
    place: place,
  );

  GroupMeetingDraft _copy({
    GroupMeetingType? type,
    String? Function()? hostChoice,
    String? title,
    String? note,
    int? guestSeats,
    List<GroupMeetingPeerEntity>? guests,
    GroupMeetingBilling? billing,
    List<String>? sponsorIds,
    List<DateTime>? times,
    GroupMeetingPlaceEntity? place,
  }) => GroupMeetingDraft(
    type: type ?? this.type,
    hostChoice: hostChoice == null ? this.hostChoice : hostChoice(),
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
    type,
    hostChoice,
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
