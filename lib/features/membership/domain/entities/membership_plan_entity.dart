import 'package:equatable/equatable.dart';

class MembershipPlanEntity extends Equatable {
  final String id;
  final String planCode;
  final String name;
  final double price;
  final double monthlyPrice;
  final double displayMonthlyPrice;
  final double gstPercent;
  final double gstAmount;
  final double totalAmount;
  final int? durationMonths;
  final int durationDays;
  final bool isFree;
  final bool isActive;
  final int sortOrder;
  final int coins;
  final String currency;
  final String interval;
  final int intervalCount;
  final String status;
  final String description;
  final String tier;
  final bool isPopular;
  final List<String> features;

  const MembershipPlanEntity({
    String? id,
    required this.planCode,
    required this.name,
    required this.price,
    this.monthlyPrice = 0.0,
    this.displayMonthlyPrice = 0.0,
    this.gstPercent = 18.0,
    this.gstAmount = 0.0,
    this.totalAmount = 0.0,
    this.durationMonths,
    this.durationDays = 30,
    this.isFree = false,
    this.isActive = true,
    this.sortOrder = 0,
    this.coins = 0,
    this.currency = 'INR',
    required this.interval,
    this.intervalCount = 1,
    required this.status,
    required this.description,
    required this.tier,
    this.isPopular = false,
    this.features = const [],
  }) : id = id ?? planCode;

  /// Effective monthly display price (Hostinger-style headline rate)
  double get effectiveMonthlyPrice {
    if (isFree) return 0.0;
    if (monthlyPrice > 0) return monthlyPrice;
    if (displayMonthlyPrice > 0) return displayMonthlyPrice;
    final months = effectiveMonths;
    if (months > 1) return (price / months);
    return price;
  }

  /// Formatted monthly rate string (e.g., "₹2,500" or "₹95" or "Free")
  String get formattedMonthlyPrice {
    if (isFree) return 'Free';
    final p = effectiveMonthlyPrice;
    final intVal = p.round();
    final formatted = intVal.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    return '₹$formatted';
  }

  /// Formatted base price before GST (e.g. "₹15,000")
  String get formattedBasePrice {
    if (isFree) return 'Free';
    final intVal = price.round();
    final formatted = intVal.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    return '₹$formatted';
  }

  /// Formatted GST amount (e.g. "₹2,700")
  String get formattedGstAmount {
    if (isFree) return '₹0';
    final effectiveGst = gstAmount > 0
        ? gstAmount
        : (price * (gstPercent / 100));
    final intVal = effectiveGst.round();
    final formatted = intVal.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    return '₹$formatted';
  }

  /// Formatted total payable price including GST (e.g. "₹17,700")
  String get formattedTotalAmount {
    if (isFree) return 'Free';
    final effectiveTotal = totalAmount > 0
        ? totalAmount
        : (price + (gstAmount > 0 ? gstAmount : (price * (gstPercent / 100))));
    final intVal = effectiveTotal.round();
    final formatted = intVal.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    return '₹$formatted';
  }

  /// Total payable including GST, as a number.
  double get effectiveTotalAmount {
    if (isFree) return 0.0;
    if (totalAmount > 0) return totalAmount;
    return price + (gstAmount > 0 ? gstAmount : (price * (gstPercent / 100)));
  }

  /// Per-month equivalent of the total payable (GST included), e.g. "₹2,950".
  String get formattedMonthlyInclGst {
    if (isFree) return 'Free';
    final months = effectiveMonths < 1 ? 1 : effectiveMonths;
    final v = effectiveTotalAmount / months;
    if (v < 100 && v != v.roundToDouble()) return '₹${v.toStringAsFixed(2)}';
    final intVal = v.round();
    final formatted = intVal.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    return '₹$formatted';
  }

  /// Tenure duration in months (1, 6, 12, etc.)
  int get effectiveMonths {
    if (durationMonths != null && durationMonths! > 0) return durationMonths!;
    if (durationDays > 0) {
      if (durationDays >= 360) return 12;
      if (durationDays >= 170) return 6;
      if (durationDays >= 80) return 3;
      return (durationDays / 30).round().clamp(1, 48);
    }
    final lower = name.toLowerCase();
    if (lower.contains('1-month') ||
        lower.contains('1 month') ||
        planCode == '012')
      return 1;
    if (lower.contains('6-month') ||
        lower.contains('6 month') ||
        lower.contains('6 months'))
      return 6;
    if (lower.contains('2-year') ||
        lower.contains('2 year') ||
        planCode == '014')
      return 24;
    if (lower.contains('year') || planCode == '013') return 12;
    return intervalCount > 1 ? intervalCount : 1;
  }

  String get durationLabel {
    final months = effectiveMonths;
    if (months == 1) return '/ month';
    if (months == 12) return '/ year';
    if (months == 24) return '/ 2 years';
    return '/ $months months';
  }

  String get displayTitle {
    final months = effectiveMonths;
    if (months == 1) return '1 Month';
    if (months == 6) return '6 Months';
    if (months == 12) return '1 Year';
    if (months == 24) return '2 Years';
    return name.trim();
  }

  String get displayTier {
    if (description.isNotEmpty) {
      if (description.contains('(')) {
        return description.split('(').first.trim();
      }
      return description.trim();
    }
    if (tier.isNotEmpty) return tier;
    if (planCode == '012' || effectiveMonths == 1) return 'Starter';
    if (planCode == '013' || effectiveMonths == 12) return 'Builder';
    if (planCode == '014' || effectiveMonths == 24) return 'Leader';
    if (effectiveMonths == 6) return 'Growth';
    return 'Pro';
  }

  String? get badgeLabel {
    if (description.contains('(') && description.contains(')')) {
      final inside = description
          .substring(description.indexOf('(') + 1, description.indexOf(')'))
          .trim();
      if (inside.toLowerCase().contains('popul')) return 'Most Popular';
      if (inside.toLowerCase().contains('value')) return 'Best Value';
      return inside;
    }
    if (isPopular || effectiveMonths == 12 || planCode == '013') {
      return 'Most Popular';
    }
    if (effectiveMonths >= 24 || planCode == '014') return 'Best Value';
    return null;
  }

  List<String> get resolvedFeatures {
    if (features.isNotEmpty) return features;
    final months = effectiveMonths;
    if (months == 1) {
      return const [
        'Full Pro membership access',
        'Join circles & discussions',
        'Peer messaging & network',
        'Standard event access',
      ];
    } else if (months == 6) {
      return const [
        'All 1-Month features included',
        'Priority peer introductions',
        'Global circle seat access',
        'Online & offline event passes',
      ];
    } else if (months == 12) {
      return const [
        'All Growth features included',
        'Maximum annual cost savings',
        'Verified Pro badge on network',
        'Priority circle seat access',
      ];
    }
    return const [
      'Full Pro membership access',
      'Unlimited peer connections',
      'Exclusive circle participation',
      'Online & offline events',
    ];
  }

  @override
  List<Object?> get props => [
    id,
    planCode,
    name,
    price,
    monthlyPrice,
    displayMonthlyPrice,
    gstPercent,
    gstAmount,
    totalAmount,
    durationMonths,
    durationDays,
    isFree,
    isActive,
    sortOrder,
    coins,
    currency,
    interval,
    intervalCount,
    status,
    description,
    tier,
    isPopular,
    features,
  ];
}
