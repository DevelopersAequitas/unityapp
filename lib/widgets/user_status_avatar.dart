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

  const UserStatusAvatar({
    super.key,
    required this.userId,
    required this.avatarUrl,
    this.userName,
    this.medalRank,
    this.size = 80,
    this.showRank = true,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<UserStatusBloc, UserStatusState>(
      buildWhen: (previous, current) =>
          previous.onlineUsers[userId] != current.onlineUsers[userId],
      builder: (context, state) {
        final isOnline = state.onlineUsers[userId] ?? false;
        return AnimatedRankAvatar(
          avatarUrl: avatarUrl,
          userName: userName,
          medalRank: medalRank,
          size: size,
          showRank: showRank,
          isOnline: isOnline,
        );
      },
    );
  }
}
