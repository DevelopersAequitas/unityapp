class CircleCategoryEntity {
  final int id;
  final String name;
  final String? slug;
  final String? circleKey;
  final int level;
  final bool isClosed;
  final Map<String, dynamic>? occupiedBy;
  final List<CircleCategoryEntity> children;

  CircleCategoryEntity({
    required this.id,
    required this.name,
    this.slug,
    this.circleKey,
    required this.level,
    this.isClosed = false,
    this.occupiedBy,
    this.children = const [],
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CircleCategoryEntity &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
