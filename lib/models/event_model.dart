import 'package:flutter/material.dart';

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
  final int? availableSeats;
  final bool qrCheckinEnabled;
  final bool canRegister;
  final String? canRegisterReason;
  final bool visitorRegistrationEnabled;
  final String? zohoFormUrl;
  final String? visitorRegistrationUrl;
  final bool memberRegistrationEnabled;
  final UserRegistrationInfo? userRegistration;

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
    this.availableSeats,
    required this.qrCheckinEnabled,
    required this.canRegister,
    this.canRegisterReason,
    required this.visitorRegistrationEnabled,
    this.zohoFormUrl,
    this.visitorRegistrationUrl,
    required this.memberRegistrationEnabled,
    this.userRegistration,
  });

  /// Derives a high-quality stock photo from Unsplash if imageUrl is not in API response
  String get resolvedImageUrl {
    final titleLower = title.toLowerCase();
    if (titleLower.contains('meeting') || titleLower.contains('circle') || eventType == 'circle_meeting') {
      return 'https://images.unsplash.com/photo-1531482615713-2afd69097998?w=800'; // Virtual/Circle Catchup
    } else if (titleLower.contains('gala') || titleLower.contains('dinner') || titleLower.contains('celebration')) {
      return 'https://images.unsplash.com/photo-1511578314322-379afb476865?w=800'; // Gala Dinner
    } else if (titleLower.contains('summit') || titleLower.contains('conference') || titleLower.contains('seminar')) {
      return 'https://images.unsplash.com/photo-1475721027785-f74eccf877e2?w=800'; // Product Summit
    } else if (titleLower.contains('tech') || titleLower.contains('hackathon') || titleLower.contains('ai') || titleLower.contains('web3')) {
      return 'https://images.unsplash.com/photo-1504384308090-c894fdcc538d?w=800'; // Hackathon
    }
    return 'https://images.unsplash.com/photo-1540575467063-178a50c2df87?w=800'; // Default Event
  }

  factory EventModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic value) {
      if (value == null) return DateTime.now();
      try {
        return DateTime.parse(value.toString());
      } catch (_) {
        return DateTime.now();
      }
    }

    int? parseInt(dynamic value) {
      if (value == null) return null;
      if (value is int) return value;
      return int.tryParse(value.toString());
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
  });

  factory UserRegistrationInfo.fromJson(Map<String, dynamic> json) {
    return UserRegistrationInfo(
      isRegistered: json['is_registered'] == true || 
                    json['is_registered']?.toString() == '1' ||
                    json['status'] == true ||
                    json['requires_payment'] == true ||
                    json['payment_required'] == true ||
                    json['registration_id'] != null,
      registrationId: json['registration_id']?.toString(),
      status: json['status']?.toString(),
      checkinStatus: json['checkin_status']?.toString(),
      paymentGateway: json['payment_gateway']?.toString(),
      paymentStatus: json['payment_status']?.toString(),
      razorpayOrderId: json['razorpay_order_id']?.toString(),
      checkoutUrl: json['checkout_url']?.toString() ?? json['payment_url']?.toString(),
      qrCodeUrl: json['qr_code_url']?.toString(),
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
    };
  }
}
