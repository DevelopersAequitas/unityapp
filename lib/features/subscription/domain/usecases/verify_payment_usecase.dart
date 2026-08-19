import 'package:unity/features/subscription/domain/repositories/subscription_repository.dart';

class VerifyPaymentUseCase {
  final SubscriptionRepository repository;

  VerifyPaymentUseCase(this.repository);

  Future<Map<String, dynamic>> call({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) {
    return repository.verifyPayment(
      razorpayOrderId: razorpayOrderId,
      razorpayPaymentId: razorpayPaymentId,
      razorpaySignature: razorpaySignature,
    );
  }
}
