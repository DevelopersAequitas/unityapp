import 'package:equatable/equatable.dart';
import 'group_meeting_type_entity.dart';

enum GroupMeetingStatus {
  open,
  confirmed,
  completed,
  cancelled,
  expired;

  bool get isActive => this == open || this == confirmed;
}

enum GroupMeetingBilling {
  host('host_sponsored'),
  split('split_equal'),
  members('member_sponsored');

  final String apiValue;
  const GroupMeetingBilling(this.apiValue);
}

enum GroupMeetingGuestStatus {
  pending,
  accepted,
  declined,
  left,
  removed,
  closed;

  bool get holdsSeat => this == pending || this == accepted;
}

enum GroupMeetingSponsorStatus { none, asked, agreed, refused }

/// What still stops the host from confirming the meeting.
enum GroupMeetingBlocker { notEnoughGuests, placeMissing, sponsorNotAgreed }

class GroupMeetingPeerEntity extends Equatable {
  final String id;
  final String name;
  final String? photoUrl;
  final String? designation;
  final String? companyName;
  final bool isPro;

  const GroupMeetingPeerEntity({
    required this.id,
    required this.name,
    this.photoUrl,
    this.designation,
    this.companyName,
    this.isPro = false,
  });

  String get subtitle => [
    designation,
    companyName,
  ].where((s) => s != null && s.trim().isNotEmpty).join(' · ');

  @override
  List<Object?> get props => [
    id,
    name,
    photoUrl,
    designation,
    companyName,
    isPro,
  ];
}

class GroupMeetingPlaceEntity extends Equatable {
  final String name;
  final String? address;
  final double latitude;
  final double longitude;
  final String? placeId;

  const GroupMeetingPlaceEntity({
    required this.name,
    this.address,
    required this.latitude,
    required this.longitude,
    this.placeId,
  });

  @override
  List<Object?> get props => [name, address, latitude, longitude, placeId];
}

class GroupMeetingTimeEntity extends Equatable {
  final String id;

  /// In the phone's own timezone.
  final DateTime startsAt;
  final List<String> availableUserIds;

  const GroupMeetingTimeEntity({
    required this.id,
    required this.startsAt,
    this.availableUserIds = const [],
  });

  bool get isUpcoming => startsAt.isAfter(DateTime.now());

  @override
  List<Object?> get props => [id, startsAt, availableUserIds];
}

class GroupMeetingGuestEntity extends Equatable {
  final GroupMeetingPeerEntity peer;
  final GroupMeetingGuestStatus status;
  final GroupMeetingSponsorStatus sponsorStatus;

  /// Food or drink. Only the host and the guest themself see it.
  final GroupMeetingChoice? choice;
  final String? replyNote;
  final bool? attended;

  const GroupMeetingGuestEntity({
    required this.peer,
    required this.status,
    this.sponsorStatus = GroupMeetingSponsorStatus.none,
    this.choice,
    this.replyNote,
    this.attended,
  });

  bool get isSponsor => sponsorStatus != GroupMeetingSponsorStatus.none;

  @override
  List<Object?> get props => [
    peer,
    status,
    sponsorStatus,
    choice,
    replyNote,
    attended,
  ];
}

class GroupMeetingEntity extends Equatable {
  final String id;
  final GroupMeetingType? type;
  final GroupMeetingChoice? myChoice;

  /// Only for the host.
  final List<GroupMeetingChoiceCount> choiceCounts;
  final String title;
  final String? note;
  final GroupMeetingStatus status;
  final GroupMeetingPeerEntity host;
  final int guestSeats;
  final int openSeats;
  final GroupMeetingBilling billing;
  final List<String> sponsorIds;
  final List<GroupMeetingTimeEntity> times;
  final String? confirmedTimeId;
  final DateTime? confirmedStartsAt;
  final int durationMinutes;
  final GroupMeetingPlaceEntity? place;
  final List<GroupMeetingGuestEntity> guests;
  final bool isHost;
  final GroupMeetingGuestStatus? myStatus;
  final GroupMeetingSponsorStatus mySponsorStatus;
  final List<GroupMeetingBlocker> blockers;
  final String? outcomeNote;
  final String? outcomePhotoUrl;
  final int version;

  const GroupMeetingEntity({
    required this.id,
    this.type,
    this.myChoice,
    this.choiceCounts = const [],
    required this.title,
    this.note,
    required this.status,
    required this.host,
    required this.guestSeats,
    required this.openSeats,
    required this.billing,
    this.sponsorIds = const [],
    this.times = const [],
    this.confirmedTimeId,
    this.confirmedStartsAt,
    this.durationMinutes = 90,
    this.place,
    this.guests = const [],
    required this.isHost,
    this.myStatus,
    this.mySponsorStatus = GroupMeetingSponsorStatus.none,
    this.blockers = const [],
    this.outcomeNote,
    this.outcomePhotoUrl,
    required this.version,
  });

  List<GroupMeetingGuestEntity> withStatus(GroupMeetingGuestStatus status) =>
      guests.where((g) => g.status == status).toList();

  List<GroupMeetingGuestEntity> get accepted =>
      withStatus(GroupMeetingGuestStatus.accepted);

  List<GroupMeetingTimeEntity> get upcomingTimes =>
      times.where((t) => t.isUpcoming).toList();

  bool get hasStarted =>
      confirmedStartsAt != null && !confirmedStartsAt!.isAfter(DateTime.now());

  /// The meeting can still be changed, replied to or left.
  bool get isChangeable => status.isActive && !hasStarted;

  bool get canReply =>
      !isHost &&
      isChangeable &&
      (status == GroupMeetingStatus.confirmed || upcomingTimes.isNotEmpty) &&
      (myStatus == GroupMeetingGuestStatus.pending ||
          (myStatus == GroupMeetingGuestStatus.accepted &&
              status == GroupMeetingStatus.open) ||
          (myStatus == GroupMeetingGuestStatus.declined && openSeats > 0));

  bool get canLeave =>
      !isHost && isChangeable && myStatus == GroupMeetingGuestStatus.accepted;

  bool get canComplete =>
      isHost && status == GroupMeetingStatus.confirmed && hasStarted;

  @override
  List<Object?> get props => [
    id,
    type,
    myChoice,
    choiceCounts,
    title,
    note,
    status,
    host,
    guestSeats,
    openSeats,
    billing,
    sponsorIds,
    times,
    confirmedTimeId,
    confirmedStartsAt,
    durationMinutes,
    place,
    guests,
    isHost,
    myStatus,
    mySponsorStatus,
    blockers,
    outcomeNote,
    outcomePhotoUrl,
    version,
  ];
}
