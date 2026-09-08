class SubscriptionHistory {
  final String id;
  final String planName;
  final String status;
  final String paymentStatus;
  final bool isCirclePayment;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String? invoiceNumber;
  final String? invoiceDate;
  final double? baseAmount;
  final double? gstPercent;
  final double? gstAmount;
  final double? totalAmount;
  final String? razorpayOrderId;
  final String? razorpayPaymentId;
  final DateTime? paidAt;
  final String? downloadUrl;

  final String? planId;
  final String? planCode;
  final String? planSlug;

  const SubscriptionHistory({
    required this.id,
    required this.planName,
    required this.status,
    required this.paymentStatus,
    this.isCirclePayment = false,
    this.planId,
    this.planCode,
    this.planSlug,
    this.startsAt,
    this.endsAt,
    this.invoiceNumber,
    this.invoiceDate,
    this.baseAmount,
    this.gstPercent,
    this.gstAmount,
    this.totalAmount,
    this.razorpayOrderId,
    this.razorpayPaymentId,
    this.paidAt,
    this.downloadUrl,
  });

  factory SubscriptionHistory.fromJson(Map<String, dynamic> json) {
    final bool isCircle = json['is_circle_payment'] == true || json['circle_payment'] == 'yes';
    
    String parsedPlanName = 'Unknown Plan';
    if (isCircle) {
      parsedPlanName = json['circle']?['name'] as String? ?? 
                       json['circle_name'] as String? ?? 
                       'Circle Subscription';
    } else {
      parsedPlanName = json['plan_name'] as String? ??
                       json['membership_plan']?['name'] as String? ??
                       json['name'] as String? ??
                       '';
    }

    final String? parsedPlanId = (json['membership_plan_id'] ??
            json['plan_id'] ??
            json['membership_plan']?['id'] ??
            json['plan']?['id'])
        ?.toString();

    final String? parsedPlanCode = (json['plan_code'] ??
            json['membership_plan']?['plan_code'] ??
            json['membership_plan']?['code'] ??
            json['code'])
        ?.toString();

    final String? parsedPlanSlug = (json['slug'] ??
            json['membership_plan']?['slug'] ??
            json['plan']?['slug'])
        ?.toString();

    final payStatus = (json['payment_status'] ?? json['payment']?['status'] ?? json['status'] ?? '').toString();
    final statusStr = (json['status'] ?? payStatus).toString();

    final baseAmt = json['base_amount'] != null ? double.tryParse(json['base_amount'].toString()) : null;
    final gstPct = json['gst_percent'] != null ? double.tryParse(json['gst_percent'].toString()) : null;
    final gstAmt = json['gst_amount'] != null ? double.tryParse(json['gst_amount'].toString()) : null;
    final totAmt = json['total_amount'] != null ? double.tryParse(json['total_amount'].toString()) : null;

    final paidAtStr = json['paid_at']?.toString() ?? json['created_at']?.toString();

    return SubscriptionHistory(
      id: json['id'] as String? ?? '',
      planName: parsedPlanName.isNotEmpty ? parsedPlanName : 'Membership Plan',
      status: statusStr,
      paymentStatus: payStatus,
      isCirclePayment: isCircle,
      planId: parsedPlanId,
      planCode: parsedPlanCode,
      planSlug: parsedPlanSlug,
      startsAt: json['starts_at'] != null ? DateTime.tryParse(json['starts_at'].toString()) : null,
      endsAt: json['ends_at'] != null ? DateTime.tryParse(json['ends_at'].toString()) : null,
      invoiceNumber: json['invoice_number']?.toString(),
      invoiceDate: json['invoice_date']?.toString(),
      baseAmount: baseAmt,
      gstPercent: gstPct,
      gstAmount: gstAmt,
      totalAmount: totAmt,
      razorpayOrderId: json['razorpay_order_id']?.toString(),
      razorpayPaymentId: json['razorpay_payment_id']?.toString(),
      paidAt: paidAtStr != null ? DateTime.tryParse(paidAtStr) : null,
      downloadUrl: json['download_url']?.toString(),
    );
  }
}
