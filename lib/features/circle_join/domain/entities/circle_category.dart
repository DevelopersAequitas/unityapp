class CircleCategoryEntity {
  final int id;
  final String name;
  final String? slug;
  final String? circleKey;
  final int level;
  final List<CircleCategoryEntity> children;

  CircleCategoryEntity({
    required this.id,
    required this.name,
    this.slug,
    this.circleKey,
    required this.level,
    this.children = const [],
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CircleCategoryEntity &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
