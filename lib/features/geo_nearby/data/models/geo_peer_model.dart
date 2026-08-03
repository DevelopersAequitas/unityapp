import 'package:unity/features/geo_nearby/domain/entities/geo_peer.dart';

class GeoPeerModel extends GeoPeer {
  const GeoPeerModel({
    required super.id,
    required super.displayName,
    super.firstName,
    super.lastName,
    super.companyName,
    super.designation,
    super.profilePhotoUrl,
    required super.latitude,
    required super.longitude,
    required super.distanceKm,
    super.lastSeenAt,
    super.connectionStatus,
    super.canSendConnectionRequest,
    super.lifeImpactedCount,
    super.city,
    super.category,
    super.level4Category,
  });

  factory GeoPeerModel.fromJson(Map<String, dynamic> json) {
    final location = json['location'] as Map<String, dynamic>?;
    
    // Parse level 4 category if available
    String? parsedCategory;
    final directL4 = json['level4_category'] ?? json['level4Category'] ?? json['level4'];
    if (directL4 != null && directL4.toString().trim().isNotEmpty) {
      if (directL4 is Map) {
        parsedCategory = directL4['name']?.toString()?.trim();
      } else {
        parsedCategory = directL4.toString().trim();
      }
    }
    if (parsedCategory == null || parsedCategory.isEmpty) {
      final cats = json['categories'];
      if (cats is List && cats.isNotEmpty) {
        final cat = cats.first;
        if (cat is Map) {
          final l4 = cat['level4_category'] ?? cat['level4'];
          if (l4 is Map && l4['name'] != null) {
            parsedCategory = l4['name'].toString().trim();
          } else if (l4 != null) {
            parsedCategory = l4.toString().trim();
          } else if (cat['level3_category']?['name'] != null) {
            parsedCategory = cat['level3_category']['name'].toString().trim();
          } else if (cat['level2_category']?['name'] != null) {
            parsedCategory = cat['level2_category']['name'].toString().trim();
          } else if (cat['level1_category']?['name'] != null) {
            parsedCategory = cat['level1_category']['name'].toString().trim();
          }
        }
      }
    }
    if (parsedCategory == null || parsedCategory.isEmpty) {
      final rawCat = json['category']?.toString() ?? json['business_type']?.toString();
      if (rawCat != null && rawCat.trim().isNotEmpty) {
        final str = rawCat.trim();
        if (str.contains('>')) {
          final parts = str.split('>').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
          parsedCategory = parts.length >= 4 ? parts[3] : parts.last;
        } else {
          parsedCategory = str;
        }
      }
    }

    final company = json['business_name']?.toString() ??
        json['business']?.toString() ??
        json['company_name']?.toString() ??
        json['company']?.toString();

    return GeoPeerModel(
      id: json['id']?.toString() ?? '',
      displayName: json['display_name']?.toString() ?? json['name']?.toString() ?? '',
      firstName: json['first_name']?.toString(),
      lastName: json['last_name']?.toString(),
      companyName: company,
      designation: json['designation']?.toString(),
      profilePhotoUrl: json['profile_photo_url']?.toString() ?? json['profile_photo']?.toString() ?? json['avatar']?.toString(),
      latitude: (location?['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (location?['longitude'] as num?)?.toDouble() ?? 0.0,
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 0.0,
      lastSeenAt: json['last_seen_at']?.toString(),
      connectionStatus: json['connection_status']?.toString(),
      canSendConnectionRequest: json['can_send_connection_request'] as bool? ?? false,
      lifeImpactedCount: json['life_impact_count'] != null
          ? (int.tryParse(json['life_impact_count'].toString()) ?? 0)
          : (json['life_impacted_count'] != null
              ? (int.tryParse(json['life_impacted_count'].toString()) ?? 0)
              : (json['total_life_impact'] != null
                  ? (int.tryParse(json['total_life_impact'].toString()) ?? 0)
                  : null)),
      city: json['city'] is Map && json['city']?['name'] != null
          ? json['city']['name']?.toString()
          : json['city_name']?.toString() ?? json['city']?.toString(),
      category: parsedCategory,
      level4Category: json['level4_category']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'display_name': displayName,
      'first_name': firstName,
      'last_name': lastName,
      'company_name': companyName,
      'designation': designation,
      'profile_photo_url': profilePhotoUrl,
      'location': {
        'latitude': latitude,
        'longitude': longitude,
      },
      'distance_km': distanceKm,
      'last_seen_at': lastSeenAt,
      'connection_status': connectionStatus,
      'can_send_connection_request': canSendConnectionRequest,
      'life_impacted_count': lifeImpactedCount,
      'city': city,
      'category': category,
      'level4_category': level4Category,
    };
  }
}

