import 'package:flutter/foundation.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

typedef OnRazorpayPaymentSuccess = void Function(PaymentSuccessResponse response);
typedef OnRazorpayPaymentError = void Function(PaymentFailureResponse response);
typedef OnRazorpayExternalWallet = void Function(ExternalWalletResponse response);

class RazorpayPaymentService {
  late final Razorpay _razorpay;

  RazorpayPaymentService() {
    _razorpay = Razorpay();
  }

  void openCheckout({
    required Map<String, dynamic> orderData,
    required String userMobileNumber,
    required String userEmail,
    required OnRazorpayPaymentSuccess onSuccess,
    required OnRazorpayPaymentError onError,
    OnRazorpayExternalWallet? onExternalWallet,
  }) {
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse response) {
      debugPrint('Razorpay Success: orderId=${response.orderId}, paymentId=${response.paymentId}');
      onSuccess(response);
      _clear();
    });

    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse response) {
      debugPrint('Razorpay Error: code=${response.code}, message=${response.message}');
      onError(response);
      _clear();
    });

    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse response) {
      debugPrint('Razorpay External Wallet: ${response.walletName}');
      onExternalWallet?.call(response);
      _clear();
    });

    final planObj = orderData['plan'] is Map ? orderData['plan'] : {};
    final planName = planObj['name'] ?? orderData['name'] ?? 'Fempreneur Annual Membership';

    final options = {
      'key': orderData['key_id'] ?? orderData['key'],
      'amount': orderData['amount'],
      'name': planName,
      'order_id': orderData['order_id'] ?? orderData['id'],
      'prefill': {
        'contact': userMobileNumber,
        'email': userEmail,
      }
    };

    _razorpay.open(options);
  }

  void _clear() {
    _razorpay.clear();
  }

  void dispose() {
    _clear();
  }
}
