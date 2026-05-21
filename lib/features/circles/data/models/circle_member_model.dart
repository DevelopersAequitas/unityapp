import 'package:unity/features/circle_details/domain/entities/circle_details_entity.dart';

class CircleMemberModel extends CircleMemberEntity {
  const CircleMemberModel({
    required super.id,
    required super.name,
    required super.username,
    required super.avatar,
    super.city,
    super.role,
    super.bio,
    super.designation,
    super.companyName,
    super.category,
    super.lifeImpactedCount,
  });

  factory CircleMemberModel.fromJson(Map<String, dynamic> json) {
    // Check if the data is nested under 'user' key (new API format)
    final userJson = json['user'] as Map<String, dynamic>?;
    final user = userJson ?? json;

    String? categoryName;
    // Aggressively look for categories and build full path
    final categories = user['categories'] ?? json['categories'];
    if (categories is List && categories.isNotEmpty) {
      final List<String> paths = [];
      for (var cat in categories) {
        if (cat is Map) {
          final List<String> segments = [];

          final l1 = cat['level1_category'];
          if (l1 is Map && l1['name'] != null) {
            segments.add(l1['name'].toString());
          }

          final l2 = cat['level2_category'];
          if (l2 is Map && l2['name'] != null) {
            segments.add(l2['name'].toString());
          }

          final l3 = cat['level3_category'];
          if (l3 is Map && l3['name'] != null) {
            segments.add(l3['name'].toString());
          }

          final l4 = cat['level4_category'];
          if (l4 is Map && l4['name'] != null) {
            segments.add(l4['name'].toString());
          }

          if (segments.isNotEmpty) {
            paths.add(segments.join(' > '));
          }
        }
      }
      if (paths.isNotEmpty) {
        categoryName = paths.join(
          '\n',
        ); // Show multiple categories on separate lines if needed
      }
    }

    // Fallback for ID and other fields
    final id = (user['id'] ?? json['id'] ?? '').toString();
    final name = (user['name'] ?? user['display_name'] ?? json['name'] ?? '')
        .toString();
    final avatar =
        (user['profile_photo_url'] ?? user['avatar'] ?? json['avatar'] ?? '')
            .toString();
    final city = (user['city_name'] ?? user['city'] ?? json['city'] ?? '')
        .toString();
    final designation = (user['designation'] ?? json['designation'] ?? '')
        .toString();
    final company = (user['company_name'] ?? json['company_name'] ?? '')
        .toString();

    int? lifeImpactedCount;
    final rawLifeImpacted = user['life_impacted_count'] ?? 
                            user['lifeImpactedCount'] ?? 
                            json['life_impacted_count'] ?? 
                            json['lifeImpactedCount'];
    if (rawLifeImpacted != null) {
      if (rawLifeImpacted is num) {
        lifeImpactedCount = rawLifeImpacted.toInt();
      } else {
        lifeImpactedCount = int.tryParse(rawLifeImpacted.toString());
      }
    }

    return CircleMemberModel(
      id: id,
      name: name,
      username: (user['username'] ?? user['email'] ?? '').toString(),
      avatar: avatar,
      city: city,
      // role: role,
      bio: (user['membership_status'] ?? '').toString(),
      designation: designation,
      companyName: company,
      category: categoryName,
      lifeImpactedCount: lifeImpactedCount,
    );
  }
}
