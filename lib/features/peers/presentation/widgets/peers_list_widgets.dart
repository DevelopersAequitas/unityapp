import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/models/connection_model.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/widgets/shimmer/peer_list_shimmer.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:unity/models/chat_models.dart';

// ─────────────────────────────────────────────────────────────────────────────
// PEER LIST BODY
// ─────────────────────────────────────────────────────────────────────────────

/// Sliver list of [PeerListTile] items, including search-result mode,
/// shimmer loading, and infinite-scroll footer.
class PeersListBody extends StatelessWidget {
  final PeersLoaded state;
  final String searchQuery;
  final bool isSearchingUI;
  final String? currentUserId;

  const PeersListBody({
    super.key,
    required this.state,
    required this.searchQuery,
    required this.isSearchingUI,
    this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    final items = _resolveItems();

    if (isSearchingUI || (searchQuery.isNotEmpty && state.isSearching)) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: PeerListShimmer(itemCount: 5),
        ),
      );
    }

    if (items.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Text(
            'No peers found',
            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
          ),
        ),
      );
    }

    final connectedIds = state.connections.map((c) => c.id).toSet();
    final sentIds = state.sentRequests.map((r) => r.memberId).toSet();
    final followedIds = state.followedUserIds;

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          if (index >= items.length) {
            if (state.hasMoreDiscover && !state.isLoadingMore && searchQuery.isEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                context.read<PeersBloc>().add(LoadMoreDiscoverPeers());
              });
            }
            return state.isLoadingMore
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColor.primary,
                      ),
                    ),
                  )
                : const SizedBox.shrink();
          }

          final item = items[index];
          final String memberId = _memberId(item);
          final isConnected = connectedIds.contains(memberId);
          final isPending = sentIds.contains(memberId);
          final isFollowing = followedIds.contains(memberId);

          return Column(
            children: [
              PeerDetailsTile(
                member: item,
                isConnected: isConnected,
                isFollowing: isFollowing,
                connectButtonText: isPending ? 'Requested' : null,
                onTap: () {
                  final peersBloc = context.read<PeersBloc>();
                  final resolvedUserId = currentUserId ?? state.currentUserId;
                  if (resolvedUserId != null && memberId == resolvedUserId) {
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
                      builder: (_) => MemberProfileScreen(
                        memberId: memberId,
                        initialIsFollowing: isFollowing,
                        onConnectionStatusChanged: () {
                          peersBloc.add(
                            const LoadPeersData(forceRefresh: true),
                          );
                        },
                      ),
                    ),
                  );
                },
                onConnectTap: isPending
                    ? null
                    : () async {
                        await AccessControlService
                            .refreshFromServerIfPossible();
                        if (AccessControlService.isFreePeer) {
                          if (context.mounted) {
                            await showSubscriptionBottomSheet(context);
                          }
                          return;
                        }
                        if (!context.mounted) return;
                        context.read<ProfileBloc>().add(
                          ConnectUserEvent(memberId),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Connection request sent'),
                          ),
                        );
                        context.read<PeersBloc>().add(
                          SyncPeerStatusLocally(
                            memberId: memberId,
                            status: 'pending',
                          ),
                        );
                      },
                onMessageTap: () async {
                  await AccessControlService.refreshFromServerIfPossible();
                  if (AccessControlService.isFreePeer) {
                    if (context.mounted) {
                      await showSubscriptionBottomSheet(context);
                    }
                    return;
                  }
                  final chatService = ChatService();
                  // Extract known name/avatar from the item for profile photo fallback
                  String? peerName;
                  String? peerAvatarUrl;
                  try { peerName = item.displayName as String?; } catch (_) {}
                  try { peerAvatarUrl = item.profilePhotoUrl as String?; } catch (_) {}
                  try {
                    Chat chat;
                    try {
                      chat = await chatService.createOrGetChatWithUser(memberId);
                    } catch (_) {
                      await Future.delayed(const Duration(milliseconds: 800));
                      chat = await chatService.createOrGetChatWithUser(memberId);
                    }
                    // Patch otherUser avatar if API returned null
                    if (chat.otherUser != null &&
                        (chat.otherUser!.profilePhotoUrl == null ||
                            chat.otherUser!.profilePhotoUrl!.isEmpty) &&
                        (peerAvatarUrl != null && peerAvatarUrl.isNotEmpty)) {
                      chat = chat.copyWith(
                        otherUser: chat.otherUser!.copyWith(
                          profilePhotoUrl: peerAvatarUrl,
                          displayName: peerName ?? chat.otherUser!.displayName,
                        ),
                      );
                    } else if (chat.otherUser == null &&
                        (peerName != null || peerAvatarUrl != null)) {
                      chat = chat.copyWith(
                        otherUser: ChatUser(
                          id: memberId,
                          displayName: peerName ?? '',
                          profilePhotoUrl: peerAvatarUrl,
                        ),
                      );
                    }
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
              ),
              const Divider(
                height: 1,
                color: Color(0xFFF1F5F9),
                indent: 76,
              ),
            ],
          );
        },
        childCount: items.length + (state.hasMoreDiscover ? 1 : 0),
      ),
    );
  }

  bool _matchesQuery(dynamic item, String query) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return false;

    String? name;
    String? company;
    String? city;
    String? designation;
    String? category;

    if (item is Map) {
      name = (item['name'] ?? item['display_name'] ?? item['userName'] ?? item['fullName'])?.toString();
      company = (item['company_name'] ?? item['company'] ?? item['business_name'])?.toString();
      final c = item['city'] ?? item['city_name'];
      city = c is Map ? (c['name'] ?? c['city_name'])?.toString() : c?.toString();
      designation = (item['designation'] ?? item['position'])?.toString();
      category = (item['level4_category'] ?? item['category'])?.toString();
    } else {
      try { name = item.displayName; } catch (_) {}
      if (name == null) { try { name = item.name; } catch (_) {} }
      if (name == null) { try { name = item.fullName; } catch (_) {} }

      try { company = item.companyName; } catch (_) {}
      if (company == null) { try { company = item.company; } catch (_) {} }

      try { city = item.cityName; } catch (_) {}
      if (city == null) {
        try {
          final c = item.city;
          if (c is Map) {
            city = c['name']?.toString() ?? c['city_name']?.toString();
          } else if (c != null) {
            city = c.toString();
          }
        } catch (_) {}
      }
      if (city == null) { try { city = item.description; } catch (_) {} }

      try { designation = item.designation; } catch (_) {}
      if (designation == null) { try { designation = item.position; } catch (_) {} }
      if (designation == null) { try { designation = item.businessName; } catch (_) {} }

      try { category = item.category; } catch (_) {}
    }

    final n = (name ?? '').toLowerCase();
    final comp = (company ?? '').toLowerCase();
    final cit = (city ?? '').toLowerCase();
    final des = (designation ?? '').toLowerCase();
    final cat = (category ?? '').toLowerCase();

    return n.contains(q) ||
        comp.contains(q) ||
        cit.contains(q) ||
        des.contains(q) ||
        cat.contains(q);
  }

  List<dynamic> _resolveItems() {
    if (searchQuery.isNotEmpty) {
      final Map<String, dynamic> mergedMap = {};

      for (final item in state.searchResults) {
        final id = _memberId(item);
        if (id.isNotEmpty && id != currentUserId) {
          mergedMap[id] = item;
        }
      }

      void tryAdd(dynamic item) {
        if (item == null) return;
        final id = _memberId(item);
        if (id.isEmpty || id == currentUserId) return;
        if (mergedMap.containsKey(id)) return;

        if (_matchesQuery(item, searchQuery)) {
          mergedMap[id] = item;
        }
      }

      for (final item in state.connections) {
        tryAdd(item);
      }
      for (final item in state.incomingRequests) {
        tryAdd(item);
      }
      for (final item in state.sentRequests) {
        tryAdd(item);
      }
      for (final item in state.discoverMembers) {
        tryAdd(item);
      }

      return mergedMap.values.toList();
    }

    final excluded = <String?>{
      currentUserId,
      ...state.connections.map((c) => c.id),
      ...state.incomingRequests.map((r) => r.memberId),
      ...state.blockedUserIds,
    };
    final Set<String> seenIds = {};
    final List<dynamic> result = [];
    for (final m in state.discoverMembers) {
      if (m.id.isNotEmpty && !excluded.contains(m.id) && seenIds.add(m.id)) {
        result.add(m);
      }
    }
    return result;
  }

  String _memberId(dynamic item) {
    if (item is ConnectionModel) return item.id;
    if (item is ConnectionRequestModel) return item.memberId;
    if (item is SentRequestModel) return item.memberId;
    try {
      return item.id ?? '';
    } catch (_) {
      return '';
    }
  }
}


