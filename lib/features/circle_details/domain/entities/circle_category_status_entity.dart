import 'package:equatable/equatable.dart';

class ClosedCategoryOccupantEntity extends Equatable {
  final String userId;
  final String userName;
  final String companyName;
  final String? profilePhotoUrl;
  final String? designation;
  final String? city;
  final String? country;
  final String? businessSubCategory;

  const ClosedCategoryOccupantEntity({
    required this.userId,
    required this.userName,
    required this.companyName,
    this.profilePhotoUrl,
    this.designation,
    this.city,
    this.country,
    this.businessSubCategory,
  });

  factory ClosedCategoryOccupantEntity.fromJson(Map<String, dynamic> json) {
    String rawName = (json['user_name'] ??
            json['full_name'] ??
            json['name'] ??
            json['display_name'] ??
            json['member_name'] ??
            '')
        .toString()
        .trim();

    String rawCompany = (json['company_name'] ??
            json['company'] ??
            json['business_name'] ??
            json['business'] ??
            '')
        .toString()
        .trim();

    String rawAvatar = (json['profile_photo_url'] ??
            json['profile_photo'] ??
            json['profile_image'] ??
            json['avatar'] ??
            json['image'] ??
            '')
        .toString()
        .trim();

    String rawDesignation = (json['designation'] ??
            json['position'] ??
            json['job_title'] ??
            json['role'] ??
            '')
        .toString()
        .trim();

    String? rawCity;
    if (json['city'] is Map) {
      rawCity = json['city']['name']?.toString();
    } else if (json['city'] != null) {
      rawCity = json['city'].toString();
    } else if (json['city_name'] != null) {
      rawCity = json['city_name'].toString();
    }

    String? rawCountry;
    if (json['country'] is Map) {
      rawCountry = json['country']['name']?.toString() ??
          json['country']['code']?.toString();
    } else if (json['country'] != null) {
      rawCountry = json['country'].toString();
    } else if (json['country_name'] != null) {
      rawCountry = json['country_name'].toString();
    } else if (json['country_code'] != null) {
      rawCountry = json['country_code'].toString();
    }

    String? rawCategory;
    final catVal = json['business_sub_category'] ??
        json['businessSubCategory'] ??
        json['level4_category'] ??
        json['level4Category'] ??
        json['category'] ??
        json['business_type'] ??
        json['businessType'];
    if (catVal is Map) {
      rawCategory =
          catVal['name']?.toString() ?? catVal['category_name']?.toString();
    } else if (catVal != null) {
      rawCategory = catVal.toString();
    }

    return ClosedCategoryOccupantEntity(
      userId: (json['user_id'] ??
              json['id'] ??
              json['member_id'] ??
              json['userId'] ??
              '')
          .toString(),
      userName: rawName,
      companyName: rawCompany,
      profilePhotoUrl: rawAvatar.isNotEmpty ? rawAvatar : null,
      designation: rawDesignation.isNotEmpty ? rawDesignation : null,
      city: (rawCity != null && rawCity.trim().isNotEmpty) ? rawCity.trim() : null,
      country: (rawCountry != null && rawCountry.trim().isNotEmpty)
          ? rawCountry.trim()
          : null,
      businessSubCategory:
          (rawCategory != null && rawCategory.trim().isNotEmpty)
              ? rawCategory.trim()
              : null,
    );
  }

  @override
  List<Object?> get props => [
        userId,
        userName,
        companyName,
        profilePhotoUrl,
        designation,
        city,
        country,
        businessSubCategory,
      ];
}

class ClosedCategoryParentEntity extends Equatable {
  final int id;
  final String name;

  const ClosedCategoryParentEntity({
    required this.id,
    required this.name,
  });

  factory ClosedCategoryParentEntity.fromJson(Map<String, dynamic> json) {
    return ClosedCategoryParentEntity(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      name: (json['name'] ?? '').toString(),
    );
  }

  @override
  List<Object?> get props => [id, name];
}

class ClosedCategoryEntity extends Equatable {
  final int id;
  final String name;
  final int level;
  final bool isClosed;
  final ClosedCategoryParentEntity? parentLevel3;
  final ClosedCategoryParentEntity? parentLevel2;
  final List<ClosedCategoryOccupantEntity> _occupants;
  final ClosedCategoryOccupantEntity? _occupiedBy;

  const ClosedCategoryEntity({
    required this.id,
    required this.name,
    required this.level,
    required this.isClosed,
    this.parentLevel3,
    this.parentLevel2,
    List<ClosedCategoryOccupantEntity> occupants = const [],
    ClosedCategoryOccupantEntity? occupiedBy,
  })  : _occupants = occupants,
        _occupiedBy = occupiedBy;

  List<ClosedCategoryOccupantEntity> get occupants {
    if (_occupants.isNotEmpty) return _occupants;
    final occ = _occupiedBy;
    if (occ != null) return [occ];
    return const [];
  }

  ClosedCategoryOccupantEntity? get occupiedBy =>
      _occupiedBy ?? (_occupants.isNotEmpty ? _occupants.first : null);

  factory ClosedCategoryEntity.fromJson(Map<String, dynamic> json) {
    List<ClosedCategoryOccupantEntity> parsedOccupants = [];
    final occVal = json['occupied_by'] ??
        json['occupants'] ??
        json['members'] ??
        json['users'] ??
        json['occupied_members'];

    if (occVal is List) {
      for (final item in occVal) {
        if (item is Map<String, dynamic>) {
          parsedOccupants.add(ClosedCategoryOccupantEntity.fromJson(item));
        } else if (item is Map) {
          parsedOccupants.add(
            ClosedCategoryOccupantEntity.fromJson(
              Map<String, dynamic>.from(item),
            ),
          );
        }
      }
    } else if (occVal is Map<String, dynamic>) {
      parsedOccupants.add(ClosedCategoryOccupantEntity.fromJson(occVal));
    } else if (occVal is Map) {
      parsedOccupants.add(
        ClosedCategoryOccupantEntity.fromJson(
          Map<String, dynamic>.from(occVal),
        ),
      );
    }

    return ClosedCategoryEntity(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      name: (json['name'] ?? '').toString(),
      level: json['level'] is int ? json['level'] : int.tryParse(json['level'].toString()) ?? 4,
      isClosed: json['is_closed'] == true,
      parentLevel3: json['parent_level3'] is Map<String, dynamic>
          ? ClosedCategoryParentEntity.fromJson(json['parent_level3'])
          : null,
      parentLevel2: json['parent_level2'] is Map<String, dynamic>
          ? ClosedCategoryParentEntity.fromJson(json['parent_level2'])
          : null,
      occupants: parsedOccupants,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        level,
        isClosed,
        parentLevel3,
        parentLevel2,
        occupants,
      ];
}

class OpenCategoryNodeEntity extends Equatable {
  final int id;
  final String name;
  final int level;
  final bool isClosed;
  final List<OpenCategoryNodeEntity> children;

  const OpenCategoryNodeEntity({
    required this.id,
    required this.name,
    required this.level,
    this.isClosed = false,
    this.children = const [],
  });

  factory OpenCategoryNodeEntity.fromJson(Map<String, dynamic> json) {
    final rawChildren = json['children'] as List<dynamic>? ?? [];
    return OpenCategoryNodeEntity(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      name: (json['name'] ?? '').toString(),
      level: json['level'] is int ? json['level'] : int.tryParse(json['level'].toString()) ?? 2,
      isClosed: json['is_closed'] == true,
      children: rawChildren
          .whereType<Map<String, dynamic>>()
          .map((c) => OpenCategoryNodeEntity.fromJson(c))
          .toList(),
    );
  }

  @override
  List<Object?> get props => [id, name, level, isClosed, children];
}
