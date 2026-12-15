import 'package:equatable/equatable.dart';
import 'user_registration_info.dart';

class EventCircleEntity extends Equatable {
  final String id;
  final String name;
  final String? slug;
  final String? stateName;

  const EventCircleEntity({
    required this.id,
    required this.name,
    this.slug,
    this.stateName,
  });

  @override
  List<Object?> get props => [id, name, slug, stateName];
}

class EventEntity extends Equatable {
  final String eventId;
  final String occurrenceId;
  final String title;
  final String description;
  final String eventType;
  final String eventCategory;
  final String mode; // 'in_person' or 'online'
  final DateTime? startAt;
  final DateTime? endAt;
  final String? formattedStartAt;
  final String? recurrence;
  final String status;
  final int registeredCount;
  final int checkedInCount;
  final String? imageUrl;
  final String? location;
  final String? venueName;
  final String? cityName;
  final String? meetingLink;
  final String? circleId;
  final List<String> circleIds;
  final List<EventCircleEntity> circles;
  final EventCircleEntity? circle;
  final String groupStatus; // 'today', 'live', 'upcoming', 'past'
  final bool isPaid;
  final String? ticketPrice;
  final String? currency;
  final bool visitorRegistrationEnabled;
  final UserRegistrationInfo? userRegistration;

  // Rich display data from API
  final String?
  displayDate; // display_date (server-formatted, correct timezone)
  final String?
  displayTime; // display_time (server-formatted, correct timezone)
  final List<String> whatYoullGain; // what_youll_gain
  final List<Map<String, String>> agendaItems; // agenda [{time, title}]
  final List<Map<String, String>>
  speakers; // speakers [{name, designation, company, photo_url}]
  final String? organizerName; // organizer.name

  final EventActionButton? actionButton;
  final EventUserContext? userContext;
  final EventPricing? pricing;

  const EventEntity({
    required this.eventId,
    required this.occurrenceId,
    required this.title,
    this.description = '',
    this.eventType = 'chapter_event',
    this.eventCategory = 'networking',
    this.mode = 'in_person',
    this.startAt,
    this.endAt,
    this.formattedStartAt,
    this.recurrence,
    this.status = 'scheduled',
    this.registeredCount = 0,
    this.checkedInCount = 0,
    this.imageUrl,
    this.location,
    this.venueName,
    this.cityName,
    this.meetingLink,
    this.circleId,
    this.circleIds = const [],
    this.circles = const [],
    this.circle,
    this.groupStatus = 'upcoming',
    this.isPaid = false,
    this.ticketPrice,
    this.currency = 'INR',
    this.visitorRegistrationEnabled = true,
    this.allowFreePeers = true,
    this.userRegistration,
    // Rich display data
    this.displayDate,
    this.displayTime,
    this.whatYoullGain = const [],
    this.agendaItems = const [],
    this.speakers = const [],
    this.organizerName,
    this.actionButton,
    this.userContext,
    this.pricing,
  });

  final bool allowFreePeers;

  bool get hasCircle =>
      (circle != null && circle!.name.trim().isNotEmpty) ||
      (circles.isNotEmpty && circles.any((c) => c.name.trim().isNotEmpty)) ||
      (circleId != null && circleId!.trim().isNotEmpty);

  String? get circleName {
    if (circle != null && circle!.name.trim().isNotEmpty) {
      return circle!.name.trim();
    }
    for (final c in circles) {
      if (c.name.trim().isNotEmpty) return c.name.trim();
    }
    return null;
  }

  String? get circleLabel {
    final name = circleName;
    if (name == null || name.isEmpty) return null;
    final otherCount = circles
        .where((c) =>
            c.name.trim().isNotEmpty &&
            c.name.trim().toLowerCase() != name.toLowerCase())
        .length;
    if (otherCount > 0) {
      return '$name +$otherCount';
    }
    return name;
  }

  bool get isInPerson => mode == 'in_person';
  bool get isOnline => mode == 'online';

  bool get isSpeedNetworking {
    final type = eventType.toLowerCase();
    final cat = eventCategory.toLowerCase();
    final t = title.toLowerCase();
    final m = mode.toLowerCase();
    return type.contains('speed') ||
        cat.contains('speed') ||
        m.contains('speed') ||
        t.contains('speed networking') ||
        t.contains('speed networking') ||
        actionButton?.isSpeedNetworking == true;
  }

  bool get isLive {
    if (isEnded) return false;
    final s = status.toLowerCase().trim();
    if (s == 'live' || s == 'in_progress' || s == 'active' || s == 'started') {
      return true;
    }
    if (groupStatus.toLowerCase() == 'live') return true;

    // Check by actual scheduled start and end time
    if (startAt != null) {
      final now = DateTime.now();
      final effectiveEnd = effectiveEndAt;
      if (!now.isBefore(startAt!) &&
          (effectiveEnd == null || now.isBefore(effectiveEnd))) {
        return true;
      }
    }
    return false;
  }

  bool get isPaidEvent {
    if (pricing != null && !pricing!.isFree) return true;
    if (isPaid) return true;
    if (ticketPrice != null && ticketPrice!.trim().isNotEmpty) {
      final sanitized = ticketPrice!.replaceAll(RegExp(r'[^0-9.]'), '');
      final p = double.tryParse(sanitized);
      if (p != null && p > 0) return true;
    }
    return false;
  }

  DateTime? get effectiveEndAt {
    if (endAt != null) {
      if (startAt == null || endAt!.isAfter(startAt!)) {
        return endAt;
      }
    }
    if (startAt != null) {
      final parsedRangeEnd = _parseEndTimeFromDisplay(startAt!, displayTime);
      if (parsedRangeEnd != null) return parsedRangeEnd;

      if (endAt != null && !endAt!.isBefore(startAt!)) {
        return endAt;
      }

      if (isSpeedNetworking) {
        return startAt!.add(const Duration(minutes: 15));
      }
      return startAt!.add(const Duration(hours: 1));
    }
    return endAt;
  }

  static DateTime? _parseEndTimeFromDisplay(
    DateTime baseDate,
    String? rawTime,
  ) {
    if (rawTime == null || rawTime.trim().isEmpty) return null;
    final parts = rawTime.split(
      RegExp(r'\s*[-–—to]+\s*', caseSensitive: false),
    );
    if (parts.length < 2) return null;
    final endPart = parts.last.trim();
    final match = RegExp(
      r'(\d{1,2}):(\d{2})(?:\s*(AM|PM|am|pm))?',
    ).firstMatch(endPart);
    if (match == null) return null;
    var hour = int.tryParse(match.group(1)!) ?? 0;
    final minute = int.tryParse(match.group(2)!) ?? 0;
    final ampm = match.group(3)?.toUpperCase();
    if (ampm == 'PM' && hour < 12) hour += 12;
    if (ampm == 'AM' && hour == 12) hour = 0;
    var endDt = DateTime(
      baseDate.year,
      baseDate.month,
      baseDate.day,
      hour,
      minute,
    );
    if (endDt.isBefore(baseDate)) {
      endDt = endDt.add(const Duration(days: 1));
    }
    return endDt;
  }

  bool get isEnded {
    if (groupStatus.toLowerCase() == 'past') return true;
    final s = status.toLowerCase().trim();
    if (s == 'completed' ||
        s == 'past' ||
        s == 'ended' ||
        s == 'closed' ||
        s == 'cancelled' ||
        s == 'finished' ||
        s == 'expired') {
      return true;
    }
    if (actionButton?.isClosed == true) return true;

    final now = DateTime.now();
    final effectiveEnd = effectiveEndAt;
    if (effectiveEnd != null && !now.isBefore(effectiveEnd)) {
      return true;
    }

    if (startAt != null) {
      final calendarStart = DateTime(
        startAt!.year,
        startAt!.month,
        startAt!.day,
      );
      final calendarNow = DateTime(now.year, now.month, now.day);
      if (calendarStart.isBefore(calendarNow)) return true;
    }

    return false;
  }

  EventEntity copyWith({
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
    return EventEntity(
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

  @override
  List<Object?> get props => [
    eventId,
    occurrenceId,
    title,
    description,
    eventType,
    eventCategory,
    mode,
    startAt,
    endAt,
    status,
    registeredCount,
    checkedInCount,
    imageUrl,
    location,
    venueName,
    cityName,
    circleId,
    groupStatus,
    isPaid,
    ticketPrice,
    visitorRegistrationEnabled,
    allowFreePeers,
    userRegistration,
    actionButton,
    userContext,
    pricing,
  ];

  get id => null;
}

class EventActionButton extends Equatable {
  final String actionType;
  final String label;
  final bool isEnabled;
  final String? helperText;

  const EventActionButton({
    required this.actionType,
    required this.label,
    this.isEnabled = true,
    this.helperText,
  });

  bool get isAttending => actionType == 'I_AM_ATTENDING';
  bool get isSendRequest => actionType == 'SEND_REQUEST';
  bool get isRequestPending => actionType == 'REQUEST_PENDING';
  bool get isPayNow => actionType == 'PAY_NOW';
  bool get isRegisterAndPay =>
      actionType == 'REGISTER_AND_PAY' || actionType == 'REGISTER_TO_PAY';
  bool get isRegisterToAttend =>
      actionType == 'REGISTER_TO_ATTEND' || actionType == 'REGISTER_ATTEND';
  bool get isViewQr => actionType == 'VIEW_QR';
  bool get isClosed => actionType == 'EVENT_CLOSED';
  bool get isSpeedNetworking {
    final t = actionType.toUpperCase();
    final l = label.toLowerCase();
    return t == 'JOIN_SPEED_NETWORKING' ||
        t == 'SPEED_NETWORKING' ||
        t == 'JOIN_CALL' ||
        t == 'JOIN_SESSION' ||
        t.contains('SPEED_NETWORKING') ||
        l.contains('speed networking') ||
        l.contains('speed networking') ||
        (l.contains('join') && l.contains('collaboration')) ||
        (l.contains('join') && l.contains('networking'));
  }

  @override
  List<Object?> get props => [actionType, label, isEnabled, helperText];
}

class EventUserContext extends Equatable {
  final String membershipType; // 'OWN_CIRCLE', 'GUEST', 'CROSS_CIRCLE'
  final String status; // 'CONFIRMED', 'PENDING', 'APPROVED', etc.
  final bool isAttending;
  final bool isPaymentCompleted;
  final EventTicketInfo? ticket;

  bool get isGuest =>
      membershipType == 'GUEST' ||
      membershipType == 'VISITOR' ||
      membershipType == 'NONE';
  bool get isCrossCircle =>
      membershipType == 'CROSS_CIRCLE' || membershipType == 'OTHER_CIRCLE';
  bool get isOwnCircle => membershipType == 'OWN_CIRCLE';

  const EventUserContext({
    this.membershipType = 'GUEST',
    this.status = '',
    this.isAttending = false,
    this.isPaymentCompleted = false,
    this.ticket,
  });

  @override
  List<Object?> get props => [
    membershipType,
    status,
    isAttending,
    isPaymentCompleted,
    ticket,
  ];
}

class EventTicketInfo extends Equatable {
  final String ticketId;
  final String qrCodeData;
  final String qrImageUrl;

  const EventTicketInfo({
    required this.ticketId,
    required this.qrCodeData,
    this.qrImageUrl = '',
  });

  @override
  List<Object?> get props => [ticketId, qrCodeData, qrImageUrl];
}

class EventPricing extends Equatable {
  final bool isFree;
  final num memberPrice;
  final num guestPrice;
  final num applicablePrice;
  final String currency;

  const EventPricing({
    this.isFree = true,
    this.memberPrice = 0,
    this.guestPrice = 0,
    this.applicablePrice = 0,
    this.currency = 'INR',
  });

  @override
  List<Object?> get props => [
    isFree,
    memberPrice,
    guestPrice,
    applicablePrice,
    currency,
  ];
}
