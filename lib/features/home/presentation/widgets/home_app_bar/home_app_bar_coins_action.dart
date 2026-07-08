import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_state.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';

class HomeAppBarCoinsAction extends StatelessWidget {
  const HomeAppBarCoinsAction({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CoinBloc, CoinState>(
      builder: (context, coinState) {
        final w = MediaQuery.sizeOf(context).width;
        final compact = w < 380;
        final ultraCompact = w < 370;
        int coinsBalance = 0;
        if (coinState is CoinLoaded) {
          coinsBalance = coinState.coinsBalance;
        }

        String formattedCoins;
        if (coinsBalance >= 1000) {
          if (coinsBalance >= 1000000) {
            formattedCoins = '${(coinsBalance / 1000000).toStringAsFixed(1)}M';
          } else {
            formattedCoins = '${(coinsBalance / 1000).toStringAsFixed(1)}K';
          }
        } else {
          formattedCoins = coinsBalance.toString();
        }

        return Container(
          margin: const EdgeInsets.only(right: 0),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () async {
                await AccessControlService.refreshFromServerIfPossible();
                if (!context.mounted) return;
                if (AccessControlService.isFreePeer) {
                  Navigator.of(context).push(SubscriptionScreen.route());
                  return;
                }

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const LeaderboardScreen(),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(20),
              child: Row(
                children: [
                  SizedBox(
                    width: ultraCompact ? 24 : (compact ? 28 : 32),
                    height: ultraCompact ? 24 : (compact ? 28 : 32),
                    child: Image.asset(
                      'assets/coin.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  Text(
                    formattedCoins,
                    style: AppTypography.bodyLarge.copyWith(
                      color: AppColor.headingtext,
                      fontWeight: FontWeight.w600,
                      fontSize: ultraCompact ? 13 : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
