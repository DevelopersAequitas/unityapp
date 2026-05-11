import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_state.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/screen/coins_screen.dart';

/// A shared AppBar widget to ensure consistency across the entire app.
/// It supports standard formatting, back buttons, and optional global badges
/// like coins, notifications, chat counts, etc., if needed for specific screens.
class SharedAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? titleText;
  final Widget? title;
  final bool centerTitle;
  final List<Widget>? actions;
  final Widget? leading;
  final bool automaticallyImplyLeading;
  final bool canShowBack;
  final Color? backgroundColor;
  final Color? iconColor;
  final TextStyle? titleStyle;
  final double elevation;
  final PreferredSizeWidget? bottom;
  final double? leadingWidth;
  final double? actionWidth;
  final bool useRoundedCorners;
  final bool isTransparent;

  // Optional global components (can be extended based on need)
  final bool showCoinsBadge;
  final bool showNotificationBadge;
  final int notificationCount;
  final bool showChatBadge;
  final int chatUnreadCount;
  final bool showConnectionRequestsBadge;
  final int connectionRequestsCount;

  const SharedAppBar({
    super.key,
    this.titleText,
    this.title,
    this.centerTitle = true,
    this.actions,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.canShowBack = true,
    this.backgroundColor,
    this.iconColor,
    this.titleStyle,
    this.elevation = 0,
    this.bottom,
    this.showCoinsBadge = false,
    this.showNotificationBadge = false,
    this.notificationCount = 0,
    this.showChatBadge = false,
    this.chatUnreadCount = 0,
    this.showConnectionRequestsBadge = false,
    this.connectionRequestsCount = 0,
    this.leadingWidth,
    this.actionWidth,
    this.useRoundedCorners = true,
    this.isTransparent = false,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isTransparent
        ? Colors.transparent
        : (backgroundColor ?? AppColor.background);
    final contentColor = iconColor ?? AppColor.textPrimary;
    final defaultTitleStyle =
        titleStyle ?? AppTypography.appBarTitle.withColor(contentColor);

    final List<Widget> finalActions = [];

    // 1. Add optional Coins badge
    if (showCoinsBadge) {
      finalActions.add(_buildCoinsBadge(context, contentColor));
    }

    // Add provided actions
    if (actions != null) {
      finalActions.addAll(actions!);
    }

    return AppBar(
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: useRoundedCorners
          ? const RoundedRectangleBorder(
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
            )
          : null,
      backgroundColor: bgColor,
      elevation: elevation,
      automaticallyImplyLeading: automaticallyImplyLeading,
      centerTitle: false,
      titleTextStyle: defaultTitleStyle,
      leading:
          leading ??
          (canShowBack && automaticallyImplyLeading && Navigator.canPop(context)
              ? Platform.isAndroid
                    ? IconButton(
                        icon: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: contentColor,
                        ),
                        onPressed: () => Navigator.pop(context),
                      )
                    : IconButton(
                        icon: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: contentColor,
                        ),
                        onPressed: () => Navigator.pop(context),
                      )
              : null),
      title: title ?? (titleText != null ? Text(titleText!) : null),
      actions: finalActions.isNotEmpty ? finalActions : null,
      bottom: bottom,
      leadingWidth: leadingWidth,
    );
  }

  Widget _buildCoinsBadge(BuildContext context, Color color) {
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
        if (ultraCompact && coinsBalance >= 1000) {
          if (coinsBalance >= 1000000) {
            formattedCoins = '${(coinsBalance / 1000000).toStringAsFixed(1)}M';
          } else {
            formattedCoins = '${(coinsBalance / 1000).toStringAsFixed(1)}K';
          }
        } else {
          formattedCoins = coinsBalance.toString();
          if (coinsBalance >= 1000) {
            formattedCoins = coinsBalance.toString().replaceAllMapped(
              RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
              (Match m) => '${m[1]},',
            );
          }
        }

        return Container(
          margin: const EdgeInsets.only(right: 8),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () async {
                await AccessControlService.refreshFromServerIfPossible();
                if (AccessControlService.isFreePeer) {
                  showSubscriptionBottomSheet(context);
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CoinsScreen()),
                );
              },
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Image.asset(
                        'assets/coin.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      formattedCoins,
                      style: AppTypography.bodyLarge.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0.0));
}
