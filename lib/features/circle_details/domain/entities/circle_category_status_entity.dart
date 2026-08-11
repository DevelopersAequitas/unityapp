import 'package:equatable/equatable.dart';

class ClosedCategoryOccupantEntity extends Equatable {
  final String userId;
  final String userName;
  final String companyName;

  const ClosedCategoryOccupantEntity({
    required this.userId,
    required this.userName,
    required this.companyName,
  });

  factory ClosedCategoryOccupantEntity.fromJson(Map<String, dynamic> json) {
    String rawName = (json['user_name'] ?? json['full_name'] ?? json['name'] ?? '').toString().trim();
    return ClosedCategoryOccupantEntity(
      userId: (json['user_id'] ?? json['id'] ?? '').toString(),
      userName: rawName,
      companyName: (json['company_name'] ?? json['company'] ?? '').toString().trim(),
    );
  }

  @override
  List<Object?> get props => [userId, userName, companyName];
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
  final ClosedCategoryOccupantEntity? occupiedBy;

  const ClosedCategoryEntity({
    required this.id,
    required this.name,
    required this.level,
    required this.isClosed,
    this.parentLevel3,
    this.parentLevel2,
    this.occupiedBy,
  });

  factory ClosedCategoryEntity.fromJson(Map<String, dynamic> json) {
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
      occupiedBy: json['occupied_by'] is Map<String, dynamic>
          ? ClosedCategoryOccupantEntity.fromJson(json['occupied_by'])
          : null,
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
        occupiedBy,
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
