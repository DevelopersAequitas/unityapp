import 'package:flutter/material.dart';

class InvoiceDetailErrorView extends StatelessWidget {
  final String invoiceId;
  final VoidCallback onRetry;
  const InvoiceDetailErrorView({super.key, required this.invoiceId, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Error loading invoice details', textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onRetry,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
