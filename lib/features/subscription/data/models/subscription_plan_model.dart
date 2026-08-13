import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';

class SubscriptionPlanModel extends SubscriptionPlan {
  const SubscriptionPlanModel({
    required super.code,
    required super.name,
    required super.price,
    required super.description,
  });

  factory SubscriptionPlanModel.fromJson(Map<String, dynamic> json) {
    final code = (json['id'] ?? json['slug'] ?? json['plan_code'] ?? '').toString();
    final name = (json['name'] ?? '').toString();
    final priceVal = json['total_amount'] ?? json['price'] ?? 0;
    final price = (priceVal is num)
        ? priceVal.toDouble()
        : double.tryParse(priceVal.toString()) ?? 0.0;
    final description = (json['description'] ?? json['name'] ?? '').toString();

    return SubscriptionPlanModel(
      code: code,
      name: name,
      price: price,
      description: description,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'plan_code': code,
      'name': name,
      'price': price,
      'description': description,
    };
  }
}
