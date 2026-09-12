import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';

class SubscriptionPlanModel extends SubscriptionPlan {
  const SubscriptionPlanModel({
    required super.code,
    required super.id,
    required super.name,
    required super.slug,
    required super.price,
    required super.basePrice,
    required super.gstPercent,
    required super.gstAmount,
    required super.totalAmount,
    required super.durationDays,
    required super.durationMonths,
    super.durationYears,
    super.durationText,
    required super.isFree,
    required super.sortOrder,
    required super.coins,
    required super.description,
  });

  factory SubscriptionPlanModel.fromJson(Map<String, dynamic> json) {
    final idStr = (json['id'] ?? json['plan_id'] ?? '').toString();
    final rawPlanCode = (json['plan_code'] ?? json['code'] ?? json['zoho_plan_code'] ?? '').toString();
    final slugStr = (json['slug'] ?? (rawPlanCode.isNotEmpty ? rawPlanCode : '')).toString();
    final codeStr = rawPlanCode.isNotEmpty
        ? rawPlanCode
        : (slugStr.isNotEmpty ? slugStr : idStr);
    final nameStr = (json['name'] ?? json['plan_name'] ?? '').toString();
    
    final priceVal = json['price'] ?? json['total_amount'] ?? 0;
    final priceNum = (priceVal is num)
        ? priceVal.toDouble()
        : double.tryParse(priceVal.toString()) ?? 0.0;
    
    final baseVal = json['base_price'] ?? priceVal;
    final baseNum = (baseVal is num)
        ? baseVal.toDouble()
        : double.tryParse(baseVal.toString()) ?? 0.0;

    final gstPercentVal = json['gst_percent'] ?? 0;
    final gstPercentNum = (gstPercentVal is num)
        ? gstPercentVal.toDouble()
        : double.tryParse(gstPercentVal.toString()) ?? 0.0;

    final gstAmtVal = json['gst_amount'] ?? 0;
    final gstAmtNum = (gstAmtVal is num)
        ? gstAmtVal.toDouble()
        : double.tryParse(gstAmtVal.toString()) ?? 0.0;

    final totalVal = json['total_amount'] ?? priceVal;
    final totalNum = (totalVal is num)
        ? totalVal.toDouble()
        : double.tryParse(totalVal.toString()) ?? 0.0;

    final nameLower = nameStr.toLowerCase();
    final slugLower = slugStr.toLowerCase();
    final is12Or24Month = nameLower.contains('12 month') ||
        nameLower.contains('12month') ||
        nameLower.contains('24 month') ||
        nameLower.contains('24month') ||
        slugLower.contains('12m') ||
        slugLower.contains('24m');
    final isMonthByName = !is12Or24Month &&
        (nameLower.contains('1 month') ||
            nameLower.contains('1-month') ||
            nameLower.contains('1month') ||
            nameLower.contains('30 day') ||
            nameLower.contains('30day') ||
            slugLower.contains('1m') ||
            slugLower.contains('30d') ||
            slugLower.contains('30_day') ||
            (nameLower.contains('month') &&
                !nameLower.contains('12') &&
                !nameLower.contains('24')));

    final defaultMonths = isMonthByName ? 1 : (is12Or24Month && (nameLower.contains('24') || slugLower.contains('24')) ? 24 : 12);
    final defaultDays = isMonthByName ? 30 : (defaultMonths == 24 ? 730 : 365);

    final durDays = (json['duration_days'] is num)
        ? (json['duration_days'] as num).toInt()
        : int.tryParse(json['duration_days']?.toString() ?? '') ?? defaultDays;

    final durMonths = (json['duration_months'] is num)
        ? (json['duration_months'] as num).toInt()
        : int.tryParse(json['duration_months']?.toString() ?? '') ?? defaultMonths;

    final rawYears = json['duration_years'] ?? json['interval_count'];
    final int? durYears = (rawYears is num)
        ? rawYears.toInt()
        : (int.tryParse(rawYears?.toString() ?? '') ??
            (durMonths >= 12 && durMonths % 12 == 0 ? durMonths ~/ 12 : null));

    final String? durText = (json['duration_text'] ??
            json['validity'] ??
            json['period'] ??
            json['duration'] ??
            (durYears != null && durYears > 0
                ? (durYears == 1 ? '1 Year' : '$durYears Years')
                : (durMonths > 0
                    ? (durMonths == 1 ? '1 Month' : '$durMonths Months')
                    : null)))
        ?.toString();

    final isFreeBool = json['is_free'] == true || json['is_free'] == 1;
    final sortOrd = (json['sort_order'] is num)
        ? (json['sort_order'] as num).toInt()
        : int.tryParse(json['sort_order']?.toString() ?? '') ?? 1;

    final coinsInt = (json['coins'] is num)
        ? (json['coins'] as num).toInt()
        : int.tryParse(json['coins']?.toString() ?? '') ?? 0;

    final descStr = (json['description'] ?? json['name'] ?? '').toString();

    return SubscriptionPlanModel(
      code: codeStr,
      id: idStr,
      name: nameStr,
      slug: slugStr,
      price: priceNum,
      basePrice: baseNum,
      gstPercent: gstPercentNum,
      gstAmount: gstAmtNum,
      totalAmount: totalNum,
      durationDays: durDays,
      durationMonths: durMonths,
      durationYears: durYears,
      durationText: durText,
      isFree: isFreeBool,
      sortOrder: sortOrd,
      coins: coinsInt,
      description: descStr,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'slug': slug,
      'price': price,
      'base_price': basePrice,
      'gst_percent': gstPercent,
      'gst_amount': gstAmount,
      'total_amount': totalAmount,
      'duration_days': durationDays,
      'duration_months': durationMonths,
      'duration_years': durationYears,
      'duration_text': durationText,
      'is_free': isFree,
      'sort_order': sortOrder,
      'coins': coins,
      'description': description,
    };
  }
}
