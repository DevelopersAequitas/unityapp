import 'package:unity/models/profile_match_model.dart';

class ConnectionModel {
  final String id;
  final String name;
  final String avatar;
  final String? description;
  final int? mutualConnections;
  final String? position;
  final String? company;
  final String? medalRank;
  final ProfileMatchModel? profileMatch;
  final int? lifeImpactedCount;
  final String? category;
  final bool isVerified;

  ConnectionModel({
    required this.id,
    required this.name,
    required this.avatar,
    this.description,
    this.mutualConnections,
    this.position,
    this.company,
    this.medalRank,
    this.profileMatch,
    this.lifeImpactedCount,
    this.category,
    this.isVerified = false,
  });
}

class ConnectionRequestModel {
  final String id;
  final String name;
  final String avatar;
  final String message;
  final DateTime timestamp;
  final String? medalRank;
  final String? company;
  final String? city;
  final String memberId; // ID of the requester
  final ProfileMatchModel? profileMatch;
  final String? designation;
  final String? category;
  final int? lifeImpactedCount;
  final bool isVerified;

  String? get companyName => company;
  String? get cityName => city;
  String? get displayName => name;
  String? get profilePhotoUrl => avatar;

  ConnectionRequestModel({
    required this.id,
    required this.name,
    required this.avatar,
    required this.message,
    required this.timestamp,
    required this.memberId,
    this.medalRank,
    this.company,
    this.city,
    this.profileMatch,
    this.designation,
    this.category,
    this.lifeImpactedCount,
    this.isVerified = false,
  });
}

class SentRequestModel {
  final String id;
  final String name;
  final String avatar;
  final String status; // "Pending", "Accepted", "Declined"
  final DateTime timestamp;
  final String
  memberId; // ID of the member who received the request (addressee)
  final String? companyName; // Company name of the addressee
  final String? medalRank;
  final ProfileMatchModel? profileMatch;

  SentRequestModel({
    required this.id,
    required this.name,
    required this.avatar,
    required this.status,
    required this.timestamp,
    required this.memberId,
    this.companyName,
    this.medalRank,
    this.profileMatch,
  });
}

class RecommendationModel {
  final String id;
  final String name;
  final String avatar;
  final String reason;
  final String? mutualConnection;
  final String? company;
  final String? event;
  final String? medalRank;

  RecommendationModel({
    required this.id,
    required this.name,
    required this.avatar,
    required this.reason,
    this.mutualConnection,
    this.company,
    this.event,
    this.medalRank,
  });
}
