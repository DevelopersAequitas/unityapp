import 'package:equatable/equatable.dart';

class MembershipPaymentOrderEntity extends Equatable {
  final String orderId;
  final num amount;
  final String currency;
  final String keyId;
  final String? name;
  final String? description;
  final String? prefillName;
  final String? prefillEmail;
  final String? prefillContact;
  final String? gstNumber;

  const MembershipPaymentOrderEntity({
    required this.orderId,
    required this.amount,
    required this.currency,
    required this.keyId,
    this.name,
    this.description,
    this.prefillName,
    this.prefillEmail,
    this.prefillContact,
    this.gstNumber,
  });

  @override
  List<Object?> get props => [
    orderId,
    amount,
    currency,
    keyId,
    name,
    description,
    prefillName,
    prefillEmail,
    prefillContact,
    gstNumber,
  ];
}
