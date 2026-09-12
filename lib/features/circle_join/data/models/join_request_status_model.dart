import 'package:unity/features/circle_join/domain/entities/join_request_status.dart';
import 'package:unity/core/constants/app_environment.dart';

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

    ApprovalModel? cdApproval;
    if (json['cd_approval'] is Map<String, dynamic>) {
      cdApproval = ApprovalModel.fromJson(json['cd_approval'] as Map<String, dynamic>);
    } else if (json['cd_approval'] is String) {
      cdApproval = ApprovalModel(status: json['cd_approval'] as String);
    }

    ApprovalModel? idApproval;
    if (json['id_approval'] is Map<String, dynamic>) {
      idApproval = ApprovalModel.fromJson(json['id_approval'] as Map<String, dynamic>);
    } else if (json['id_approval'] is String) {
      idApproval = ApprovalModel(status: json['id_approval'] as String);
    }

    final isFem = AppEnvironment.product == Product.fampreneur;
    final isFemApproved = isFem &&
        (statusEnum == JoinRequestStatus.approved ||
            statusStr.toLowerCase() == 'approved' ||
            statusEnum == JoinRequestStatus.pendingCircleFee ||
            cdApproval?.status.toLowerCase() == 'approved' ||
            idApproval?.status.toLowerCase() == 'approved');

    final isRejected = json['is_rejected'] == true ||
        json['is_rejected']?.toString() == 'true' ||
        json['is_rejected']?.toString() == '1' ||
        statusEnum == JoinRequestStatus.rejected ||
        statusStr.toLowerCase() == 'rejected' ||
        statusStr.toLowerCase() == 'declined' ||
        (isFem &&
            (cdApproval?.status.toLowerCase() == 'rejected' ||
                idApproval?.status.toLowerCase() == 'rejected'));

    final effectiveStatus = isFemApproved
        ? JoinRequestStatus.approved
        : isRejected
        ? JoinRequestStatus.rejected
        : statusEnum;

    final effectiveLabel = isFemApproved
        ? 'Approved'
        : isRejected
        ? 'Rejected'
        : (json['status_label']?.toString() ?? 'Pending Approval');

    PaymentModel? payment;
    if (json['payment'] is Map<String, dynamic>) {
      payment = PaymentModel.fromJson(json['payment'] as Map<String, dynamic>);
    } else if (json['payment'] is String) {
      payment = PaymentModel(
        required: false,
        status: json['payment'] as String,
        amount: 0.0,
        currency: 'INR',
        buttonLabel: 'Pay Now',
      );
    }

    RejectionModel? rejection;
    if (json['rejection'] is Map<String, dynamic>) {
      rejection = RejectionModel.fromJson(json['rejection'] as Map<String, dynamic>);
    } else if (json['rejection'] is String) {
      rejection = RejectionModel(reason: json['rejection'] as String);
    } else if (isRejected) {
      final reasonStr = (json['rejection_reason'] ??
              json['rejected_reason'] ??
              json['reject_reason'] ??
              json['reason'] ??
              json['remarks'] ??
              json['note'] ??
              json['admin_notes'])
          ?.toString();
      final rejectedAtStr = (json['rejected_at'] ?? json['created_at'] ?? json['updated_at'])?.toString();

      ApprovalUserModel? rejectedByUser;
      if (json['rejected_by'] is Map<String, dynamic>) {
        rejectedByUser = ApprovalUserModel.fromJson(json['rejected_by'] as Map<String, dynamic>);
      } else if (json['rejected_by'] is String) {
        rejectedByUser = ApprovalUserModel(id: '', name: json['rejected_by'] as String);
      }

      if (reasonStr != null || rejectedByUser != null || rejectedAtStr != null) {
        rejection = RejectionModel(
          reason: reasonStr,
          rejectedBy: rejectedByUser,
          rejectedAt: rejectedAtStr,
        );
      }
    }

    return JoinRequestStatusModel(
      id: json['id']?.toString() ?? '',
      status: effectiveStatus,
      statusLabel: effectiveLabel,
      cdApproval: cdApproval,
      idApproval: idApproval,
      payment: payment,
      canPay: json['can_pay'] == true || json['can_pay']?.toString() == 'true',
      isRejected: isRejected,
      rejection: rejection,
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
    ApprovalUserModel? approvedByUser;
    if (json['approved_by'] is Map<String, dynamic>) {
      approvedByUser = ApprovalUserModel.fromJson(json['approved_by'] as Map<String, dynamic>);
    } else if (json['approved_by'] is String) {
      approvedByUser = ApprovalUserModel(id: '', name: json['approved_by'] as String);
    }

    return ApprovalModel(
      status: json['status']?.toString() ?? 'pending',
      approvedAt: (json['approved_at'] ?? json['created_at'])?.toString(),
      approvedBy: approvedByUser,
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
      id: (json['id'] ?? json['user_id'] ?? '').toString(),
      name: (json['name'] ?? json['full_name'] ?? json['display_name'] ?? '').toString(),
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
    final requiredVal = json['required'] == true || json['required']?.toString() == 'true';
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
    ApprovalUserModel? rejectedByUser;
    if (json['rejected_by'] is Map<String, dynamic>) {
      rejectedByUser = ApprovalUserModel.fromJson(json['rejected_by'] as Map<String, dynamic>);
    } else if (json['rejected_by'] is String) {
      rejectedByUser = ApprovalUserModel(id: '', name: json['rejected_by'] as String);
    }

    return RejectionModel(
      reason: (json['reason'] ??
              json['rejected_reason'] ??
              json['rejection_reason'] ??
              json['reject_reason'] ??
              json['remarks'] ??
              json['note'] ??
              json['admin_notes'] ??
              json['message'])
          ?.toString(),
      rejectedBy: rejectedByUser,
      rejectedAt: (json['rejected_at'] ?? json['created_at'] ?? json['updated_at'])?.toString(),
    );
  }
}
