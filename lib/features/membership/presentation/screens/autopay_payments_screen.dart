import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../domain/entities/autopay_entities.dart';
import '../bloc/autopay_bloc.dart';
import '../bloc/autopay_event.dart';
import '../bloc/autopay_state.dart';

class AutoPayPaymentsScreen extends StatefulWidget {
  const AutoPayPaymentsScreen({super.key});

  @override
  State<AutoPayPaymentsScreen> createState() => _AutoPayPaymentsScreenState();
}

class _AutoPayPaymentsScreenState extends State<AutoPayPaymentsScreen> {
  @override
  void initState() {
    super.initState();
    context
        .read<AutoPayBloc>()
        .add(const AutoPayPaymentsLoadRequested(page: 1));
  }

  String _formatDateTime(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    return DateFormat('d MMM yyyy, h:mm a').format(dt);
  }

  String _formatType(String type) {
    switch (type) {
      case 'promotional_initial':
        return 'Promotional payment';
      case 'first_charge':
        return 'First charge';
      case 'renewal':
        return 'Automatic renewal';
      default:
        return type;
    }
  }

  Color _statusColor(String status, Color textSecondary) {
    switch (status) {
      case 'captured':
        return AppColor.primaryBlue;
      case 'failed':
        return AppColor.primaryPink;
      case 'refunded':
        return AppColor.secondaryBlue;
      default:
        return textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor =
        isDark ? AppColor.darkBackground : AppColor.lightScaffoldBg;
    final surfaceColor = isDark ? AppColor.darkSurface : AppColor.lightSurface;
    final borderColor = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    final textPrimary =
        isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final textSecondary =
        isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: const AppCommonBar(
        title: 'AutoPay History',
        showBack: true,
      ),
      body: ResponsiveContainer(
        child: BlocBuilder<AutoPayBloc, AutoPayState>(
          builder: (context, state) {
            if (state.isLoadingPayments && state.payments.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state.payments.isEmpty) {
              return RefreshIndicator(
                onRefresh: () async {
                  context
                      .read<AutoPayBloc>()
                      .add(const AutoPayPaymentsLoadRequested(page: 1));
                },
                child: ListView(
                  children: [
                    const SizedBox(height: 120),
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 48,
                      color: textSecondary,
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        'No AutoPay payments yet.',
                        style: AppTypography.bodyMedium.copyWith(
                          color: textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                context
                    .read<AutoPayBloc>()
                    .add(const AutoPayPaymentsLoadRequested(page: 1));
              },
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount:
                    state.payments.length + (state.hasMorePayments ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  if (index >= state.payments.length) {
                    return Center(
                      child: TextButton(
                        onPressed: state.isLoadingPayments
                            ? null
                            : () {
                                context.read<AutoPayBloc>().add(
                                      AutoPayPaymentsLoadRequested(
                                        page: state.paymentsPage + 1,
                                        loadMore: true,
                                      ),
                                    );
                              },
                        child: state.isLoadingPayments
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Load more'),
                      ),
                    );
                  }

                  final AutoPayPaymentEntity item = state.payments[index];
                  final statusColor = _statusColor(item.status, textSecondary);
                  final dateStr = _formatDateTime(
                    item.isFailed ? item.failedAt : item.paidAt,
                  );

                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                item.planName,
                                style: AppTypography.titleSmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                            Text(
                              item.amountText,
                              style: AppTypography.titleSmall.copyWith(
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                item.status.toUpperCase(),
                                style: AppTypography.labelSmall.copyWith(
                                  color: statusColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _formatType(item.type),
                              style: AppTypography.bodySmall.copyWith(
                                color: textSecondary,
                              ),
                            ),
                            if (item.method != null) ...[
                              const SizedBox(width: 6),
                              Text(
                                '• ${item.method!.toUpperCase()}',
                                style: AppTypography.bodySmall.copyWith(
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (dateStr.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            dateStr,
                            style: AppTypography.bodySmall.copyWith(
                              color: textSecondary,
                            ),
                          ),
                        ],
                        if (item.isFailed &&
                            item.failureMessage != null &&
                            item.failureMessage!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            item.failureMessage!,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColor.primaryPink,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
