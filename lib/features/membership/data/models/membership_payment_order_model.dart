import '../../domain/entities/membership_payment_order_entity.dart';

class MembershipPaymentOrderModel extends MembershipPaymentOrderEntity {
  const MembershipPaymentOrderModel({
    required super.orderId,
    required super.amount,
    required super.currency,
    required super.keyId,
    super.name,
    super.description,
    super.prefillName,
    super.prefillEmail,
    super.prefillContact,
    super.gstNumber,
  });

  factory MembershipPaymentOrderModel.fromJson(
    Map<String, dynamic> json, {
    String? gstNumber,
  }) {
    final data = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;

    final orderId =
        (data['order_id'] ?? data['id'] ?? data['razorpay_order_id'] ?? '')
            .toString();
    final keyId = (data['key_id'] ?? data['key'] ?? data['razorpay_key'] ?? '')
        .toString();
    final amount = num.tryParse(data['amount']?.toString() ?? '0') ?? 0;
    final currency = (data['currency'] ?? 'INR').toString();
    final name = data['name']?.toString();
    final description = data['description']?.toString();

    String? prefillName;
    String? prefillEmail;
    String? prefillContact;
    if (data['prefill'] is Map) {
      final p = data['prefill'] as Map;
      prefillName = p['name']?.toString();
      prefillEmail = p['email']?.toString();
      prefillContact = p['contact']?.toString() ?? p['phone']?.toString();
    }

    return MembershipPaymentOrderModel(
      orderId: orderId,
      amount: amount,
      currency: currency,
      keyId: keyId,
      name: name,
      description: description,
      prefillName: prefillName,
      prefillEmail: prefillEmail,
      prefillContact: prefillContact,
      gstNumber: gstNumber ?? data['gst_number']?.toString(),
    );
  }
}
