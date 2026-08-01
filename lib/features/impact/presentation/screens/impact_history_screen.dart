import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/impact/presentation/bloc/impact_history_bloc.dart';
import 'package:unity/features/impact/presentation/bloc/impact_history_event.dart';
import 'package:unity/features/impact/presentation/bloc/impact_history_state.dart';
import 'package:unity/features/impact/presentation/widgets/impact_history_list_item.dart';
import 'package:unity/shared_widgets/error_state_view.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ImpactHistoryScreen extends StatefulWidget {
  const ImpactHistoryScreen({super.key});

  @override
  State<ImpactHistoryScreen> createState() => _ImpactHistoryScreenState();
}

class _ImpactHistoryScreenState extends State<ImpactHistoryScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ImpactHistoryBloc>().add(FetchImpactHistory());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: const SharedAppBar(
        title: Text('Impact History'),
        centerTitle: true,
      ),
      body: BlocBuilder<ImpactHistoryBloc, ImpactHistoryState>(
        builder: (context, state) {
          if (state is ImpactHistoryLoading) {
            return Center(
              child: CircularProgressIndicator(color: AppColor.primary),
            );
          } else if (state is ImpactHistoryError) {
            return ErrorStateView(
              onRetry: () => context.read<ImpactHistoryBloc>().add(FetchImpactHistory()),
            );
          } else if (state is ImpactHistoryLoaded) {
            if (state.items.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.history_rounded,
                      size: 64,
                      color: AppColor.textTertiary.withValues(alpha: 0.2),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No impact history found',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColor.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                context.read<ImpactHistoryBloc>().add(FetchImpactHistory());
              },
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 16),
                physics: const BouncingScrollPhysics(),
                itemCount: state.items.length,
                itemBuilder: (context, index) {
                  return ImpactHistoryListItem(item: state.items[index])
                      .animate(delay: (index * 50).ms)
                      .fadeIn(duration: 400.ms)
                      .slideX(begin: 0.1, end: 0);
                },
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
