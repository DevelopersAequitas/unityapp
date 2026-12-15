import 'package:unity_app/features/events/domain/entities/user_registration_info.dart';

import '../../../../core/utils/app_date_formatter.dart';
import '../../domain/entities/event_entity.dart';

class EventCircleModel extends EventCircleEntity {
  const EventCircleModel({
    required super.id,
    required super.name,
    super.slug,
    super.stateName,
  });

  factory EventCircleModel.fromJson(Map<String, dynamic> json) {
    return EventCircleModel(
      id: json['id']?.toString() ?? json['circle_id']?.toString() ?? '',
      name: (json['name'] ??
              json['circle_name'] ??
              json['title'] ??
              json['circleName'] ??
              '')
          .toString(),
      slug: json['slug']?.toString(),
      stateName: json['state_name']?.toString() ?? json['state']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name, 'slug': slug, 'state_name': stateName};
  }
}

class EventModel extends EventEntity {
  const EventModel({
    required super.eventId,
    required super.occurrenceId,
    required super.title,
    super.description = '',
    super.eventType = 'chapter_event',
    super.eventCategory = 'networking',
    super.mode = 'in_person',
    super.startAt,
    super.endAt,
    super.formattedStartAt,
    super.recurrence,
    super.status = 'scheduled',
    super.registeredCount = 0,
    super.checkedInCount = 0,
    super.imageUrl,
    super.location,
    super.venueName,
    super.cityName,
    super.meetingLink,
    super.circleId,
    super.circleIds = const [],
    super.circles = const [],
    super.circle,
    super.groupStatus = 'upcoming',
    super.isPaid = false,
    super.ticketPrice,
    super.currency = 'INR',
    super.visitorRegistrationEnabled = true,
    super.allowFreePeers = true,
    super.userRegistration,
    super.displayDate,
    super.displayTime,
    super.whatYoullGain = const [],
    super.agendaItems = const [],
    super.speakers = const [],
    super.organizerName,
    super.actionButton,
    super.userContext,
    super.pricing,
  });

  @override
  EventModel copyWith({
    String? eventId,
    String? occurrenceId,
    String? title,
    String? description,
    String? eventType,
    String? eventCategory,
    String? mode,
    DateTime? startAt,
    DateTime? endAt,
    String? formattedStartAt,
    String? recurrence,
    String? status,
    int? registeredCount,
    int? checkedInCount,
    String? imageUrl,
    String? location,
    String? venueName,
    String? cityName,
    String? meetingLink,
    String? circleId,
    List<String>? circleIds,
    List<EventCircleEntity>? circles,
    EventCircleEntity? circle,
    String? groupStatus,
    bool? isPaid,
    String? ticketPrice,
    String? currency,
    bool? visitorRegistrationEnabled,
    bool? allowFreePeers,
    UserRegistrationInfo? userRegistration,
    String? displayDate,
    String? displayTime,
    List<String>? whatYoullGain,
    List<Map<String, String>>? agendaItems,
    List<Map<String, String>>? speakers,
    String? organizerName,
    EventActionButton? actionButton,
    EventUserContext? userContext,
    EventPricing? pricing,
  }) {
    return EventModel(
      eventId: eventId ?? this.eventId,
      occurrenceId: occurrenceId ?? this.occurrenceId,
      title: title ?? this.title,
      description: description ?? this.description,
      eventType: eventType ?? this.eventType,
      eventCategory: eventCategory ?? this.eventCategory,
      mode: mode ?? this.mode,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      formattedStartAt: formattedStartAt ?? this.formattedStartAt,
      recurrence: recurrence ?? this.recurrence,
      status: status ?? this.status,
      registeredCount: registeredCount ?? this.registeredCount,
      checkedInCount: checkedInCount ?? this.checkedInCount,
      imageUrl: imageUrl ?? this.imageUrl,
      location: location ?? this.location,
      venueName: venueName ?? this.venueName,
      cityName: cityName ?? this.cityName,
      meetingLink: meetingLink ?? this.meetingLink,
      circleId: circleId ?? this.circleId,
      circleIds: circleIds ?? this.circleIds,
      circles: circles ?? this.circles,
      circle: circle ?? this.circle,
      groupStatus: groupStatus ?? this.groupStatus,
      isPaid: isPaid ?? this.isPaid,
      ticketPrice: ticketPrice ?? this.ticketPrice,
      currency: currency ?? this.currency,
      visitorRegistrationEnabled:
          visitorRegistrationEnabled ?? this.visitorRegistrationEnabled,
      allowFreePeers: allowFreePeers ?? this.allowFreePeers,
      userRegistration: userRegistration ?? this.userRegistration,
      displayDate: displayDate ?? this.displayDate,
      displayTime: displayTime ?? this.displayTime,
      whatYoullGain: whatYoullGain ?? this.whatYoullGain,
      agendaItems: agendaItems ?? this.agendaItems,
      speakers: speakers ?? this.speakers,
      organizerName: organizerName ?? this.organizerName,
      actionButton: actionButton ?? this.actionButton,
      userContext: userContext ?? this.userContext,
      pricing: pricing ?? this.pricing,
    );
  }

  factory EventModel.fromJson(
    Map<String, dynamic> json, {
    String defaultGroup = 'upcoming',
  }) {
    final eventObj = json['event'] is Map<String, dynamic>
        ? json['event'] as Map<String, dynamic>
        : (json['occurrence'] is Map<String, dynamic> &&
                  (json['occurrence'] as Map<String, dynamic>)['event']
                      is Map<String, dynamic>
              ? (json['occurrence'] as Map<String, dynamic>)['event']
                    as Map<String, dynamic>
              : null);

    final eventId =
        (json['event_id'] ??
                json['id'] ??
                eventObj?['id'] ??
                eventObj?['event_id'] ??
                '')
            .toString();
    String occurrenceId = (json['occurrence_id'] ?? '').toString();
    if (occurrenceId.isEmpty) {
      for (final key in ['occurrences', 'upcoming_occurrences']) {
        if (json[key] is List && (json[key] as List).isNotEmpty) {
          final first = (json[key] as List).first;
          if (first is Map<String, dynamic>) {
            final oid = (first['occurrence_id'] ?? first['id'])?.toString();
            if (oid != null && oid.trim().isNotEmpty) {
              occurrenceId = oid.trim();
              break;
            }
          }
        }
      }
    }
    if (occurrenceId.isEmpty) {
      occurrenceId = (json['id'] ?? eventId).toString();
    }
    final title =
        (json['title'] ??
                json['name'] ??
                eventObj?['title'] ??
                eventObj?['name'] ??
                '')
            .toString();
    final description =
        (json['description'] ??
                json['about'] ??
                eventObj?['description'] ??
                eventObj?['about'] ??
                '')
            .toString();
    final eventType =
        (json['event_type'] ?? eventObj?['event_type'] ?? 'chapter_event')
            .toString();
    final eventCategory =
        (json['event_category'] ?? eventObj?['event_category'] ?? '')
            .toString();
    // mode can be 'one_time', 'online', 'in_person', or null; map delivery_mode as fallback
    final mode =
        (json['mode'] ??
                json['delivery_mode'] ??
                eventObj?['mode'] ??
                eventObj?['delivery_mode'] ??
                '')
            .toString();

    final occurrenceObj = json['occurrence'] is Map<String, dynamic>
        ? json['occurrence'] as Map<String, dynamic>
        : null;

    final formattedStartAt =
        json['formatted_start_at']?.toString() ??
        occurrenceObj?['formatted_start_at']?.toString() ??
        eventObj?['formatted_start_at']?.toString();

    // Prefer the UTC ISO timestamp so it is converted to the device's local
    // timezone. ormatted_start_at is a timezone-less display string in the
    // backend timezone (UTC) and is only a last-resort fallback.
    final rawStart = json['scheduled_start_time'] ??
        occurrenceObj?['scheduled_start_time'] ??
        eventObj?['scheduled_start_time'] ??
        json['start_at'] ??
        json['actual_start_time'] ??
        json['start_datetime'] ??
        json['starts_at'] ??
        json['start_date'] ??
        occurrenceObj?['start_at'] ??
        occurrenceObj?['start_datetime'] ??
        occurrenceObj?['starts_at'] ??
        occurrenceObj?['start_date'] ??
        eventObj?['start_at'] ??
        eventObj?['start_datetime'] ??
        eventObj?['starts_at'] ??
        eventObj?['start_date'] ??
        ((formattedStartAt != null && formattedStartAt.trim().isNotEmpty)
            ? formattedStartAt.trim()
            : null);

    final startAt = AppDateFormatter.parseEventDateTime(rawStart);

    final durSec = int.tryParse(
          (json['duration_seconds'] ??
                  json['event_duration_seconds'] ??
                  occurrenceObj?['duration_seconds'] ??
                  eventObj?['duration_seconds'] ??
                  '')
              .toString(),
        ) ??
        0;
    final durMin = int.tryParse(
          (json['duration_minutes'] ??
                  json['event_duration_minutes'] ??
                  json['duration_in_minutes'] ??
                  json['duration'] ??
                  occurrenceObj?['duration_minutes'] ??
                  occurrenceObj?['duration'] ??
                  eventObj?['duration_minutes'] ??
                  eventObj?['duration'] ??
                  '')
              .toString(),
        ) ??
        0;

    // Prioritize direct scheduled end time from API (e.g. scheduled_end_time or end_at in UTC)
    final rawEnd = json['scheduled_end_time'] ??
        occurrenceObj?['scheduled_end_time'] ??
        eventObj?['scheduled_end_time'] ??
        json['end_at'] ??
        json['actual_end_time'] ??
        json['end_datetime'] ??
        json['ends_at'] ??
        json['end_date'] ??
        occurrenceObj?['end_at'] ??
        occurrenceObj?['actual_end_time'] ??
        occurrenceObj?['end_datetime'] ??
        occurrenceObj?['ends_at'] ??
        occurrenceObj?['end_date'] ??
        eventObj?['end_at'] ??
        eventObj?['actual_end_time'] ??
        eventObj?['end_datetime'] ??
        eventObj?['ends_at'] ??
        eventObj?['end_date'];

    var endAt = AppDateFormatter.parseEventDateTime(rawEnd);

    // Fallback to duration only if API does not provide an explicit end time
    if (endAt == null && startAt != null && (durSec > 0 || durMin > 0)) {
      endAt = startAt.add(
        durSec > 0 ? Duration(seconds: durSec) : Duration(minutes: durMin),
      );
    }

    if (endAt == null && startAt != null) {
      final totalRounds = int.tryParse(
            (json['total_rounds'] ?? eventObj?['total_rounds'] ?? '').toString(),
          ) ??
          0;
      final roundSec = int.tryParse(
            (json['round_duration_seconds'] ??
                    eventObj?['round_duration_seconds'] ??
                    '')
                .toString(),
          ) ??
          0;
      final breakSec = int.tryParse(
            (json['break_duration_seconds'] ??
                    eventObj?['break_duration_seconds'] ??
                    '')
                .toString(),
          ) ??
          0;
      if (totalRounds > 0 && roundSec > 0) {
        endAt = startAt.add(
          Duration(seconds: totalRounds * (roundSec + breakSec)),
        );
      }
    }
    final recurrence =
        json['recurrence']?.toString() ??
        occurrenceObj?['recurrence']?.toString() ??
        eventObj?['recurrence']?.toString();
    final status = (json['status'] ??
            occurrenceObj?['status'] ??
            eventObj?['status'] ??
            'scheduled')
        .toString();

    final registeredCount =
        int.tryParse(
          (json['registered_count'] ?? eventObj?['registered_count'] ?? '')
              .toString(),
        ) ??
        0;
    final checkedInCount =
        int.tryParse(
          (json['checked_in_count'] ?? eventObj?['checked_in_count'] ?? '')
              .toString(),
        ) ??
        0;

    final imageUrl =
        json['image_url']?.toString() ??
        json['imageUrl']?.toString() ??
        json['banner_url']?.toString() ??
        json['bannerUrl']?.toString() ??
        json['cover_url']?.toString() ??
        json['coverUrl']?.toString() ??
        json['media_url']?.toString() ??
        json['poster_url']?.toString() ??
        json['image']?.toString() ??
        json['banner']?.toString() ??
        json['cover']?.toString() ??
        json['flyer_url']?.toString() ??
        json['photo_url']?.toString() ??
        eventObj?['image_url']?.toString() ??
        eventObj?['imageUrl']?.toString() ??
        eventObj?['banner_url']?.toString() ??
        eventObj?['bannerUrl']?.toString() ??
        eventObj?['cover_url']?.toString() ??
        eventObj?['coverUrl']?.toString() ??
        eventObj?['media_url']?.toString() ??
        eventObj?['poster_url']?.toString() ??
        eventObj?['image']?.toString() ??
        eventObj?['banner']?.toString() ??
        eventObj?['cover']?.toString() ??
        (json['media'] is Map ? json['media']['url']?.toString() : null) ??
        (eventObj?['media'] is Map
            ? eventObj!['media']['url']?.toString()
            : null);

    // location can be a nested map {name, address, text, venue_name, city, state} or a plain string
    String? extractLocation(dynamic raw, dynamic textFallback) {
      if (raw is Map<String, dynamic>) {
        final name = raw['name']?.toString().trim();
        final address = raw['address']?.toString().trim();
        if (name != null &&
            name.isNotEmpty &&
            address != null &&
            address.isNotEmpty) {
          return '$name, $address';
        }
        return name ??
            address ??
            raw['text']?.toString() ??
            raw['venue_name']?.toString() ??
            raw['location_text']?.toString();
      }
      if (raw is String && raw.isNotEmpty) return raw;
      if (textFallback is String && textFallback.isNotEmpty) {
        return textFallback;
      }
      return null;
    }

    final rawLocation =
        json['location'] ??
        json['venue'] ??
        eventObj?['location'] ??
        eventObj?['venue'];
    final rawVenue = json['venue'] ?? eventObj?['venue'];
    String? readString(dynamic value) {
      if (value is Map) {
        value = value['name'] ?? value['label'] ?? value['value'];
      }
      final text = value?.toString().trim();
      return text == null || text.isEmpty ? null : text;
    }

    final venueName = readString(
      (rawVenue is Map
          ? rawVenue['venue_name'] ?? rawVenue['venueName'] ?? rawVenue['name']
          : rawVenue) ??
          (rawLocation is Map
              ? rawLocation['venue_name'] ??
                    rawLocation['venueName'] ??
                    rawLocation['name']
              : null),
    );
    final cityName = readString(
      (rawLocation is Map ? rawLocation['city'] : null) ??
          (rawLocation is Map ? rawLocation['city_name'] : null) ??
          (rawVenue is Map ? rawVenue['city'] : null) ??
          (rawVenue is Map ? rawVenue['city_name'] : null) ??
          json['city'] ??
          json['city_name'] ??
          eventObj?['city'] ??
          eventObj?['city_name'],
    );
    final location =
        extractLocation(json['location'], json['location_text']) ??
        extractLocation(json['venue'], null) ??
        extractLocation(eventObj?['location'], eventObj?['location_text']) ??
        extractLocation(eventObj?['venue'], null) ??
        (json['venue'] is String ? json['venue']?.toString() : null) ??
        json['address']?.toString();

    final meetingLink =
        json['meeting_link']?.toString() ??
        json['online_meeting_url']?.toString() ??
        eventObj?['meeting_link']?.toString();

    final circleRaw = json['circle'] ??
        json['circle_name'] ??
        json['circleName'] ??
        eventObj?['circle'] ??
        eventObj?['circle_name'] ??
        eventObj?['circleName'] ??
        (json['basic_details'] is Map
            ? (json['basic_details']['circle'] ??
                json['basic_details']['circle_name'] ??
                json['basic_details']['circleName'])
            : null);

    EventCircleModel? circle;
    if (circleRaw is Map) {
      circle = EventCircleModel.fromJson(Map<String, dynamic>.from(circleRaw));
    } else if (circleRaw is String && circleRaw.trim().isNotEmpty) {
      circle = EventCircleModel(
        id: (json['circle_id'] ?? eventObj?['circle_id'] ?? '').toString(),
        name: circleRaw.trim(),
      );
    } else if (json['circle_name'] != null || eventObj?['circle_name'] != null) {
      circle = EventCircleModel(
        id: (json['circle_id'] ?? eventObj?['circle_id'] ?? '').toString(),
        name: (json['circle_name'] ?? eventObj?['circle_name'] ?? '').toString(),
      );
    }

    final circleId = json['circle_id']?.toString() ??
        eventObj?['circle_id']?.toString() ??
        circle?.id ??
        (json['basic_details'] is Map &&
                json['basic_details']['circle_id'] != null
            ? json['basic_details']['circle_id']?.toString()
            : null);

    final circleIds = (json['circle_ids'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        (eventObj?['circle_ids'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        (circleId != null && circleId.isNotEmpty ? [circleId] : <String>[]);

    final circlesListRaw = (json['circles'] as List<dynamic>?) ??
        (eventObj?['circles'] as List<dynamic>?);
    final List<EventCircleModel> circles = [];
    if (circlesListRaw != null) {
      for (final item in circlesListRaw) {
        if (item is Map) {
          circles.add(
            EventCircleModel.fromJson(Map<String, dynamic>.from(item)),
          );
        } else if (item is String && item.trim().isNotEmpty) {
          circles.add(EventCircleModel(id: '', name: item.trim()));
        }
      }
    }
    if (circle != null &&
        !circles.any((c) =>
            c.name.trim().toLowerCase() == circle!.name.trim().toLowerCase())) {
      circles.insert(0, circle);
    }
    if (circle == null && circles.isNotEmpty) {
      circle = circles.first;
    }

    final groupStatus =
        json['group_status']?.toString() ??
        eventObj?['group_status']?.toString() ??
        defaultGroup;

    final pricingRaw = json['pricing'] is Map<String, dynamic>
        ? json['pricing'] as Map<String, dynamic>
        : (eventObj?['pricing'] is Map<String, dynamic>
              ? eventObj!['pricing'] as Map<String, dynamic>
              : null);

    final ticketPriceRaw =
        pricingRaw?['applicable_price'] ??
        pricingRaw?['guest_price'] ??
        pricingRaw?['member_price'] ??
        json['ticket_price'] ??
        json['price'] ??
        json['amount'] ??
        json['fee'] ??
        json['event_fee'] ??
        json['meeting_fee'] ??
        eventObj?['ticket_price'] ??
        eventObj?['price'] ??
        eventObj?['amount'] ??
        eventObj?['fee'] ??
        eventObj?['event_fee'] ??
        eventObj?['meeting_fee'];
    final ticketPrice = ticketPriceRaw?.toString();

    final isPaidRaw =
        json['is_paid'] ??
        json['paid'] ??
        json['requires_payment'] ??
        json['is_payment_required'] ??
        eventObj?['is_paid'] ?? 
        eventObj?['paid'] ??
        eventObj?['requires_payment'];

    double? parsedPrice;
    if (ticketPrice != null && ticketPrice.trim().isNotEmpty) {
      final clean = ticketPrice.replaceAll(RegExp(r'[^0-9.]'), '');
      parsedPrice = double.tryParse(clean);
    }

    final isPaid =
        (pricingRaw != null && pricingRaw['is_free'] == false) ||
        (parsedPrice != null && parsedPrice > 0) ||
        isPaidRaw == true ||
        isPaidRaw == 1 ||
        isPaidRaw == '1' ||
        isPaidRaw == 'true' ||
        eventObj?['is_paid'] == true ||
        eventObj?['is_paid'] == 1 ||
        eventObj?['is_paid'] == '1' ||
        eventObj?['is_paid'] == 'true';

    final currency =
        json['currency']?.toString() ??
        eventObj?['currency']?.toString() ??
        'INR';
    final visitorRegistrationEnabled =
        json['visitor_registration_enabled'] != false;
    final allowFreePeersRaw =
        json['allow_free_peers'] ??
        json['is_open_for_free_peers'] ??
        eventObj?['allow_free_peers'] ??
        eventObj?['is_open_for_free_peers'];
    final bool allowFreePeers = allowFreePeersRaw != null
        ? (allowFreePeersRaw == true ||
              allowFreePeersRaw == 1 ||
              allowFreePeersRaw == '1' ||
              allowFreePeersRaw == 'true')
        : true;

    final userRegistrationJson =
        json['user_registration'] ??
        json['registration'] ??
        json['my_registration'];
    final userRegistration = userRegistrationJson is Map<String, dynamic>
        ? UserRegistrationInfo.fromJson(userRegistrationJson)
        : null;

    // --- Display date/time formatted consistently with AppDateFormatter everywhere ---
    final formattedTime = AppDateFormatter.formatTimeRange(startAt, endAt);
    final formattedDate = startAt != null
        ? AppDateFormatter.format(startAt)
        : null;

    final displayTime = formattedTime.isNotEmpty
        ? formattedTime
        : (json['display_time']?.toString() ??
              eventObj?['display_time']?.toString() ??
              (formattedStartAt != null && formattedStartAt.isNotEmpty
                  ? formattedStartAt
                  : null));

    final displayDate =
        formattedDate ??
        (json['display_date']?.toString() ??
            eventObj?['display_date']?.toString());

    // --- What you'll gain ---
    final whatYoullGainRaw =
        (json['what_youll_gain'] as List<dynamic>?) ??
        (eventObj?['what_youll_gain'] as List<dynamic>?) ??
        <dynamic>[];
    final whatYoullGain = whatYoullGainRaw.whereType<String>().toList();

    // --- Agenda ---
    final agendaRaw =
        (json['agenda'] as List<dynamic>?) ??
        (eventObj?['agenda'] as List<dynamic>?) ??
        <dynamic>[];
    final agendaItems = agendaRaw
        .whereType<Map<String, dynamic>>()
        .map(
          (a) => <String, String>{
            'time': a['time']?.toString() ?? '',
            'title': a['title']?.toString() ?? '',
          },
        )
        .toList();

    // --- Speakers ---
    final speakersRaw =
        (json['speakers'] as List<dynamic>?) ??
        (eventObj?['speakers'] as List<dynamic>?) ??
        <dynamic>[];
    final speakersData = speakersRaw
        .whereType<Map<String, dynamic>>()
        .map(
          (s) => <String, String>{
            'name': s['name']?.toString() ?? '',
            'designation': s['designation']?.toString() ?? '',
            'company': s['company']?.toString() ?? '',
            'photo_url': s['photo_url']?.toString() ?? '',
            'initials': s['initials']?.toString() ?? '',
          },
        )
        .toList();

    // --- Organizer ---
    final organizerJson = json['organizer'] is Map<String, dynamic>
        ? json['organizer'] as Map<String, dynamic>
        : (eventObj?['organizer'] is Map<String, dynamic>
              ? eventObj!['organizer'] as Map<String, dynamic>
              : null);
    final organizerName = organizerJson != null
        ? organizerJson['name']?.toString()
        : null;

    // --- Unified Action Button & User Context ---
    EventActionButtonModel? actionButton;
    if (json['action_button'] is Map<String, dynamic>) {
      actionButton = EventActionButtonModel.fromJson(
        json['action_button'] as Map<String, dynamic>,
      );
    } else if (eventObj?['action_button'] is Map<String, dynamic>) {
      actionButton = EventActionButtonModel.fromJson(
        eventObj!['action_button'] as Map<String, dynamic>,
      );
    }

    EventUserContextModel? userContext;
    if (json['user_context'] is Map<String, dynamic>) {
      userContext = EventUserContextModel.fromJson(
        json['user_context'] as Map<String, dynamic>,
      );
    } else if (eventObj?['user_context'] is Map<String, dynamic>) {
      userContext = EventUserContextModel.fromJson(
        eventObj!['user_context'] as Map<String, dynamic>,
      );
    }

    EventPricingModel? pricing;
    if (json['pricing'] is Map<String, dynamic>) {
      pricing = EventPricingModel.fromJson(
        json['pricing'] as Map<String, dynamic>,
      );
    } else if (eventObj?['pricing'] is Map<String, dynamic>) {
      pricing = EventPricingModel.fromJson(
        eventObj!['pricing'] as Map<String, dynamic>,
      );
    }

    return EventModel(
      eventId: eventId,
      occurrenceId: occurrenceId,
      title: title,
      description: description,
      eventType: eventType,
      eventCategory: eventCategory,
      mode: mode,
      startAt: startAt,
      endAt: endAt,
      formattedStartAt: formattedStartAt,
      recurrence: recurrence,
      status: status,
      registeredCount: registeredCount,
      checkedInCount: checkedInCount,
      imageUrl: imageUrl,
      location: location,
      venueName: venueName,
      cityName: cityName,
      meetingLink: meetingLink,
      circleId: circleId,
      circleIds: circleIds,
      circles: circles,
      circle: circle,
      groupStatus: groupStatus,
      isPaid: isPaid,
      ticketPrice: ticketPrice,
      currency: currency,
      visitorRegistrationEnabled: visitorRegistrationEnabled,
      allowFreePeers: allowFreePeers,
      userRegistration: userRegistration,
      displayDate: displayDate,
      displayTime: displayTime,
      whatYoullGain: whatYoullGain,
      agendaItems: agendaItems,
      speakers: speakersData,
      organizerName: organizerName,
      actionButton: actionButton,
      userContext: userContext,
      pricing: pricing,
    );
  }
}

class EventActionButtonModel extends EventActionButton {
  const EventActionButtonModel({
    required super.actionType,
    required super.label,
    super.isEnabled = true,
    super.helperText,
  });

  factory EventActionButtonModel.fromJson(Map<String, dynamic> json) {
    return EventActionButtonModel(
      actionType: (json['action_type'] ?? '').toString().toUpperCase().trim(),
      label: (json['label'] ?? '').toString(),
      isEnabled: json['is_enabled'] != false,
      helperText: json['helper_text']?.toString(),
    );
  }
}

class EventUserContextModel extends EventUserContext {
  const EventUserContextModel({
    super.membershipType = 'GUEST',
    super.status = '',
    super.isAttending = false,
    super.isPaymentCompleted = false,
    super.ticket,
  });

  factory EventUserContextModel.fromJson(Map<String, dynamic> json) {
    EventTicketInfo? ticket;
    if (json['ticket'] is Map<String, dynamic>) {
      ticket = EventTicketInfoModel.fromJson(
        json['ticket'] as Map<String, dynamic>,
      );
    }
    return EventUserContextModel(
      membershipType: (json['membership_type'] ?? 'GUEST')
          .toString()
          .toUpperCase()
          .trim(),
      status: (json['status'] ?? '').toString().toUpperCase().trim(),
      isAttending: json['is_attending'] == true || json['is_attending'] == 1,
      isPaymentCompleted:
          json['is_payment_completed'] == true ||
          json['is_payment_completed'] == 1,
      ticket: ticket,
    );
  }
}

class EventTicketInfoModel extends EventTicketInfo {
  const EventTicketInfoModel({
    required super.ticketId,
    required super.qrCodeData,
    super.qrImageUrl = '',
  });

  factory EventTicketInfoModel.fromJson(Map<String, dynamic> json) {
    return EventTicketInfoModel(
      ticketId: (json['ticket_id'] ?? json['id'] ?? '').toString(),
      qrCodeData: (json['qr_code_data'] ?? json['qr_data'] ?? '').toString(),
      qrImageUrl: (json['qr_image_url'] ?? json['qr_url'] ?? '').toString(),
    );
  }
}

class EventPricingModel extends EventPricing {
  const EventPricingModel({
    super.isFree = true,
    super.memberPrice = 0,
    super.guestPrice = 0,
    super.applicablePrice = 0,
    super.currency = 'INR',
  });

  factory EventPricingModel.fromJson(Map<String, dynamic> json) {
    return EventPricingModel(
      isFree: json['is_free'] == true ||
          json['is_free'] == 1 ||
          json['is_free'] == '1' ||
          json['is_free'] == 'true',
      memberPrice: num.tryParse(json['member_price']?.toString() ?? '0') ?? 0,
      guestPrice: num.tryParse(json['guest_price']?.toString() ?? '0') ?? 0,
      applicablePrice:
          num.tryParse(json['applicable_price']?.toString() ?? '0') ?? 0,
      currency: (json['currency'] ?? 'INR').toString(),
    );
  }
}
