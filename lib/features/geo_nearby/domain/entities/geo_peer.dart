import 'package:equatable/equatable.dart';

class GeoPeer extends Equatable {
  final String id;
  final String displayName;
  final String? firstName;
  final String? lastName;
  final String? companyName;
  final String? designation;
  final String? profilePhotoUrl;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final String? lastSeenAt;
  final String? connectionStatus;
  final bool canSendConnectionRequest;
  final int? lifeImpactedCount;
  final String? city;
  final String? category;
  final String? level4Category;

  const GeoPeer({
    required this.id,
    required this.displayName,
    this.firstName,
    this.lastName,
    this.companyName,
    this.designation,
    this.profilePhotoUrl,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    this.lastSeenAt,
    this.connectionStatus,
    this.canSendConnectionRequest = false,
    this.lifeImpactedCount,
    this.city,
    this.category,
    this.level4Category,
  });

  @override
  List<Object?> get props => [
        id,
        displayName,
        firstName,
        lastName,
        companyName,
        designation,
        profilePhotoUrl,
        latitude,
        longitude,
        distanceKm,
        lastSeenAt,
        connectionStatus,
        canSendConnectionRequest,
        lifeImpactedCount,
        city,
        category,
        level4Category,
      ];
}

