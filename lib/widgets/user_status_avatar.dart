import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/user_status/user_status_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/user_status/user_status_state.dart';
import 'package:unity/widgets/animated_rank_avatar.dart';

class UserStatusAvatar extends StatelessWidget {
  final String userId;
  final String avatarUrl;
  final String? userName;
  final dynamic medalRank;
  final double size;
  final bool showRank;
  final bool showOnlineStatus;
  final int? completionPercentage;
  // City, Company and designation of the user
  final String? city;
  final String? company;
  final String? designation;
  final Color? backgroundColor;
  final Color? initialsTextColor;

  const UserStatusAvatar({
    super.key,
    required this.userId,
    required this.avatarUrl,
    this.userName,
    this.medalRank,
    this.size = 100,
    this.showRank = true,
    this.showOnlineStatus = true,
    this.completionPercentage,
    this.city,
    this.company,
    this.designation,
    this.backgroundColor,
    this.initialsTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<UserStatusBloc, UserStatusState>(
      buildWhen: (previous, current) =>
          previous.onlineUsers[userId] != current.onlineUsers[userId],
      builder: (context, state) {
        final isOnline = state.onlineUsers[userId] ?? false;
        // Don't show online status for the current user themselves
        final showOnline = showOnlineStatus && (userId != state.myUserId) && isOnline;

        return AnimatedRankAvatar(
          avatarUrl: avatarUrl,
          userName: userName,
          medalRank: medalRank,
          size: size,
          showRank: showRank,
          completionPercentage: completionPercentage ?? 0,
          isOnline: showOnline,
          city: city,
          company: company,
          designation: designation,
          backgroundColor: backgroundColor,
          initialsTextColor: initialsTextColor,
        );
      },
    );
  }
}
