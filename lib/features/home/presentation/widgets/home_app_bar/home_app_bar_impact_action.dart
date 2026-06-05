import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/home/presentation/bloc/home_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_state.dart';
import 'package:unity/features/home/presentation/bloc/home_event.dart';
import 'package:unity/features/impact/presentation/screens/impact_leaderboard_screen.dart';

class HomeAppBarImpactAction extends StatelessWidget {
  final HomeState state;

  const HomeAppBarImpactAction({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final countText = state.isLoading ? '—' : state.totalImpactCount.toString();
    final compact = w < 380;

    return Tooltip(
      message: 'Life impact',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ImpactLeaderboardScreen(),
              ),
            );
            if (!context.mounted) return;
            context.read<HomeBloc>().add(const FetchHomeStats(silent: true));
          },
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColor.borderLight),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Iconsax.people,
                  size: 18,
                  color: AppColor.headingtext,
                ),
                SizedBox(width: compact ? 6 : 8),
                Text(
                  countText,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColor.headingtext,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
