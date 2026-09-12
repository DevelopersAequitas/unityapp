import 'package:equatable/equatable.dart';

class SubscriptionPlan extends Equatable {
  final String code; // id or slug
  final String id;
  final String name;
  final String slug;
  final double price;
  final double basePrice;
  final double gstPercent;
  final double gstAmount;
  final double totalAmount;
  final int durationDays;
  final int durationMonths;
  final int? durationYears;
  final String? durationText;
  final bool isFree;
  final int sortOrder;
  final int coins;
  final String description;

  const SubscriptionPlan({
    required this.code,
    required this.id,
    required this.name,
    required this.slug,
    required this.price,
    required this.basePrice,
    required this.gstPercent,
    required this.gstAmount,
    required this.totalAmount,
    required this.durationDays,
    required this.durationMonths,
    this.durationYears,
    this.durationText,
    required this.isFree,
    required this.sortOrder,
    required this.coins,
    required this.description,
  });

  @override
  List<Object?> get props => [
        code,
        id,
        name,
        slug,
        price,
        basePrice,
        gstPercent,
        gstAmount,
        totalAmount,
        durationDays,
        durationMonths,
        durationYears,
        durationText,
        isFree,
        sortOrder,
        coins,
        description,
      ];
}
