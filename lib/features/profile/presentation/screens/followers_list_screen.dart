import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/shared_widgets/error_state_view.dart';

class FollowersListScreen extends StatefulWidget {
  final String userId;
  final String userName;

  const FollowersListScreen({
    super.key,
    required this.userId,
    required this.userName,
  });

  @override
  State<FollowersListScreen> createState() => _FollowersListScreenState();
}

class _FollowersListScreenState extends State<FollowersListScreen> {
  @override
  void initState() {
    super.initState();
    // Trigger fetch when the screen opens only if not already cached
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = context.read<ProfileBloc>().state;
      final hasCachedFollowers = state is ProfileSuccess &&
          state.followers.isNotEmpty &&
          state.profile.id == widget.userId;

      if (!hasCachedFollowers) {
        context.read<ProfileBloc>().add(FetchFollowersEvent(widget.userId));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColor.screenGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const SharedAppBar(
          titleText: 'Followers',
          useRoundedCorners: false,
        ),
        body: BlocBuilder<ProfileBloc, ProfileState>(
          builder: (context, state) {
            if (state is ProfileLoading ||
                (state is ProfileSuccess &&
                    state.isLoadingFollowers &&
                    state.followers.isEmpty)) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is ProfileSuccess) {
              final followers = state.followers;

              if (followers.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Iconsax.user_tick,
                        size: 64,
                        color: AppColor.textTertiary.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No followers yet',
                        style: TextStyle(
                          color: AppColor.textTertiary,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  context.read<ProfileBloc>().add(
                    FetchFollowersEvent(widget.userId),
                  );
                },
                child: BlocBuilder<PeersBloc, PeersState>(
                  builder: (context, peersState) {
                    final followedUserIds = (peersState is PeersLoaded)
                        ? peersState.followedUserIds
                        : <String>{};
                    final connections = (peersState is PeersLoaded)
                        ? peersState.connections
                        : [];

                    return ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: followers.length,
                      separatorBuilder: (context, index) => const SizedBox.shrink(),
                      itemBuilder: (context, index) {
                        final follower = followers[index];
                        final user = follower.user;
                        final isFollowing = followedUserIds.contains(user.id);
                        final isConnected = connections.any((c) => c.id == user.id);

                        return PeerDetailsTile(
                          member: user,
                          isFollowing: isFollowing,
                          isConnected: isConnected,
                          onFollowTap: () {
                            if (isFollowing) {
                              context.read<PeersBloc>().add(UnfollowPeerEvent(user.id));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Unfollowed')),
                              );
                            } else {
                              context.read<PeersBloc>().add(FollowPeerEvent(user.id));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Following')),
                              );
                            }
                          },
                          onConnectTap: () async {
                            await AccessControlService.refreshFromServerIfPossible();
                            final bool isFree = AccessControlService.isFreePeer;
                            if (!context.mounted) return;
                            context.read<PeersBloc>().add(
                              SyncPeerStatusLocally(memberId: user.id, status: 'pending'),
                            );
                            context.read<ProfileBloc>().add(ConnectUserEvent(user.id));
                            if (isFree) {
                              Navigator.of(context).push(SubscriptionScreen.route());
                            }
                          },
                          onTap: () {
                            String? currentUserId;
                            try {
                              final peersState = context.read<PeersBloc>().state;
                              if (peersState is PeersLoaded) {
                                currentUserId = peersState.currentUserId;
                              }
                            } catch (_) {}
                            try {
                              if (currentUserId == null) {
                                final profileState = context.read<ProfileBloc>().state;
                                if (profileState is ProfileSuccess) {
                                  currentUserId = profileState.profile.id;
                                }
                              }
                            } catch (_) {}

                            if (currentUserId != null && user.id == currentUserId) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const ProfileScreen(isOwnProfile: true),
                                ),
                              );
                              return;
                            }

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MemberProfileScreen(
                                  memberId: user.id,
                                  initialIsFollowing: isFollowing,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              );
            }

            if (state is ProfileError) {
              return ErrorStateView(
                onRetry: () {
                  context.read<ProfileBloc>().add(FetchFollowersEvent(widget.userId));
                },
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
