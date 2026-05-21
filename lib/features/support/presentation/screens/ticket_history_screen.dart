import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/features/support/presentation/bloc/tickets_cubit.dart';
import 'package:unity/services/support_service.dart';

class TicketHistoryScreen extends StatefulWidget {
  const TicketHistoryScreen({super.key});

  @override
  State<TicketHistoryScreen> createState() => _TicketHistoryScreenState();
}

class _TicketHistoryScreenState extends State<TicketHistoryScreen> {
  late final TicketsCubit _ticketsCubit;

  @override
  void initState() {
    super.initState();
    _ticketsCubit = TicketsCubit(SupportService());
    _ticketsCubit.loadTickets();
  }

  @override
  void dispose() {
    _ticketsCubit.close();
    super.dispose();
  }

  Color _getStatusBgColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('resolved') ||
        s.contains('success') ||
        s.contains('complete') ||
        s.contains('done')) {
      return Colors.green.withValues(alpha: 0.1);
    }
    if (s.contains('pending') || s.contains('wait') || s.contains('process')) {
      return Colors.orange.withValues(alpha: 0.1);
    }
    if (s.contains('closed') || s.contains('cancel')) {
      return Colors.grey.withValues(alpha: 0.1);
    }
    return AppColor.buttonbackgroundcolor.withValues(alpha: 0.1);
  }

  Color _getStatusTextColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('resolved') ||
        s.contains('success') ||
        s.contains('complete') ||
        s.contains('done')) {
      return Colors.green.shade800;
    }
    if (s.contains('pending') || s.contains('wait') || s.contains('process')) {
      return Colors.orange.shade800;
    }
    if (s.contains('closed') || s.contains('cancel')) {
      return Colors.grey.shade800;
    }
    return AppColor.buttonbackgroundcolor;
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _ticketsCubit,
      child: Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: SharedAppBar(
          backgroundColor: AppColor.background,
          titleText: 'Ticket History',
          centerTitle: true,
          elevation: 0,
        ),
        body: BlocBuilder<TicketsCubit, dynamic>(
          builder: (context, state) {
            if (state is TicketsLoading) {
              return const Center(
                child: CircularProgressIndicator(
                  color: AppColor.buttonbackgroundcolor,
                ),
              );
            } else if (state is TicketsError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Iconsax.danger,
                        size: 48,
                        color: Colors.redAccent,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Failed to load tickets',
                        style: AppTypography.title.copyWith(fontSize: 18),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        state.message,
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMedium.copyWith(
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: () => _ticketsCubit.loadTickets(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.buttonbackgroundcolor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                ),
              );
            } else if (state is TicketsSuccess) {
              final tickets = state.tickets;

              if (tickets.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: AppColor.buttonbackgroundcolor.withValues(
                              alpha: 0.1,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Iconsax.message_question,
                            size: 40,
                            color: AppColor.buttonbackgroundcolor,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'No tickets yet',
                          style: AppTypography.title.copyWith(fontSize: 18),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'You haven\'t submitted any support tickets yet. Any tickets you submit will appear here.',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMedium.copyWith(
                            color: Colors.grey.shade600,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return RefreshIndicator(
                color: AppColor.buttonbackgroundcolor,
                onRefresh: () => _ticketsCubit.loadTickets(),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: tickets.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, idx) {
                    final t = tickets[idx] as Map<String, dynamic>;
                    final subject = t['subject']?.toString() ?? 'No subject';
                    final status = t['status']?.toString() ?? 'Submitted';
                    final created =
                        t['created_at']?.toString() ??
                        t['created']?.toString() ??
                        '';

                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            // Expand or show ticket details if required in future
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        subject,
                                        style: AppTypography.bodyMedium
                                            .copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.black87,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _getStatusBgColor(status),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        status,
                                        style: AppTypography.caption.copyWith(
                                          color: _getStatusTextColor(status),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (created.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      const Icon(
                                        Iconsax.calendar,
                                        size: 14,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        created,
                                        style: AppTypography.caption.copyWith(
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
