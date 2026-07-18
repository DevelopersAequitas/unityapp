import 'package:unity/features/impact/domain/entities/my_impacts_response.dart';
import 'submitted_impact_model.dart';

class MyImpactsResponseModel extends MyImpactsResponse {
  const MyImpactsResponseModel({
    required super.items,
    required super.totalLifeImpacted,
    required super.pagination,
  });

  factory MyImpactsResponseModel.fromJson(Map<String, dynamic> json) {
    final total = (json['total_life_impacted'] is num)
        ? (json['total_life_impacted'] as num).toInt()
        : int.tryParse(json['total_life_impacted']?.toString() ?? '') ?? 0;

    final itemsRaw = json['items'];
    final List<SubmittedImpactModel> items = (itemsRaw is List)
        ? itemsRaw
            .whereType<Map<String, dynamic>>()
            .map((item) => SubmittedImpactModel.fromJson(item))
            .toList()
        : const <SubmittedImpactModel>[];

    final pagination = json['pagination'] is Map<String, dynamic>
        ? (json['pagination'] as Map<String, dynamic>)
        : const <String, dynamic>{};

    return MyImpactsResponseModel(
      items: items,
      totalLifeImpacted: total,
      pagination: pagination,
    );
  }
}
