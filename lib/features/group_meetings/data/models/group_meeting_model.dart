import '../../../../core/utils/app_date_formatter.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../../domain/entities/group_meeting_params.dart';

typedef Json = Map<String, dynamic>;

/// Reads and writes the Group Meeting API.
class GroupMeetingModel {
  GroupMeetingModel._();

  static GroupMeetingConfig config(dynamic body) {
    final data = _map(_map(body)['data']);
    const defaults = GroupMeetingConfig();
    final modes = _strings(data['billing_modes']);
    return GroupMeetingConfig(
      canCreate: data['can_create'] != false,
      createMessage: _text(data['create_message']),
      upgradeRequired: data['upgrade_required'] == true,
      canInviteFreePeers: data['can_invite_free_peers'] != false,
      minGuests: _int(data['min_guests'], defaults.minGuests),
      maxGuests: _int(data['max_guests'], defaults.maxGuests),
      maxTimes: _int(data['max_times'], defaults.maxTimes),
      maxDaysAhead: _int(data['max_days_ahead'], defaults.maxDaysAhead),
      billingModes: modes.isEmpty
          ? defaults.billingModes
          : GroupMeetingBilling.values
                .where((b) => modes.contains(b.apiValue))
                .toList(),
      types: _maps(data['meeting_types']).map(_type).nonNulls.toList(),
    );
  }

  static GroupMeetingPage page(dynamic body) {
    final data = _map(_map(body)['data']);
    final pagination = _map(data['pagination']);
    return GroupMeetingPage(
      items: _maps(data['items']).map(_meeting).toList(),
      hasMore: _int(pagination['current_page']) < _int(pagination['last_page']),
    );
  }

  static GroupMeetingEntity one(dynamic body) =>
      _meeting(_map(_map(body)['data']));

  static Json draftBody(GroupMeetingDraft draft) => {
    'meeting_type': ?draft.type?.key,
    'host_preference': ?draft.hostChoice,
    'title': draft.title.trim(),
    if (draft.note.trim().isNotEmpty) 'note': draft.note.trim(),
    'guest_seats': draft.guestSeats,
    'guest_ids': draft.guests.map((g) => g.id).toList(),
    'billing': _billingBody(draft.billing, draft.sponsorIds),
    'time_options': _timesBody(draft.times),
    if (draft.place != null) 'place': _placeBody(draft.place!),
  };

  static Json changesBody(GroupMeetingChanges changes, int version) => {
    'version': version,
    'meeting_type': ?changes.typeKey,
    if (changes.place != null) 'place': _placeBody(changes.place!),
    if (changes.times != null) 'time_options': _timesBody(changes.times!),
    if (changes.billing != null)
      'billing': _billingBody(changes.billing!, changes.sponsorIds),
  };

  static Json replyBody(GroupMeetingReply reply) => {
    'reply': reply.accept ? 'accept' : 'decline',
    if (reply.accept && reply.timeIds.isNotEmpty) 'time_ids': reply.timeIds,
    if (reply.accept && reply.sponsor != null) 'sponsor': reply.sponsor,
    if (reply.accept) 'preference': ?reply.choice,
    if (reply.note.trim().isNotEmpty) 'note': reply.note.trim(),
  };

  static Json _billingBody(GroupMeetingBilling mode, List<String> sponsors) => {
    'mode': mode.apiValue,
    if (mode == GroupMeetingBilling.members) 'sponsor_ids': sponsors,
  };

  static List<String> _timesBody(List<DateTime> times) =>
      times.map(AppDateFormatter.toUtcIsoString).toList();

  static Json _placeBody(GroupMeetingPlaceEntity place) => {
    'name': place.name,
    if (place.address != null) 'address': place.address,
    'latitude': place.latitude,
    'longitude': place.longitude,
    if (place.placeId != null) 'place_id': place.placeId,
  };

  static GroupMeetingEntity _meeting(Json json) {
    final billing = _map(json['billing']);
    final viewer = _map(json['viewer']);
    final place = json['place'];
    return GroupMeetingEntity(
      id: json['id'].toString(),
      type: _type(_map(json['meeting_type'])),
      myChoice: _choice(_map(viewer['preference'])),
      choiceCounts: [
        for (final count in _maps(json['preference_counts']))
          GroupMeetingChoiceCount(
            label: _text(count['label']) ?? '',
            count: _int(count['count']),
          ),
      ],
      title: _text(json['title']) ?? 'Group Meeting',
      note: _text(json['note']),
      status:
          GroupMeetingStatus.values.asNameMap()[json['status']] ??
          GroupMeetingStatus.expired,
      host: _peer(_map(json['host'])),
      guestSeats: _int(json['guest_seats']),
      openSeats: _int(json['open_seats']),
      billing: GroupMeetingBilling.values.firstWhere(
        (b) => b.apiValue == billing['mode'],
        orElse: () => GroupMeetingBilling.split,
      ),
      sponsorIds: _strings(billing['sponsor_ids']),
      times: [
        for (final time in _maps(json['time_options']))
          if (AppDateFormatter.parseUtc(time['starts_at']) case final startsAt?)
            GroupMeetingTimeEntity(
              id: time['id'].toString(),
              startsAt: startsAt,
              availableUserIds: _strings(time['available_user_ids']),
            ),
      ],
      confirmedTimeId: _text(json['confirmed_time_id']),
      confirmedStartsAt: AppDateFormatter.parseUtc(json['confirmed_starts_at']),
      durationMinutes: _int(json['duration_minutes'], 90),
      place: place is Map ? _place(_map(place)) : null,
      guests: _maps(json['guests']).map(_guest).toList(),
      isHost: viewer['role'] == 'host',
      myStatus: GroupMeetingGuestStatus.values
          .asNameMap()[viewer['guest_status']],
      mySponsorStatus: _sponsorStatus(viewer['sponsor_status']),
      blockers: [
        for (final code in _strings(json['confirm_blockers'])) ?_blockers[code],
      ],
      outcomeNote: _text(json['outcome_note']),
      outcomePhotoUrl: _text(json['outcome_photo']),
      version: _int(json['version'], 1),
    );
  }

  static const Map<String, GroupMeetingBlocker> _blockers = {
    'not_enough_guests': GroupMeetingBlocker.notEnoughGuests,
    'place_missing': GroupMeetingBlocker.placeMissing,
    'sponsor_not_agreed': GroupMeetingBlocker.sponsorNotAgreed,
  };

  static GroupMeetingGuestEntity _guest(Json json) => GroupMeetingGuestEntity(
    peer: _peer(_map(json['peer'])),
    status:
        GroupMeetingGuestStatus.values.asNameMap()[json['status']] ??
        GroupMeetingGuestStatus.closed,
    sponsorStatus: _sponsorStatus(json['sponsor_status']),
    choice: _choice(_map(json['preference'])),
    replyNote: _text(json['reply_note']),
    attended: json['attended'] as bool?,
  );

  static GroupMeetingType? _type(Json json) {
    final key = _text(json['key']);
    if (key == null) return null;
    return GroupMeetingType(
      key: key,
      label: _text(json['label']) ?? key,
      question: _text(json['question']) ?? '',
      options: _maps(json['options']).map(_choice).nonNulls.toList(),
    );
  }

  static GroupMeetingChoice? _choice(Json json) {
    final key = _text(json['key']);
    return key == null
        ? null
        : GroupMeetingChoice(key: key, label: _text(json['label']) ?? key);
  }

  static GroupMeetingPeerEntity _peer(Json json) => GroupMeetingPeerEntity(
    id: json['id'].toString(),
    name: _text(json['display_name']) ?? _text(json['name']) ?? 'Peer',
    photoUrl: _text(json['profile_photo_image']),
    designation: _text(json['designation']),
    companyName: _text(json['company_name']),
    isPro: json['is_pro'] == true,
  );

  static GroupMeetingPlaceEntity? _place(Json json) {
    final latitude = double.tryParse('${json['latitude']}');
    final longitude = double.tryParse('${json['longitude']}');
    if (latitude == null || longitude == null) return null;
    return GroupMeetingPlaceEntity(
      name: _text(json['name']) ?? 'Meeting place',
      address: _text(json['address']),
      latitude: latitude,
      longitude: longitude,
      placeId: _text(json['place_id']),
    );
  }

  static GroupMeetingSponsorStatus _sponsorStatus(dynamic value) =>
      GroupMeetingSponsorStatus.values.asNameMap()[value] ??
      GroupMeetingSponsorStatus.none;

  static Json _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : const {};

  static List<Json> _maps(dynamic value) =>
      value is List ? value.whereType<Map>().map(_map).toList() : const [];

  static List<String> _strings(dynamic value) =>
      value is List ? value.map((v) => v.toString()).toList() : const [];

  static int _int(dynamic value, [int fallback = 0]) =>
      int.tryParse('$value') ?? fallback;

  static String? _text(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }
}
