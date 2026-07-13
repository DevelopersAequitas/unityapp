import 'package:flutter/material.dart';
import 'package:equatable/equatable.dart';

enum JoinRequestStatus {
  pending,
  pendingCd,
  pendingId,
  pendingCircleFee,
  approved,
  rejected;

  static JoinRequestStatus fromString(String value) {
    switch (value.toLowerCase()) {
      case 'pending':
        return JoinRequestStatus.pending;
      case 'pending_cd':
        return JoinRequestStatus.pendingCd;
      case 'pending_id':
        return JoinRequestStatus.pendingId;
      case 'pending_circle_fee':
        return JoinRequestStatus.pendingCircleFee;
      case 'approved':
        return JoinRequestStatus.approved;
      case 'rejected':
        return JoinRequestStatus.rejected;
      default:
        return JoinRequestStatus.pending;
    }
  }
}

extension JoinRequestStatusExt on JoinRequestStatus {
  String get title {
    switch (this) {
      case JoinRequestStatus.pending:
        return 'Request Submitted';
      case JoinRequestStatus.pendingCd:
        return 'CD Approval';
      case JoinRequestStatus.pendingId:
        return 'ID Approval';
      case JoinRequestStatus.pendingCircleFee:
        return 'Circle Fee';
      case JoinRequestStatus.approved:
        return 'Membership Active';
      case JoinRequestStatus.rejected:
        return 'Rejected';
    }
  }

  String get description {
    switch (this) {
      case JoinRequestStatus.pending:
        return 'Your join request has been submitted successfully.';
      case JoinRequestStatus.pendingCd:
        return 'Waiting for Circle Director approval.';
      case JoinRequestStatus.pendingId:
        return 'Waiting for Industry Director approval.';
      case JoinRequestStatus.pendingCircleFee:
        return 'Payment of circle fee required.';
      case JoinRequestStatus.approved:
        return 'Welcome to the Circle! 🎉';
      case JoinRequestStatus.rejected:
        return 'Your request was rejected.';
    }
  }

  Color get color {
    switch (this) {
      case JoinRequestStatus.pending:
        return Colors.blue;
      case JoinRequestStatus.pendingCd:
      case JoinRequestStatus.pendingId:
        return Colors.orange;
      case JoinRequestStatus.pendingCircleFee:
        return Colors.amber;
      case JoinRequestStatus.approved:
        return Colors.green;
      case JoinRequestStatus.rejected:
        return Colors.red;
    }
  }

  IconData get icon {
    switch (this) {
      case JoinRequestStatus.pending:
        return Icons.send_rounded;
      case JoinRequestStatus.pendingCd:
      case JoinRequestStatus.pendingId:
        return Icons.assignment_ind_rounded;
      case JoinRequestStatus.pendingCircleFee:
        return Icons.payment_rounded;
      case JoinRequestStatus.approved:
        return Icons.check_circle_rounded;
      case JoinRequestStatus.rejected:
        return Icons.cancel_rounded;
    }
  }

  bool get isCompleted {
    return this == JoinRequestStatus.approved;
  }
}

class JoinRequestStatusEntity extends Equatable {
  final String id;
  final JoinRequestStatus status;
  final String statusLabel;
  final ApprovalEntity? cdApproval;
  final ApprovalEntity? idApproval;
  final PaymentEntity? payment;
  final bool canPay;
  final bool isRejected;
  final RejectionEntity? rejection;

  const JoinRequestStatusEntity({
    required this.id,
    required this.status,
    required this.statusLabel,
    this.cdApproval,
    this.idApproval,
    this.payment,
    required this.canPay,
    this.isRejected = false,
    this.rejection,
  });

  @override
  List<Object?> get props => [
        id,
        status,
        statusLabel,
        cdApproval,
        idApproval,
        payment,
        canPay,
        isRejected,
        rejection,
      ];
}

class ApprovalEntity extends Equatable {
  final String status;
  final String? approvedAt;
  final ApprovalUserEntity? approvedBy;

  const ApprovalEntity({
    required this.status,
    this.approvedAt,
    this.approvedBy,
  });

  @override
  List<Object?> get props => [status, approvedAt, approvedBy];
}

class ApprovalUserEntity extends Equatable {
  final String id;
  final String name;

  const ApprovalUserEntity({
    required this.id,
    required this.name,
  });

  @override
  List<Object?> get props => [id, name];
}

class PaymentEntity extends Equatable {
  final bool required;
  final String status;
  final double amount;
  final String currency;
  final String? paymentUrl;
  final String buttonLabel;

  const PaymentEntity({
    required this.required,
    required this.status,
    required this.amount,
    required this.currency,
    this.paymentUrl,
    required this.buttonLabel,
  });

  @override
  List<Object?> get props => [
        required,
        status,
        amount,
        currency,
        paymentUrl,
        buttonLabel,
      ];
}

class RejectionEntity extends Equatable {
  final String? reason;
  final ApprovalUserEntity? rejectedBy;
  final String? rejectedAt;

  const RejectionEntity({
    this.reason,
    this.rejectedBy,
    this.rejectedAt,
  });

  @override
  List<Object?> get props => [reason, rejectedBy, rejectedAt];
}
