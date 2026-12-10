import '../../domain/entities/profile_views_result_entity.dart';
import 'profile_view_item_model.dart';

class ProfileViewsResultModel extends ProfileViewsResultEntity {
  const ProfileViewsResultModel({
    required super.totalViews,
    required super.views,
    super.currentPage = 1,
    super.lastPage = 1,
    super.perPage = 20,
    super.total = 0,
    super.isLocked = false,
  });

  factory ProfileViewsResultModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> root = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : (json['data'] is Map ? Map<String, dynamic>.from(json['data'] as Map) : json);

    final rawViews = root['views'] is List
        ? root['views'] as List
        : (root['items'] is List
            ? root['items'] as List
            : (json['data'] is List ? json['data'] as List : []));

    final viewsList = rawViews
        .whereType<Map>()
        .map((item) => ProfileViewItemModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    final pagination = root['pagination'] is Map ? root['pagination'] as Map : null;

    final curPage = int.tryParse(
          pagination?['current_page']?.toString() ??
              root['current_page']?.toString() ??
              json['current_page']?.toString() ??
              '1',
        ) ??
        1;

    final lastPg = int.tryParse(
          pagination?['last_page']?.toString() ??
              root['last_page']?.toString() ??
              json['last_page']?.toString() ??
              '1',
        ) ??
        1;

    final perPg = int.tryParse(
          pagination?['per_page']?.toString() ??
              root['per_page']?.toString() ??
              json['per_page']?.toString() ??
              '20',
        ) ??
        20;

    final totalCount = int.tryParse(
          pagination?['total']?.toString() ??
              root['total']?.toString() ??
              root['total_views']?.toString() ??
              json['total']?.toString() ??
              viewsList.length.toString(),
        ) ??
        viewsList.length;

    final totalViewsCount = int.tryParse(
          root['total_views']?.toString() ??
              json['total_views']?.toString() ??
              pagination?['total']?.toString() ??
              root['total']?.toString() ??
              viewsList.length.toString(),
        ) ??
        totalCount;

    return ProfileViewsResultModel(
      totalViews: totalViewsCount,
      views: viewsList,
      currentPage: curPage,
      lastPage: lastPg,
      perPage: perPg,
      total: totalCount,
      isLocked: root['is_locked'] == true || json['is_locked'] == true,
    );
  }
}
