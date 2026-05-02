import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leaderboard/presentation/bloc/coin_history_bloc.dart';
import 'package:unity/features/leaderboard/presentation/widgets/coin_history_list_item.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';


class CoinHistoryScreen extends StatefulWidget {
  const CoinHistoryScreen({super.key});

  @override
  State<CoinHistoryScreen> createState() => _CoinHistoryScreenState();
}

class _CoinHistoryScreenState extends State<CoinHistoryScreen> {
  @override
  void initState() {
    super.initState();
    context.read<CoinHistoryBloc>().add(FetchCoinHistory());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundSecondary,
      appBar: AppBar(
        title: Text('Coin History', style: AppTypography.appBarTitle),
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppColor.textPrimary),
      ),
      body: BlocBuilder<CoinHistoryBloc, CoinHistoryState>(
        builder: (context, state) {
          if (state is CoinHistoryLoading) {
            return const Center(child: CircularProgressIndicator(color: AppColor.primary));
          } else if (state is CoinHistoryError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Error: ${state.message}', style: const TextStyle(color: AppColor.error)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.read<CoinHistoryBloc>().add(FetchCoinHistory()),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          } else if (state is CoinHistoryLoaded) {
            if (state.history.isEmpty) {
              return Center(
                child: Text('No coin history found.', style: AppTypography.bodySmall),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.history.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                return CoinHistoryListItem(history: state.history[index]);
              },
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
