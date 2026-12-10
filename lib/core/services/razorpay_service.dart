import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../widgets/gst_prompt_sheet.dart';

typedef RazorpaySuccessCallback =
    void Function(PaymentSuccessResponse response);
typedef RazorpayErrorCallback = void Function(PaymentFailureResponse response);
typedef RazorpayWalletCallback = void Function(ExternalWalletResponse response);

class RazorpayService {
  RazorpayService._();
  static final RazorpayService instance = RazorpayService._();

  Razorpay? _razorpay;

  RazorpaySuccessCallback? _onSuccess;
  RazorpayErrorCallback? _onError;
  RazorpayWalletCallback? _onWallet;

  bool _isCheckoutActive = false;
  String? _activeOrderId;
  DateTime? _lastOpenTime;

  bool get isCheckoutActive => _isCheckoutActive;
  String? get activeOrderId => _activeOrderId;

  void init() {
    _razorpay?.clear();
    _razorpay = Razorpay();
    _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay!.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay!.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    debugPrint('\n====================================================');
    debugPrint('💳 [RAZORPAY PAYMENT SUCCESS CALLBACK]');
    debugPrint('🔑 Payment ID: ${response.paymentId}');
    debugPrint('📦 Order ID:   ${response.orderId}');
    debugPrint('✍️ Signature:  ${response.signature}');
    debugPrint('====================================================\n');
    _isCheckoutActive = false;
    _activeOrderId = null;
    final callback = _onSuccess;
    _onSuccess = null;
    _onError = null;
    _onWallet = null;
    callback?.call(response);
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    debugPrint(
      '[RazorpayService] Payment Error: ${response.code} - ${response.message}',
    );
    _isCheckoutActive = false;
    _activeOrderId = null;
    final callback = _onError;
    _onSuccess = null;
    _onError = null;
    _onWallet = null;
    callback?.call(response);
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    debugPrint('[RazorpayService] External Wallet: ${response.walletName}');
    _isCheckoutActive = false;
    _activeOrderId = null;
    final callback = _onWallet;
    _onSuccess = null;
    _onError = null;
    _onWallet = null;
    callback?.call(response);
  }

  void openCheckout({
    required String key,
    required num amount,
    String currency = 'INR',
    required String name,
    required String description,
    required String orderId,
    String? prefillName,
    String? prefillEmail,
    String? prefillContact,
    Map<String, dynamic>? notes,
    required RazorpaySuccessCallback onSuccess,
    required RazorpayErrorCallback onError,
    RazorpayWalletCallback? onWallet,
  }) {
    if (key.isEmpty) {
      debugPrint(
        '[RazorpayService] ❌ Razorpay key is empty! Cannot open checkout.',
      );
      onError(
        PaymentFailureResponse(
          0,
          'Razorpay key is missing from server response. Please contact support.',
          null,
        ),
      );
      return;
    }

    final now = DateTime.now();
    if (_isCheckoutActive &&
        _lastOpenTime != null &&
        now.difference(_lastOpenTime!).inMilliseconds < 1500) {
      debugPrint(
        '[RazorpayService] ⚠️ Checkout opened very recently (< 1.5s). Debouncing duplicate call.',
      );
      return;
    }

    init();
    _isCheckoutActive = true;
    _lastOpenTime = now;
    _activeOrderId = orderId.isNotEmpty ? orderId : null;
    _onSuccess = onSuccess;
    _onError = onError;
    _onWallet = onWallet;

    final options = <String, dynamic>{
      'key': key,
      'amount': amount,
      'currency': currency,
      'name': name,
      'description': description,
      if (orderId.isNotEmpty) 'order_id': orderId,
      'timeout': 300,
      'prefill': {
        if (prefillContact != null && prefillContact.isNotEmpty)
          'contact': prefillContact,
        if (prefillEmail != null && prefillEmail.isNotEmpty)
          'email': prefillEmail,
        if (prefillName != null && prefillName.isNotEmpty) 'name': prefillName,
      },
      'notes': ?notes,
    };

    debugPrint(
      '💳 [RazorpayService] Opening Razorpay checkout: key=$key, orderId=$orderId, amount=$amount, name=$name',
    );

    try {
      _razorpay!.open(options);
    } catch (e) {
      debugPrint('[RazorpayService] Open checkout error: $e');
      _isCheckoutActive = false;
      _activeOrderId = null;
      _lastOpenTime = null;
      onError(
        PaymentFailureResponse(0, 'Failed to open Razorpay checkout: $e', null),
      );
    }
  }

  /// Opens Razorpay Checkout for an AutoPay subscription authorization.
  ///
  /// Per AutoPay spec: sends `subscription_id` (never `amount` or `order_id`),
  /// and restricts visible payment methods via `config.display.hide` when
  /// [allowedMethods] is provided.
  void openSubscriptionCheckout({
    required String key,
    required String subscriptionId,
    required String name,
    required String description,
    List<String> allowedMethods = const [],
    String? prefillName,
    String? prefillEmail,
    String? prefillContact,
    required RazorpaySuccessCallback onSuccess,
    required RazorpayErrorCallback onError,
    RazorpayWalletCallback? onWallet,
  }) {
    if (key.isEmpty || subscriptionId.isEmpty) {
      debugPrint(
        '[RazorpayService] ❌ Missing key or subscription_id for AutoPay checkout.',
      );
      onError(
        PaymentFailureResponse(
          0,
          'AutoPay checkout configuration is missing from server response.',
          null,
        ),
      );
      return;
    }

    final now = DateTime.now();
    if (_isCheckoutActive &&
        _lastOpenTime != null &&
        now.difference(_lastOpenTime!).inMilliseconds < 1500) {
      debugPrint(
        '[RazorpayService] ⚠️ Subscription checkout debounced (< 1.5s).',
      );
      return;
    }

    init();
    _isCheckoutActive = true;
    _lastOpenTime = now;
    _activeOrderId = subscriptionId;
    _onSuccess = onSuccess;
    _onError = onError;
    _onWallet = onWallet;

    final hiddenMethods = [
      for (final m in const ['card', 'upi', 'emandate'])
        if (!allowedMethods.contains(m)) {'method': m},
    ];

    final options = <String, dynamic>{
      'key': key,
      'subscription_id': subscriptionId,
      'name': name,
      'description': description,
      'timeout': 300,
      'prefill': {
        if (prefillContact != null && prefillContact.isNotEmpty)
          'contact': prefillContact,
        if (prefillEmail != null && prefillEmail.isNotEmpty)
          'email': prefillEmail,
        if (prefillName != null && prefillName.isNotEmpty) 'name': prefillName,
      },
      if (allowedMethods.isNotEmpty && hiddenMethods.isNotEmpty)
        'config': {
          'display': {
            'hide': hiddenMethods,
            'preferences': {'show_default_blocks': true},
          },
        },
    };

    debugPrint(
      '💳 [RazorpayService] Opening AutoPay subscription checkout: subscriptionId=$subscriptionId, allowedMethods=$allowedMethods',
    );

    try {
      _razorpay!.open(options);
    } catch (e) {
      debugPrint('[RazorpayService] Open subscription checkout error: $e');
      _isCheckoutActive = false;
      _activeOrderId = null;
      _lastOpenTime = null;
      onError(
        PaymentFailureResponse(0, 'Failed to open Razorpay checkout: $e', null),
      );
    }
  }

  /// Recommended entry point for any new/future Razorpay payment flow.
  ///
  /// Ensures GSTIN is checked/prompted (asking "Is this payment for a business?"
  /// and saving `gst_number` to `PUT /profile` if needed) before opening
  /// Razorpay checkout. For flows that create a server payment order first, call
  /// `GstPromptSheet.ensureBeforePayment(context)` before creating the order so
  /// the backend reads `users.gst_number` when creating the order & invoice.
  Future<void> openCheckoutWithGstinCheck(
    BuildContext context, {
    required String key,
    required num amount,
    String currency = 'INR',
    required String name,
    required String description,
    required String orderId,
    String? prefillName,
    String? prefillEmail,
    String? prefillContact,
    Map<String, dynamic>? notes,
    required RazorpaySuccessCallback onSuccess,
    required RazorpayErrorCallback onError,
    RazorpayWalletCallback? onWallet,
  }) async {
    final result = await GstPromptSheet.ensureBeforePayment(
      context,
      amount: amount,
    );
    if (!result.proceed || !context.mounted) return;
    openCheckout(
      key: key,
      amount: amount,
      currency: currency,
      name: name,
      description: description,
      orderId: orderId,
      prefillName: prefillName,
      prefillEmail: prefillEmail,
      prefillContact: prefillContact,
      notes: notes,
      onSuccess: onSuccess,
      onError: onError,
      onWallet: onWallet,
    );
  }

  void clear() {
    _isCheckoutActive = false;
    _activeOrderId = null;
    _lastOpenTime = null;
    _onSuccess = null;
    _onError = null;
    _onWallet = null;
    _razorpay?.clear();
    _razorpay = null;
  }
}
