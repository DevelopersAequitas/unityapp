import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/features/circles/data/datasources/circle_remote_data_source.dart';
import 'package:unity/features/circles/data/repositories_impl/circle_repository_impl.dart';
import 'package:unity/features/circles/domain/usecases/get_circle_members_usecase.dart';
import '../bloc/circle_members_bloc.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/screen/chat_screen.dart';

class CircleMembersScreen extends StatelessWidget {
  final String circleId;
  final bool isJoined;
  final String? title;

  const CircleMembersScreen({
    super.key,
    required this.circleId,
    required this.isJoined,
    this.title,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final repository = CircleRepositoryImpl(
          CircleRemoteDataSourceImpl(ApiService()),
        );
        return CircleMembersBloc(
          getCircleMembersUseCase: GetCircleMembersUseCase(repository),
        )..add(FetchCircleMembersEvent(circleId));
      },
      child: _CircleMembersView(
        circleId: circleId,
        isJoined: isJoined,
        title: title,
      ),
    );
  }
}

class _CircleMembersView extends StatefulWidget {
  final String circleId;
  final bool isJoined;
  final String? title;

  const _CircleMembersView({
    required this.circleId,
    required this.isJoined,
    this.title,
  });

  @override
  State<_CircleMembersView> createState() => _CircleMembersViewState();
}

class _CircleMembersViewState extends State<_CircleMembersView> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      context.read<CircleMembersBloc>().add(
        SearchCircleMembersEvent(_searchController.text),
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColor.screenGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: SharedAppBar(
          useRoundedCorners: false,
          isTransparent: true,
          centerTitle: false,
          titleText: _isSearching ? null : (widget.title ?? 'Peers'),
          title: _isSearching
              ? TextField(
                  controller: _searchController,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'Search peers...',
                    hintStyle: AppTypography.bodyMedium.copyWith(
                      color: AppColor.textTertiary,
                    ),
                    border: InputBorder.none,
                  ),
                  style: AppTypography.bodyMedium,
                )
              : null,
          actions: [
            IconButton(
              icon: Icon(
                _isSearching ? Icons.close : Iconsax.search_normal_1,
                color: Colors.black,
              ),
              onPressed: () {
                setState(() {
                  if (_isSearching) {
                    _isSearching = false;
                    _searchController.clear();
                  } else {
                    _isSearching = true;
                  }
                });
              },
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: BlocBuilder<CircleMembersBloc, CircleMembersState>(
                builder: (context, state) {
                  if (state is CircleMembersLoading) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (state is CircleMembersLoaded) {
                    if (state.filteredMembers.isEmpty) {
                      return Center(
                        child: Text(
                          'No members found',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColor.textTertiary,
                          ),
                        ),
                      );
                    }
                    return BlocBuilder<PeersBloc, PeersState>(
                      builder: (context, peersState) {
                        final currentUserId = (peersState is PeersLoaded)
                            ? peersState.currentUserId
                            : null;

                        return RefreshIndicator(
                          onRefresh: () async {
                            context.read<CircleMembersBloc>().add(
                              FetchCircleMembersEvent(widget.circleId),
                            );
                            context.read<PeersBloc>().add(
                              const LoadPeersData(forceRefresh: true),
                            );
                          },
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: state.filteredMembers.length,
                            separatorBuilder: (context, index) => Divider(
                              height: 1,
                              color: Colors.grey.shade100,
                              indent: 88,
                            ),
                            itemBuilder: (context, index) {
                              final member = state.filteredMembers[index];
                              final memberId = member.id;
                              final isConnected = (peersState is PeersLoaded) &&
                                  peersState.connections.any((c) => c.id == memberId);
                              final isPending = (peersState is PeersLoaded) &&
                                  peersState.sentRequests.any((r) => r.memberId == memberId);
                              final isFollowing = (peersState is PeersLoaded) &&
                                  peersState.followedUserIds.contains(memberId);

                              return PeerDetailsTile(
                                member: member,
                                isConnected: isConnected,
                                isFollowing: isFollowing,
                                connectButtonText: isPending ? 'Requested' : null,
                                action: memberId == currentUserId ? const SizedBox.shrink() : null,
                                onTap: () {
                                  if (member.id == currentUserId) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => const ProfileScreen(
                                          isOwnProfile: true,
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  if (!widget.isJoined) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Join the circle to view member profiles.',
                                        ),
                                        backgroundColor:
                                            AppColor.buttonbackgroundcolor,
                                      ),
                                    );
                                    return;
                                  }
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => MemberProfileScreen(
                                        memberId: member.id,
                                      ),
                                    ),
                                  );
                                },
                                onConnectTap: isPending
                                    ? null
                                    : () async {
                                        await AccessControlService
                                            .refreshFromServerIfPossible();
                                        final bool isFree = AccessControlService.isFreePeer;
                                        if (!context.mounted) return;
                                        context.read<ProfileBloc>().add(
                                          ConnectUserEvent(memberId),
                                        );
                                        context.read<PeersBloc>().add(
                                          SyncPeerStatusLocally(
                                            memberId: memberId,
                                            status: 'pending',
                                          ),
                                        );
                                        if (isFree) {
                                          Navigator.push(context, SubscriptionScreen.route());
                                        } else {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text('Connection request sent'),
                                            ),
                                          );
                                        }
                                      },
                                onMessageTap: () async {
                                  try {
                                    await AccessControlService.refreshFromServerIfPossible();
                                    if (AccessControlService.isFreePeer) {
                                      if (context.mounted) {
                                        await showSubscriptionBottomSheet(context);
                                      }
                                      return;
                                    }
                                    final chat = await ChatService()
                                        .createOrGetChatWithUser(memberId);
                                    if (context.mounted) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ChatScreen(chat: chat),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Error: $e')),
                                      );
                                    }
                                  }
                                },
                              );
                            },
                          ),
                        );
                      },
                    );
                  } else if (state is CircleMembersError) {
                    return Center(child: Text(state.message));
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
