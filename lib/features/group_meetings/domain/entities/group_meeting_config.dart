import 'package:equatable/equatable.dart';
import 'group_meeting_entity.dart';
import 'group_meeting_type_entity.dart';

/// What the admin panel allows right now.
class GroupMeetingConfig extends Equatable {
  final bool canCreate;

  /// Why this member cannot create a meeting.
  final String? createMessage;

  /// A membership would let this member create.
  final bool upgradeRequired;
  final bool canInviteFreePeers;
  final int minGuests;
  final int maxGuests;
  final int maxTimes;
  final int maxDaysAhead;
  final List<GroupMeetingBilling> billingModes;

  /// Empty while the server does not support types yet.
  final List<GroupMeetingType> types;

  const GroupMeetingConfig({
    this.canCreate = true,
    this.createMessage,
    this.upgradeRequired = false,
    this.canInviteFreePeers = true,
    this.minGuests = 2,
    this.maxGuests = 11,
    this.maxTimes = 3,
    this.maxDaysAhead = 365,
    this.billingModes = GroupMeetingBilling.values,
    this.types = const [],
  });

  bool allowsSeats(int seats) => seats >= minGuests && seats <= maxGuests;

  String get seatsMessage => 'Enter a number from $minGuests to $maxGuests';

  @override
  List<Object?> get props => [
    canCreate,
    createMessage,
    upgradeRequired,
    canInviteFreePeers,
    minGuests,
    maxGuests,
    maxTimes,
    maxDaysAhead,
    billingModes,
    types,
  ];
}
