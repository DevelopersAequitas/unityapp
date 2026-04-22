// User model for requester/invitee
class P2PMeetingUser {
  final String id;
  final String name;
  final String? companyName;
  final String? email;
  final String? city;
  final String? industry;

  P2PMeetingUser({
    required this.id,
    required this.name,
    this.companyName,
    this.email,
    this.city,
    this.industry,
  });

  factory P2PMeetingUser.fromJson(Map<String, dynamic> json) {
    return P2PMeetingUser(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      companyName: json['company_name'],
      email: json['email'],
      city: json['city'],
      industry: json['industry'],
    );
  }
}

// API Response model
class P2PMeetingRequest {
  final String id;
  final String status; // pending, accepted, rejected
  final DateTime scheduledAt;
  final String place;
  final String message;
  final DateTime? respondedAt;
  final DateTime createdAt;
  final P2PMeetingUser requester;
  final P2PMeetingUser invitee;

  P2PMeetingRequest({
    required this.id,
    required this.status,
    required this.scheduledAt,
    required this.place,
    required this.message,
    this.respondedAt,
    required this.createdAt,
    required this.requester,
    required this.invitee,
  });

  factory P2PMeetingRequest.fromJson(Map<String, dynamic> json) {
    return P2PMeetingRequest(
      id: json['id'] ?? '',
      status: json['status'] ?? 'pending',
      scheduledAt: json['scheduled_at'] != null
          ? DateTime.parse(json['scheduled_at'])
          : DateTime.now(),
      place: json['place'] ?? '',
      message: json['message'] ?? '',
      respondedAt: json['responded_at'] != null
          ? DateTime.parse(json['responded_at'])
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      requester: P2PMeetingUser.fromJson(json['requester'] ?? {}),
      invitee: P2PMeetingUser.fromJson(json['invitee'] ?? {}),
    );
  }

  String get formattedDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final meetingDay = DateTime(
      scheduledAt.year,
      scheduledAt.month,
      scheduledAt.day,
    );

    if (meetingDay == today) {
      return 'Today';
    } else if (meetingDay == today.add(const Duration(days: 1))) {
      return 'Tomorrow';
    } else if (meetingDay == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    } else {
      return '${scheduledAt.day}/${scheduledAt.month}/${scheduledAt.year}';
    }
  }

  String get formattedTime {
    return '${scheduledAt.hour.toString().padLeft(2, '0')}:${scheduledAt.minute.toString().padLeft(2, '0')}';
  }
}

// Legacy model for backward compatibility
class P2PMeetingModel {
  final String id;
  final String peerUserId;
  final String peerUserName;
  final String? peerDisplayName;
  final String? peerAvatar;
  final DateTime meetingDate;
  final String meetingPlace;
  final String remarks;
  final DateTime createdAt;
  final bool
  isInitiatedByMe; // true if current user initiated, false if peer initiated

  P2PMeetingModel({
    required this.id,
    required this.peerUserId,
    required this.peerUserName,
    this.peerDisplayName,
    this.peerAvatar,
    required this.meetingDate,
    required this.meetingPlace,
    required this.remarks,
    required this.createdAt,
    required this.isInitiatedByMe,
  });

  String get displayName => peerDisplayName ?? peerUserName;

  String get formattedDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final meetingDay = DateTime(
      meetingDate.year,
      meetingDate.month,
      meetingDate.day,
    );

    if (meetingDay == today) {
      return 'Today';
    } else if (meetingDay == today.add(const Duration(days: 1))) {
      return 'Tomorrow';
    } else if (meetingDay == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    } else {
      return '${meetingDate.day}/${meetingDate.month}/${meetingDate.year}';
    }
  }
}
