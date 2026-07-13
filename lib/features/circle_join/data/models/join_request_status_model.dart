import 'package:unity/features/circle_join/domain/entities/join_request_status.dart';

class JoinRequestStatusModel extends JoinRequestStatusEntity {
  const JoinRequestStatusModel({
    required super.id,
    required super.status,
    required super.statusLabel,
    super.cdApproval,
    super.idApproval,
    super.payment,
    required super.canPay,
    super.isRejected = false,
    super.rejection,
  });

  factory JoinRequestStatusModel.fromJson(Map<String, dynamic> json) {
    final statusStr = json['status']?.toString() ?? '';
    final statusEnum = JoinRequestStatus.fromString(statusStr);
    
    final isRejected = json['is_rejected'] == true ||
        statusEnum == JoinRequestStatus.rejected;

    return JoinRequestStatusModel(
      id: json['id']?.toString() ?? '',
      status: statusEnum,
      statusLabel: json['status_label']?.toString() ?? 'Pending Approval',
      cdApproval: json['cd_approval'] != null
          ? ApprovalModel.fromJson(json['cd_approval'] as Map<String, dynamic>)
          : null,
      idApproval: json['id_approval'] != null
          ? ApprovalModel.fromJson(json['id_approval'] as Map<String, dynamic>)
          : null,
      payment: json['payment'] != null
          ? PaymentModel.fromJson(json['payment'] as Map<String, dynamic>)
          : null,
      canPay: json['can_pay'] == true,
      isRejected: isRejected,
      rejection: json['rejection'] != null
          ? RejectionModel.fromJson(json['rejection'] as Map<String, dynamic>)
          : null,
    );
  }
}

class ApprovalModel extends ApprovalEntity {
  const ApprovalModel({
    required super.status,
    super.approvedAt,
    super.approvedBy,
  });

  factory ApprovalModel.fromJson(Map<String, dynamic> json) {
    return ApprovalModel(
      status: json['status']?.toString() ?? 'pending',
      approvedAt: json['approved_at']?.toString(),
      approvedBy: json['approved_by'] != null
          ? ApprovalUserModel.fromJson(json['approved_by'] as Map<String, dynamic>)
          : null,
    );
  }
}

class ApprovalUserModel extends ApprovalUserEntity {
  const ApprovalUserModel({
    required super.id,
    required super.name,
  });

  factory ApprovalUserModel.fromJson(Map<String, dynamic> json) {
    return ApprovalUserModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
    );
  }
}

class PaymentModel extends PaymentEntity {
  const PaymentModel({
    required super.required,
    required super.status,
    required super.amount,
    required super.currency,
    super.paymentUrl,
    required super.buttonLabel,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    final requiredVal = json['required'] == true;
    final statusVal = json['status']?.toString() ?? 'unpaid';
    final amountVal = (json['amount'] is num)
        ? (json['amount'] as num).toDouble()
        : double.tryParse(json['amount']?.toString() ?? '') ?? 0.0;
    final currencyVal = json['currency']?.toString() ?? 'INR';
    final paymentUrlVal = json['payment_url']?.toString();
    final buttonLabelVal = json['button_label']?.toString() ?? 'Pay Now';

    return PaymentModel(
      required: requiredVal,
      status: statusVal,
      amount: amountVal,
      currency: currencyVal,
      paymentUrl: paymentUrlVal,
      buttonLabel: buttonLabelVal,
    );
  }
}

class RejectionModel extends RejectionEntity {
  const RejectionModel({
    super.reason,
    super.rejectedBy,
    super.rejectedAt,
  });

  factory RejectionModel.fromJson(Map<String, dynamic> json) {
    return RejectionModel(
      reason: json['reason']?.toString() ?? json['rejected_reason']?.toString(),
      rejectedBy: json['rejected_by'] != null
          ? ApprovalUserModel.fromJson(json['rejected_by'] as Map<String, dynamic>)
          : null,
      rejectedAt: (json['rejected_at'] ?? json['created_at'])?.toString(),
    );
  }
}
