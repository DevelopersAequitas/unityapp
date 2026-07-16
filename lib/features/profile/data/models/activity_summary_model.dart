import 'package:unity/features/profile/domain/entities/activity_summary_entity.dart';

class ActivitySummaryModel extends ActivitySummaryEntity {
  const ActivitySummaryModel({
    required super.userId,
    required super.fromDate,
    required super.toDate,
    required super.totalActivityCount,
    required super.activities,
  });

  static int _findCount(Map m, List<String> keywords) {
    int? search(Map data) {
      for (var kw in keywords) {
        for (var key in data.keys) {
          if (key.toString().toLowerCase().contains(kw)) {
            final val = data[key];
            if (val is int) return val;
            if (val is String) {
               final parsed = int.tryParse(val);
               if (parsed != null) return parsed;
            }
          }
        }
      }
      for (var val in data.values) {
        if (val is Map) {
          final res = search(val);
          if (res != null) return res;
        } else if (val is List) {
          for (var item in val) {
            if (item is Map) {
               // Check if this map has "key" matching kw and "count"
               final itemKey = item['key']?.toString().toLowerCase() ?? item['label']?.toString().toLowerCase() ?? '';
               for (var kw in keywords) {
                  if (itemKey.contains(kw)) {
                     return int.tryParse(item['count']?.toString() ?? '0') ?? 0;
                  }
               }
               final res = search(item);
               if (res != null) return res;
            }
          }
        }
      }
      return null;
    }
    return search(m) ?? 0;
  }

  factory ActivitySummaryModel.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] is Map<String, dynamic>) 
        ? json['data'] as Map<String, dynamic> 
        : json;

    return ActivitySummaryModel(
      userId: data['user_id']?.toString() ?? '',
      fromDate: data['from_date']?.toString() ?? '',
      toDate: data['to_date']?.toString() ?? '',
      totalActivityCount: _findCount(json, ['total_activity_count', 'total_activities', 'totalActivity']),
      activities: [
        ActivityItemModel(key: 'p2p_meeting', label: 'P2P Meetings', count: _findCount(json, ['p2p', 'meeting'])),
        ActivityItemModel(key: 'referral_passed', label: 'Referrals', count: _findCount(json, ['referral'])),
        ActivityItemModel(key: 'business_deal', label: 'Business Deals', count: _findCount(json, ['deal', 'business_deal'])),
        ActivityItemModel(key: 'testimonial', label: 'Testimonials', count: _findCount(json, ['testimonial'])),
      ],
    );
  }
}

class ActivityItemModel extends ActivityItemEntity {
  const ActivityItemModel({
    required super.key,
    required super.label,
    required super.count,
  });

  factory ActivityItemModel.fromJson(Map<String, dynamic> json) {
    return ActivityItemModel(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      count: int.tryParse(json['count']?.toString() ?? '0') ?? 0,
    );
  }
}
