import 'package:flutter/material.dart';
import 'package:unity/models/invoice.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'status_badge.dart';
import 'invoice_info_column.dart';

class InvoiceHeaderCard extends StatelessWidget {
  final InvoiceDetail invoice;
  const InvoiceHeaderCard({super.key, required this.invoice});

  @override
  Widget build(BuildContext context) {
    final bool isPaid = invoice.status.toLowerCase() == 'paid';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    invoice.invoiceNumber,
                    style: AppTypography.title.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Date: ${invoice.date ?? "N/A"}',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.textSecondary,
                    ),
                  ),
                ],
              ),
              StatusBadge(isPaid: isPaid, status: invoice.status),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InvoiceInfoColumn(
                label: 'TOTAL AMOUNT',
                value:
                    '${invoice.currencyCode} ${invoice.total.toStringAsFixed(2)}',
                valueColor: AppColor.primary,
              ),
              InvoiceInfoColumn(
                label: 'BALANCE',
                value:
                    '${invoice.currencyCode} ${invoice.balance.toStringAsFixed(2)}',
                valueColor: Colors.red,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
