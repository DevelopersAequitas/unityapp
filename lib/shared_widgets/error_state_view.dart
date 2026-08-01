import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';

/// Global error widget used across the entire application.
///
/// Rules (enforced by design):
/// - Shows ONLY a single centered "Retry" button.
/// - No error title, message, description, icon, illustration, or code.
/// - No "Help & Support", "Contact Support", or any secondary action.
/// - Retry always re-executes the same failed operation via [onRetry].
/// - UI never changes after consecutive failures — always the same Retry button.
class ErrorStateView extends StatelessWidget {
  final VoidCallback onRetry;

  /// [errorMessage] and [screenName] are accepted for API compatibility with
  /// existing call sites but are intentionally never displayed.
  // ignore: avoid_unused_constructor_parameters
  const ErrorStateView({
    super.key,
    required this.onRetry,
    String? errorMessage,
    String? screenName,
    // Legacy positional aliases kept for backward compat
    String? message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ElevatedButton(
        onPressed: onRetry,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColor.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: const Text('Retry'),
      ),
    );
  }
}
