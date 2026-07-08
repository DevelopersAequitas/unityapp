import 'package:equatable/equatable.dart';

class SubscriptionPlan extends Equatable {
  final String code;
  final String name;
  final double price;
  final String description;

  const SubscriptionPlan({
    required this.code,
    required this.name,
    required this.price,
    required this.description,
  });

  @override
  List<Object?> get props => [code, name, price, description];
}
