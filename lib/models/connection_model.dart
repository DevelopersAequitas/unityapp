class ConnectionModel {
  final String id;
  final String name;
  final String avatar;
  final String? description;
  final int? mutualConnections;
  final String? position;
  final String? company;

  ConnectionModel({
    required this.id,
    required this.name,
    required this.avatar,
    this.description,
    this.mutualConnections,
    this.position,
    this.company,
  });
}

class ConnectionRequestModel {
  final String id;
  final String name;
  final String avatar;
  final String message;
  final DateTime timestamp;

  ConnectionRequestModel({
    required this.id,
    required this.name,
    required this.avatar,
    required this.message,
    required this.timestamp,
  });
}

class SentRequestModel {
  final String id;
  final String name;
  final String avatar;
  final String status; // "Pending", "Accepted", "Declined"
  final DateTime timestamp;

  SentRequestModel({
    required this.id,
    required this.name,
    required this.avatar,
    required this.status,
    required this.timestamp,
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

  RecommendationModel({
    required this.id,
    required this.name,
    required this.avatar,
    required this.reason,
    this.mutualConnection,
    this.company,
    this.event,
  });
}

