import 'package:flutter/material.dart';
import 'package:unity/shared_widgets/error_state_view.dart';

class InvoiceDetailErrorView extends StatelessWidget {
  final String invoiceId;
  final VoidCallback onRetry;
  const InvoiceDetailErrorView({super.key, required this.invoiceId, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return ErrorStateView(onRetry: onRetry);
  }
}
