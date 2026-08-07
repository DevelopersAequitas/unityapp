
class EventModel {
  final String occurrenceId;
  final String eventId;
  final String title;
  final String? description;
  final String eventType;
  final String? eventCategory;
  final String? mode;
  final EventCircleInfo? circle;
  final DateTime startAt;
  final DateTime endAt;
  final String displayDate;
  final String displayTime;
  final String? locationText;
  final EventLocationInfo? location;
  final String? onlineMeetingUrl;
  final bool isPaid;
  final String ticketPrice;
  final int? registrationLimit;
  final int registeredCount;
  final int checkinCount;
  final int? availableSeats;
  final bool qrCheckinEnabled;
  final bool canRegister;
  final String? canRegisterReason;
  final bool visitorRegistrationEnabled;
  final String? zohoFormUrl;
  final String? visitorRegistrationUrl;
  final bool memberRegistrationEnabled;
  final UserRegistrationInfo? userRegistration;
  
  // Upgraded rich API properties
  final String? bannerUrl;
  final List<EventAgendaItem> agenda;
  final List<EventSpeaker> speakers;
  final List<String> whatYoullGain;
  final EventOrganizer? organizer;

  EventModel({
    required this.occurrenceId,
    required this.eventId,
    required this.title,
    this.description,
    required this.eventType,
    this.eventCategory,
    this.mode,
    this.circle,
    required this.startAt,
    required this.endAt,
    required this.displayDate,
    required this.displayTime,
    this.locationText,
    this.location,
    this.onlineMeetingUrl,
    required this.isPaid,
    required this.ticketPrice,
    this.registrationLimit,
    required this.registeredCount,
    this.checkinCount = 0,
    this.availableSeats,
    required this.qrCheckinEnabled,
    required this.canRegister,
    this.canRegisterReason,
    required this.visitorRegistrationEnabled,
    this.zohoFormUrl,
    this.visitorRegistrationUrl,
    required this.memberRegistrationEnabled,
    this.userRegistration,
    this.bannerUrl,
    this.agenda = const [],
    this.speakers = const [],
    this.whatYoullGain = const [],
    this.organizer,
  });

  String get resolvedImageUrl {
    if (bannerUrl != null && bannerUrl!.trim().isNotEmpty) {
      return bannerUrl!.trim();
    }
    return '';
  }

  bool get hasImage =>
      bannerUrl != null &&
      bannerUrl!.trim().isNotEmpty &&
      bannerUrl!.trim().startsWith('http');

  factory EventModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic value) {
      if (value == null) return DateTime.now();
      if (value is DateTime) return value.toLocal();
      try {
        return DateTime.parse(value.toString()).toLocal();
      } catch (_) {
        return DateTime.now();
      }
    }

    int? parseInt(dynamic value) {
      if (value == null) return null;
      if (value is int) return value;
      return int.tryParse(value.toString());
    }

    // Parse Agenda
    final List<EventAgendaItem> parsedAgenda = [];
    if (json['agenda'] != null && json['agenda'] is List) {
      for (final item in json['agenda']) {
        if (item is Map<String, dynamic>) {
          parsedAgenda.add(EventAgendaItem.fromJson(item));
        }
      }
    }

    // Parse Speakers
    final List<EventSpeaker> parsedSpeakers = [];
    if (json['speakers'] != null && json['speakers'] is List) {
      for (final item in json['speakers']) {
        if (item is Map<String, dynamic>) {
          parsedSpeakers.add(EventSpeaker.fromJson(item));
        }
      }
    }

    // Parse What you'll gain
    final List<String> parsedWhatYoullGain = [];
    if (json['what_youll_gain'] != null && json['what_youll_gain'] is List) {
      for (final item in json['what_youll_gain']) {
        if (item != null) {
          parsedWhatYoullGain.add(item.toString());
        }
      }
    }

    return EventModel(
      occurrenceId: (json['occurrence_id'] ?? '').toString(),
      eventId: (json['event_id'] ?? '').toString(),
      title: (json['title'] ?? 'Event').toString(),
      description: json['description']?.toString(),
      eventType: (json['event_type'] ?? '').toString(),
      eventCategory: json['event_category']?.toString(),
      mode: json['mode']?.toString(),
      circle: json['circle'] != null && json['circle'] is Map<String, dynamic>
          ? EventCircleInfo.fromJson(json['circle'] as Map<String, dynamic>)
          : null,
      startAt: parseDate(json['start_at']),
      endAt: parseDate(json['end_at']),
      displayDate: (json['display_date'] ?? '').toString(),
      displayTime: (json['display_time'] ?? '').toString(),
      locationText: json['location_text']?.toString(),
      location: json['location'] != null && json['location'] is Map<String, dynamic>
          ? EventLocationInfo.fromJson(json['location'] as Map<String, dynamic>)
          : null,
      onlineMeetingUrl: json['online_meeting_url']?.toString(),
      isPaid: json['is_paid'] == true || json['is_paid']?.toString() == '1',
      ticketPrice: (json['ticket_price'] ?? '0.00').toString(),
      registrationLimit: parseInt(json['registration_limit']),
      registeredCount: parseInt(json['registered_count']) ?? 0,
      checkinCount: parseInt(json['checkin_count']) ?? 0,
      availableSeats: parseInt(json['available_seats']),
      qrCheckinEnabled: json['qr_checkin_enabled'] == true,
      canRegister: json['can_register'] == true,
      canRegisterReason: json['can_register_reason']?.toString(),
      visitorRegistrationEnabled: json['visitor_registration_enabled'] == true,
      zohoFormUrl: json['zoho_form_url']?.toString(),
      visitorRegistrationUrl: json['visitor_registration_url']?.toString(),
      memberRegistrationEnabled: json['member_registration_enabled'] == true,
      userRegistration: json['user_registration'] != null && json['user_registration'] is Map<String, dynamic>
          ? UserRegistrationInfo.fromJson(json['user_registration'] as Map<String, dynamic>)
          : null,
      bannerUrl: json['banner_url']?.toString(),
      agenda: parsedAgenda,
      speakers: parsedSpeakers,
      whatYoullGain: parsedWhatYoullGain,
      organizer: json['organizer'] != null && json['organizer'] is Map<String, dynamic>
          ? EventOrganizer.fromJson(json['organizer'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'occurrence_id': occurrenceId,
      'event_id': eventId,
      'title': title,
      'description': description,
      'event_type': eventType,
      'event_category': eventCategory,
      'mode': mode,
      'circle': circle?.toJson(),
      'start_at': startAt.toIso8601String(),
      'end_at': endAt.toIso8601String(),
      'display_date': displayDate,
      'display_time': displayTime,
      'location_text': locationText,
      'location': location?.toJson(),
      'online_meeting_url': onlineMeetingUrl,
      'is_paid': isPaid,
      'ticket_price': ticketPrice,
      'registration_limit': registrationLimit,
      'registered_count': registeredCount,
      'available_seats': availableSeats,
      'qr_checkin_enabled': qrCheckinEnabled,
      'can_register': canRegister,
      'can_register_reason': canRegisterReason,
      'visitor_registration_enabled': visitorRegistrationEnabled,
      'zoho_form_url': zohoFormUrl,
      'visitor_registration_url': visitorRegistrationUrl,
      'member_registration_enabled': memberRegistrationEnabled,
      'user_registration': userRegistration?.toJson(),
      'banner_url': bannerUrl,
      'agenda': agenda.map((e) => e.toJson()).toList(),
      'speakers': speakers.map((e) => e.toJson()).toList(),
      'what_youll_gain': whatYoullGain,
      'organizer': organizer?.toJson(),
    };
  }

  EventModel copyWith({
    String? occurrenceId,
    String? eventId,
    String? title,
    String? description,
    String? eventType,
    String? eventCategory,
    String? mode,
    EventCircleInfo? circle,
    DateTime? startAt,
    DateTime? endAt,
    String? displayDate,
    String? displayTime,
    String? locationText,
    EventLocationInfo? location,
    String? onlineMeetingUrl,
    bool? isPaid,
    String? ticketPrice,
    int? registrationLimit,
    int? registeredCount,
    int? availableSeats,
    bool? qrCheckinEnabled,
    bool? canRegister,
    String? canRegisterReason,
    bool? visitorRegistrationEnabled,
    String? zohoFormUrl,
    String? visitorRegistrationUrl,
    bool? memberRegistrationEnabled,
    UserRegistrationInfo? userRegistration,
    String? bannerUrl,
    List<EventAgendaItem>? agenda,
    List<EventSpeaker>? speakers,
    List<String>? whatYoullGain,
    EventOrganizer? organizer,
  }) {
    return EventModel(
      occurrenceId: occurrenceId ?? this.occurrenceId,
      eventId: eventId ?? this.eventId,
      title: title ?? this.title,
      description: description ?? this.description,
      eventType: eventType ?? this.eventType,
      eventCategory: eventCategory ?? this.eventCategory,
      mode: mode ?? this.mode,
      circle: circle ?? this.circle,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      displayDate: displayDate ?? this.displayDate,
      displayTime: displayTime ?? this.displayTime,
      locationText: locationText ?? this.locationText,
      location: location ?? this.location,
      onlineMeetingUrl: onlineMeetingUrl ?? this.onlineMeetingUrl,
      isPaid: isPaid ?? this.isPaid,
      ticketPrice: ticketPrice ?? this.ticketPrice,
      registrationLimit: registrationLimit ?? this.registrationLimit,
      registeredCount: registeredCount ?? this.registeredCount,
      availableSeats: availableSeats ?? this.availableSeats,
      qrCheckinEnabled: qrCheckinEnabled ?? this.qrCheckinEnabled,
      canRegister: canRegister ?? this.canRegister,
      canRegisterReason: canRegisterReason ?? this.canRegisterReason,
      visitorRegistrationEnabled: visitorRegistrationEnabled ?? this.visitorRegistrationEnabled,
      zohoFormUrl: zohoFormUrl ?? this.zohoFormUrl,
      visitorRegistrationUrl: visitorRegistrationUrl ?? this.visitorRegistrationUrl,
      memberRegistrationEnabled: memberRegistrationEnabled ?? this.memberRegistrationEnabled,
      userRegistration: userRegistration ?? this.userRegistration,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      agenda: agenda ?? this.agenda,
      speakers: speakers ?? this.speakers,
      whatYoullGain: whatYoullGain ?? this.whatYoullGain,
      organizer: organizer ?? this.organizer,
    );
  }
}

class EventCircleInfo {
  final String id;
  final String name;
  final String slug;

  EventCircleInfo({
    required this.id,
    required this.name,
    required this.slug,
  });

  factory EventCircleInfo.fromJson(Map<String, dynamic> json) {
    return EventCircleInfo(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'slug': slug,
    };
  }
}

class EventLocationInfo {
  final String? text;
  final String? venueName;
  final String? addressLine;
  final String? city;
  final String? state;
  final String? googleMapsUrl;

  EventLocationInfo({
    this.text,
    this.venueName,
    this.addressLine,
    this.city,
    this.state,
    this.googleMapsUrl,
  });

  factory EventLocationInfo.fromJson(Map<String, dynamic> json) {
    return EventLocationInfo(
      text: json['text']?.toString(),
      venueName: json['venue_name']?.toString(),
      addressLine: json['address_line']?.toString(),
      city: json['city']?.toString(),
      state: json['state']?.toString(),
      googleMapsUrl: json['google_maps_url']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'venue_name': venueName,
      'address_line': addressLine,
      'city': city,
      'state': state,
      'google_maps_url': googleMapsUrl,
    };
  }
}

class UserRegistrationInfo {
  final bool isRegistered;
  final String? registrationId;
  final String? status;
  final String? checkinStatus;
  final String? paymentGateway;
  final String? paymentStatus;
  final String? razorpayOrderId;
  final String? checkoutUrl;
  final String? qrCodeUrl;
  final String? qrCodeSvg;
  final String? qrToken;

  UserRegistrationInfo({
    required this.isRegistered,
    this.registrationId,
    this.status,
    this.checkinStatus,
    this.paymentGateway,
    this.paymentStatus,
    this.razorpayOrderId,
    this.checkoutUrl,
    this.qrCodeUrl,
    this.qrCodeSvg,
    this.qrToken,
  });

  factory UserRegistrationInfo.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'];
    String? statusStr;
    if (rawStatus is String) {
      statusStr = rawStatus;
    } else if (rawStatus == true) {
      statusStr = 'registered';
    } else if (rawStatus == false) {
      statusStr = 'pending';
    }

    final paymentStatus = json['payment_status']?.toString() ??
        json['zoho_payment_status']?.toString();
    final stLower = statusStr?.toLowerCase() ?? '';
    final pstLower = paymentStatus?.toLowerCase() ?? '';

    final isReg = json['is_registered'] == true ||
        json['is_registered']?.toString() == '1' ||
        stLower == 'registered' ||
        stLower == 'confirmed' ||
        stLower == 'completed' ||
        stLower == 'attended' ||
        pstLower == 'paid' ||
        pstLower == 'completed' ||
        pstLower == 'success';

    final registrationId = json['registration_id']?.toString() ??
        json['id']?.toString() ??
        json['request_id']?.toString();

    final hasRegId = registrationId != null && registrationId.isNotEmpty;

    return UserRegistrationInfo(
      isRegistered: isReg,
      registrationId: registrationId,
      status: statusStr ??
          (isReg
              ? 'registered'
              : (hasRegId
                  ? (pstLower == 'pending' ? 'pending_payment' : 'requested')
                  : null)),
      checkinStatus: json['checkin_status']?.toString(),
      paymentGateway: json['payment_gateway']?.toString(),
      paymentStatus:
          paymentStatus ?? (isReg ? 'paid' : (hasRegId ? 'pending' : null)),
      razorpayOrderId: json['razorpay_order_id']?.toString(),
      checkoutUrl: json['checkout_url']?.toString() ??
          json['payment_url']?.toString() ??
          json['zoho_checkout_url']?.toString() ??
          json['zoho_payment_link_url']?.toString() ??
          json['visitor_registration_form_url']?.toString() ??
          json['form_url']?.toString() ??
          (hasRegId ? json['visitor_registration_url']?.toString() : null) ??
          (hasRegId ? json['zoho_form_url']?.toString() : null) ??
          json['registration_url']?.toString() ??
          json['url']?.toString(),
      qrCodeUrl: json['qr_code_url']?.toString(),
      qrCodeSvg: json['qr_code_svg']?.toString(),
      qrToken: json['qr_token']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'is_registered': isRegistered,
      'registration_id': registrationId,
      'status': status,
      'checkin_status': checkinStatus,
      'payment_gateway': paymentGateway,
      'payment_status': paymentStatus,
      'razorpay_order_id': razorpayOrderId,
      'checkout_url': checkoutUrl,
      'qr_code_url': qrCodeUrl,
      'qr_code_svg': qrCodeSvg,
      'qr_token': qrToken,
    };
  }
}

class EventAgendaItem {
  final String time;
  final String title;

  EventAgendaItem({required this.time, required this.title});

  factory EventAgendaItem.fromJson(Map<String, dynamic> json) {
    return EventAgendaItem(
      time: (json['time'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {'time': time, 'title': title};
  }
}

class EventSpeaker {
  final String name;
  final String? company;
  final String? photoUrl;
  final String? designation;
  final String? initials;

  EventSpeaker({
    required this.name,
    this.company,
    this.photoUrl,
    this.designation,
    this.initials,
  });

  factory EventSpeaker.fromJson(Map<String, dynamic> json) {
    return EventSpeaker(
      name: (json['name'] ?? '').toString(),
      company: json['company']?.toString(),
      photoUrl: json['photo_url']?.toString(),
      designation: json['designation']?.toString(),
      initials: json['initials']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'company': company,
      'photo_url': photoUrl,
      'designation': designation,
      'initials': initials,
    };
  }
}

class EventOrganizer {
  final String name;
  final String? email;
  final String? phone;
  final String? website;

  EventOrganizer({required this.name, this.email, this.phone, this.website});

  factory EventOrganizer.fromJson(Map<String, dynamic> json) {
    return EventOrganizer(
      name: (json['name'] ?? '').toString(),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      website: json['website']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {'name': name, 'email': email, 'phone': phone, 'website': website};
  }
}
