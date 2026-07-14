class SubscriptionHistory {
  final String id;
  final String planName;
  final String status;
  final String paymentStatus;
  final bool isCirclePayment;
  final DateTime? startsAt;
  final DateTime? endsAt;

  const SubscriptionHistory({
    required this.id,
    required this.planName,
    required this.status,
    required this.paymentStatus,
    this.isCirclePayment = false,
    this.startsAt,
    this.endsAt,
  });

  factory SubscriptionHistory.fromJson(Map<String, dynamic> json) {
    final bool isCircle = json['is_circle_payment'] == true || json['circle_payment'] == 'yes';
    
    String parsedPlanName = 'Unknown Plan';
    if (isCircle) {
      parsedPlanName = json['circle']?['name'] as String? ?? 
                       json['circle_name'] as String? ?? 
                       'Circle Subscription';
    } else {
      parsedPlanName = json['membership_plan']?['name'] as String? ?? 'Unknown Plan';
    }

    return SubscriptionHistory(
      id: json['id'] as String? ?? '',
      planName: parsedPlanName,
      status: json['status'] as String? ?? '',
      paymentStatus: json['payment']?['status'] as String? ?? '',
      isCirclePayment: isCircle,
      startsAt: json['starts_at'] != null ? DateTime.tryParse(json['starts_at']) : null,
      endsAt: json['ends_at'] != null ? DateTime.tryParse(json['ends_at']) : null,
    );
  }
}
