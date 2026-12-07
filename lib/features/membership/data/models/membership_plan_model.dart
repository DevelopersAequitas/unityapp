import '../../domain/entities/membership_plan_entity.dart';

class MembershipPlanModel extends MembershipPlanEntity {
  const MembershipPlanModel({
    super.id,
    required super.planCode,
    required super.name,
    required super.price,
    super.monthlyPrice = 0.0,
    super.displayMonthlyPrice = 0.0,
    super.gstPercent = 18.0,
    super.gstAmount = 0.0,
    super.totalAmount = 0.0,
    super.durationMonths,
    super.durationDays = 30,
    super.isFree = false,
    super.isActive = true,
    super.sortOrder = 0,
    super.coins = 0,
    super.currency = 'INR',
    required super.interval,
    super.intervalCount = 1,
    required super.status,
    required super.description,
    required super.tier,
    super.isPopular = false,
    super.features = const [],
  });

  factory MembershipPlanModel.fromJson(Map<String, dynamic> json) {
    final id =
        json['id']?.toString() ??
        json['membership_plan_id']?.toString() ??
        json['plan_id']?.toString() ??
        json['plan_code']?.toString() ??
        json['code']?.toString() ??
        '';
    final code =
        json['plan_code']?.toString() ?? json['code']?.toString() ?? id;
    final name =
        json['name']?.toString() ?? json['plan_name']?.toString() ?? 'Pro Plan';
    final price =
        double.tryParse(
          json['price']?.toString() ?? json['amount']?.toString() ?? '0',
        ) ??
        0.0;

    final monthlyPrice =
        double.tryParse(
          json['monthly_price']?.toString() ??
              json['display_monthly_price']?.toString() ??
              '',
        ) ??
        0.0;

    final displayMonthlyPrice =
        double.tryParse(
          json['display_monthly_price']?.toString() ??
              json['monthly_price']?.toString() ??
              '',
        ) ??
        monthlyPrice;

    final gstPercent =
        double.tryParse(json['gst_percent']?.toString() ?? '18') ?? 18.0;
    final gstAmount =
        double.tryParse(json['gst_amount']?.toString() ?? '0') ?? 0.0;
    final totalAmount =
        double.tryParse(json['total_amount']?.toString() ?? '0') ?? 0.0;

    final durationMonths = json['duration_months'] != null
        ? int.tryParse(json['duration_months'].toString())
        : null;

    final durationDays =
        int.tryParse(json['duration_days']?.toString() ?? '30') ?? 30;
    final isFree =
        json['is_free'] == true ||
        json['is_free'] == 1 ||
        json['is_free'] == 'true';
    final isActive =
        json['is_active'] != false &&
        json['is_active'] != 0 &&
        json['is_active'] != 'false';
    final sortOrder = int.tryParse(json['sort_order']?.toString() ?? '0') ?? 0;
    final coins = int.tryParse(json['coins']?.toString() ?? '0') ?? 0;

    final currency =
        json['currency']?.toString() ??
        json['currency_code']?.toString() ??
        'INR';
    final interval =
        json['interval']?.toString() ?? json['period']?.toString() ?? 'months';
    final intervalCount =
        int.tryParse(
          json['interval_count']?.toString() ??
              json['interval_unit']?.toString() ??
              (durationMonths?.toString() ?? '1'),
        ) ??
        1;
    final status =
        json['status']?.toString() ?? (isActive ? 'active' : 'inactive');
    final description = json['description']?.toString() ?? '';

    String tier = json['tier']?.toString() ?? '';
    if (tier.isEmpty) {
      if (description.isNotEmpty) {
        tier = description.contains('(')
            ? description.split('(').first.trim()
            : description.trim();
      } else {
        if (code == '012' || durationMonths == 1) tier = 'Starter';
        if (code == '013' || durationMonths == 12) tier = 'Builder';
        if (code == '014' || durationMonths == 24) tier = 'Leader';
        if (durationMonths == 6) tier = 'Growth';
      }
    }

    final isPopular =
        json['is_popular'] == true ||
        json['popular'] == true ||
        description.toLowerCase().contains('popul') ||
        code == '013' ||
        name.toLowerCase().contains('1-year') ||
        name.toLowerCase().contains('1 year') ||
        durationMonths == 12;

    List<String> features = [];
    if (json['features'] is List) {
      features = (json['features'] as List).map((e) => e.toString()).toList();
    }

    return MembershipPlanModel(
      id: id.isNotEmpty ? id : code,
      planCode: code.isNotEmpty ? code : id,
      name: name,
      price: price,
      monthlyPrice: monthlyPrice,
      displayMonthlyPrice: displayMonthlyPrice,
      gstPercent: gstPercent,
      gstAmount: gstAmount,
      totalAmount: totalAmount,
      durationMonths: durationMonths,
      durationDays: durationDays,
      isFree: isFree,
      isActive: isActive,
      sortOrder: sortOrder,
      coins: coins,
      currency: currency,
      interval: interval,
      intervalCount: intervalCount,
      status: status,
      description: description,
      tier: tier,
      isPopular: isPopular,
      features: features,
    );
  }

  static List<MembershipPlanModel> get fallbackPlans => const [
    MembershipPlanModel(
      planCode: '012',
      name: '1-Month Subscription – Unity Peer Only',
      price: 3000,
      monthlyPrice: 95,
      displayMonthlyPrice: 95,
      gstPercent: 18,
      gstAmount: 540,
      totalAmount: 3540,
      durationMonths: 1,
      durationDays: 30,
      currency: 'INR',
      interval: '1',
      intervalCount: 1,
      status: 'active',
      description: 'Starter',
      tier: 'Starter',
      isPopular: false,
      features: [
        'Full Pro membership access',
        'Join circles & discussions',
        'Peer messaging & network',
        'Standard event access',
      ],
    ),
    MembershipPlanModel(
      planCode: '015',
      name: '6 Months Unity Global Peer',
      price: 15000,
      monthlyPrice: 2500,
      displayMonthlyPrice: 2500,
      gstPercent: 18,
      gstAmount: 2700,
      totalAmount: 17700,
      durationMonths: 6,
      durationDays: 180,
      currency: 'INR',
      interval: '6',
      intervalCount: 6,
      status: 'active',
      description: 'Growth',
      tier: 'Growth',
      isPopular: false,
      features: [
        'Full Pro membership access',
        'Direct peer messaging',
        'Global circle seat access',
        'Online & offline event passes',
      ],
    ),
    MembershipPlanModel(
      planCode: '013',
      name: '1-Year Subscription – Unity Peer Only',
      price: 18000,
      monthlyPrice: 1500,
      displayMonthlyPrice: 1500,
      gstPercent: 18,
      gstAmount: 3240,
      totalAmount: 21240,
      durationMonths: 12,
      durationDays: 365,
      currency: 'INR',
      interval: '12',
      intervalCount: 12,
      status: 'active',
      description: 'Builder (Most Popular)',
      tier: 'Builder',
      isPopular: true,
      coins: 95,
      features: [
        'All Pro features included',
        'Maximum annual cost savings',
        'Verified Pro badge on network',
        'Priority circle seat access',
      ],
    ),
  ];

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'plan_code': planCode,
      'name': name,
      'price': price,
      'monthly_price': monthlyPrice,
      'display_monthly_price': displayMonthlyPrice,
      'gst_percent': gstPercent,
      'gst_amount': gstAmount,
      'total_amount': totalAmount,
      'duration_months': durationMonths,
      'duration_days': durationDays,
      'is_free': isFree,
      'is_active': isActive,
      'sort_order': sortOrder,
      'coins': coins,
      'currency': currency,
      'interval': interval,
      'interval_count': intervalCount,
      'status': status,
      'description': description,
      'tier': tier,
      'is_popular': isPopular,
      'features': features,
    };
  }
}
