import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/models/connection_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/models/chat_models.dart';

class PeersListScreen extends StatefulWidget {
  final String title;
  final List<dynamic> items;
  const PeersListScreen({super.key, required this.title, required this.items});

  @override
  State<PeersListScreen> createState() => _PeersListScreenState();
}

class _PeersListScreenState extends State<PeersListScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  late List<dynamic> _filteredItems;
  String? _resolvedCurrentUserId;

  bool _isBlocked(dynamic item) {
    final name = (_getProp(item, 'displayName') ?? _getProp(item, 'name') ?? '').toString();
    final clean = name.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    return clean.contains('peersglobal');
  }

  @override
  void initState() {
    super.initState();
    final peersState = context.read<PeersBloc>().state;
    _resolvedCurrentUserId = (peersState is PeersLoaded) ? peersState.currentUserId : null;
    final Set<String> seenIds = {};
    _filteredItems = widget.items.where((item) {
      final memberId = _getProp(item, 'id')?.toString();
      if (memberId == null || memberId.isEmpty || memberId == _resolvedCurrentUserId) return false;
      if (_isBlocked(item)) return false;
      return seenIds.add(memberId);
    }).toList();
    _resolveCurrentUserIdAndFilter();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final peersBloc = context.read<PeersBloc>();
        if (peersBloc.state is PeersInitial || peersBloc.state is PeersError) {
          peersBloc.add(const LoadPeersData(forceRefresh: false));
        }
      }
    });
  }

  Future<void> _resolveCurrentUserIdAndFilter() async {
    if (_resolvedCurrentUserId == null || _resolvedCurrentUserId!.isEmpty) {
      try {
        final id = await AuthStorage().getUserId();
        if (id != null && id.isNotEmpty) {
          _resolvedCurrentUserId = id;
          if (mounted) {
            final Set<String> seenIds = {};
            setState(() {
              _filteredItems = widget.items.where((item) {
                final memberId = _getProp(item, 'id')?.toString();
                if (memberId == null || memberId.isEmpty || memberId == _resolvedCurrentUserId) return false;
                if (_isBlocked(item)) return false;
                return seenIds.add(memberId);
              }).toList();
            });
          }
        }
      } catch (_) {}
    }
  }

  void _filterItems(String query) {
    final currentUserId = _resolvedCurrentUserId;
    final Set<String> seenIds = {};
    setState(() {
      if (query.isEmpty) {
        _filteredItems = widget.items.where((item) {
          final memberId = _getProp(item, 'id')?.toString();
          if (memberId == null || memberId.isEmpty || memberId == currentUserId) return false;
          if (_isBlocked(item)) return false;
          return seenIds.add(memberId);
        }).toList();
      } else {
        final q = query.toLowerCase();
        _filteredItems = widget.items.where((item) {
          final memberId = _getProp(item, 'id')?.toString();
          if (memberId == null || memberId.isEmpty || memberId == currentUserId) return false;
          if (_isBlocked(item)) return false;
          if (!seenIds.add(memberId)) return false;

          final name =
              (_getProp(item, 'displayName') ?? _getProp(item, 'name') ?? '')
                  .toString()
                  .toLowerCase();
          final company = (_getProp(item, 'companyName') ?? '')
              .toString()
              .toLowerCase();
          final city = (_getProp(item, 'cityName') ?? '')
              .toString()
              .toLowerCase();
          return name.contains(q) || company.contains(q) || city.contains(q);
        }).toList();
      }
    });
  }

  dynamic _getProp(dynamic obj, String propName) {
    try {
      if (obj == null) return null;
      if (obj is Map) {
        final user =
            (obj['user'] is Map) ? obj['user'] as Map<dynamic, dynamic> : null;
        if (propName == 'displayName') {
          return user?['name'] ??
              user?['display_name'] ??
              obj['name'] ??
              obj['display_name'] ??
              obj['full_name'];
        }
        if (propName == 'name') {
          return user?['name'] ??
              user?['display_name'] ??
              obj['name'] ??
              obj['display_name'] ??
              obj['full_name'];
        }
        if (propName == 'companyName') {
          return user?['company_name'] ??
              obj['company_name'] ??
              obj['company'];
        }
        if (propName == 'designation') {
          return user?['designation'] ??
              user?['position'] ??
              obj['designation'] ??
              obj['position'] ??
              obj['headline'];
        }
        if (propName == 'cityName') {
          return user?['city_name'] ??
              user?['city'] ??
              user?['description'] ??
              obj['city_name'] ??
              obj['city'] ??
              obj['description'] ??
              obj['location'];
        }
        if (propName == 'id') {
          return user?['uuid'] ??
              user?['id'] ??
              obj['uuid'] ??
              obj['id'] ??
              obj['memberId'];
        }
        return user?[propName] ?? obj[propName];
      }

      if (propName == 'displayName') {
        try {
          return obj.displayName;
        } catch (_) {
          try {
            return obj.name;
          } catch (_) {
            try {
              return obj.fullName;
            } catch (_) {
              return null;
            }
          }
        }
      }
      if (propName == 'name') {
        try {
          return obj.name;
        } catch (_) {
          try {
            return obj.displayName;
          } catch (_) {
            return null;
          }
        }
      }
      if (propName == 'companyName') {
        try {
          return obj.companyName;
        } catch (_) {
          try {
            return obj.company;
          } catch (_) {
            return null;
          }
        }
      }
      if (propName == 'designation') {
        try {
          return obj.designation;
        } catch (_) {
          try {
            return obj.position;
          } catch (_) {
            return null;
          }
        }
      }
      if (propName == 'cityName') {
        try {
          return obj.cityName;
        } catch (_) {
          try {
            return obj.city;
          } catch (_) {
            try {
              return obj.description;
            } catch (_) {
              return null;
            }
          }
        }
      }
      if (propName == 'id') {
        try {
          return obj.id;
        } catch (_) {
          try {
            return obj.memberId;
          } catch (_) {
            return null;
          }
        }
      }
      if (propName == 'profileMatch') {
        try {
          return obj.profileMatch;
        } catch (_) {
          return null;
        }
      }
      if (propName == 'profilePhotoUrl') {
        try {
          return obj.profilePhotoUrl;
        } catch (_) {
          try {
            return obj.avatar;
          } catch (_) {
            return null;
          }
        }
      }
      return null;
    } catch (e) {
      return null;
    }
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
          // isTransparent: true,
          useRoundedCorners: false,
          titleText: _isSearching ? null : widget.title,
          title: _isSearching
              ? Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFF1F5F9),
                      width: 1.2,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      const Icon(
                        Iconsax.search_normal_1,
                        color: Colors.grey,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          autofocus: true,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF1E293B),
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Search...',
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 8),
                          ),
                          onChanged: _filterItems,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _searchController.clear();
                            _filterItems('');
                            _isSearching = false;
                          });
                        },
                        child: const Icon(
                          Icons.close,
                          color: Colors.grey,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                )
              : null,
          actions: _isSearching
              ? null
              : [
                  IconButton(
                    icon: const Icon(
                      Iconsax.search_normal_1,
                      color: Color(0xFF64748B),
                      size: 20,
                    ),
                    onPressed: () {
                      setState(() {
                        _isSearching = true;
                      });
                    },
                  ),
                ],
        ),
        body: BlocListener<PeersBloc, PeersState>(
          listener: (context, state) {
            if (state is PeersLoaded) {
              if (state.errorMessage != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.errorMessage!),
                    backgroundColor: Colors.red,
                  ),
                );
              }
              setState(() {
                if (state.currentUserId != null && state.currentUserId!.isNotEmpty) {
                  _resolvedCurrentUserId = state.currentUserId;
                }
                final currentUserId = _resolvedCurrentUserId;
                // Update based on which list we are showing
                if (widget.title == 'Incoming Requests') {
                  final oldLength = _filteredItems.length;
                  final Set<String> seenIds = {};
                  _filteredItems = state.incomingRequests.where((item) {
                    final memberId = _getProp(item, 'id')?.toString();
                    if (memberId == null || memberId.isEmpty || memberId == currentUserId) return false;
                    return seenIds.add(memberId);
                  }).toList();
                  if (oldLength > _filteredItems.length) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Request processed successfully'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } else if (widget.title == 'My Connections') {
                  final Set<String> seenIds = {};
                  _filteredItems = state.connections.where((item) {
                    final memberId = _getProp(item, 'id')?.toString();
                    if (memberId == null || memberId.isEmpty || memberId == currentUserId) return false;
                    return seenIds.add(memberId);
                  }).toList();
                }
                // Re-apply search filter if searching
                if (_isSearching && _searchController.text.isNotEmpty) {
                  _filterItems(_searchController.text);
                }
              });
            }
          },
          child: BlocBuilder<PeersBloc, PeersState>(
            builder: (context, state) {
              if (_filteredItems.isEmpty) {
                if (state is PeersLoading || state is PeersInitial) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: AppColor.primary,
                    ),
                  );
                }
                return Center(
                  child: Text(
                    'No items found',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColor.textSecondary,
                    ),
                  ),
                );
              }
              return RefreshIndicator(
                color: AppColor.primary,
                onRefresh: () async {
                  context.read<PeersBloc>().add(
                    const LoadPeersData(forceRefresh: true),
                  );
                },
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: _filteredItems.length,
                  itemBuilder: (itemContext, index) {
                    final item = _filteredItems[index];
                    String memberId = '';
                    if (item is ConnectionModel) {
                      memberId = item.id;
                    } else if (item is ConnectionRequestModel) {
                      memberId = item.memberId;
                    } else if (item is SentRequestModel) {
                      memberId = item.memberId;
                    } else {
                      memberId = _getProp(item, 'id') ?? '';
                    }

                    // final profileMatch =
                    //     _getProp(item, 'profileMatch') as ProfileMatchModel?;

                    final isConnected =
                        widget.title == 'My Connections' ||
                        ((state is PeersLoaded) &&
                            state.connections.any((c) => c.id == memberId));

                    final isFollowing = (state is PeersLoaded) &&
                        state.followedUserIds.contains(memberId);

                    return PeerDetailsTile(
                      member: item,
                      isConnected: isConnected,
                      isFollowing: isFollowing,
                      onMessageTap: () => _openChat(
                        context,
                        memberId,
                        peerName: _getProp(item, 'displayName') as String?,
                        peerAvatarUrl: _getProp(item, 'profilePhotoUrl') as String?,
                      ),
                      onTap: () {
                        final bool? isFollowing = (state is PeersLoaded)
                            ? state.followedUserIds.contains(memberId)
                            : null;
                        final peersState = context.read<PeersBloc>().state;
                        final currentUserId = _resolvedCurrentUserId ??
                            ((peersState is PeersLoaded) ? peersState.currentUserId : null);
                        if (currentUserId != null && memberId == currentUserId) {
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
                              memberId: memberId,
                              initialIsFollowing: isFollowing,
                            ),
                          ),
                        );
                      },
                      action: item is ConnectionRequestModel
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _buildCircularButton(
                                  icon: Icons.check,
                                  color: const Color(0xFF10B981),
                                  bgColor: const Color(0xFFEFFDF5),
                                  onTap: () async {
                                    setState(() {
                                      _filteredItems.remove(item);
                                    });
                                    context.read<PeersBloc>().add(
                                      AcceptConnectionRequestEvent(
                                        requestId: item.id,
                                        requesterId: item.memberId,
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 8),
                                _buildCircularButton(
                                  icon: Icons.close,
                                  color: const Color(0xFFEF4444),
                                  bgColor: const Color(0xFFFFF5F5),
                                  onTap: () async {
                                    setState(() {
                                      _filteredItems.remove(item);
                                    });
                                    context.read<PeersBloc>().add(
                                      DeclineConnectionRequestEvent(item.memberId),
                                    );
                                  },
                                ),
                              ],
                            )
                          : null,
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _openChat(
    BuildContext context,
    String memberId, {
    String? peerName,
    String? peerAvatarUrl,
  }) async {
    try {
      await AccessControlService.refreshFromServerIfPossible();
      if (AccessControlService.isFreePeer) {
        if (context.mounted) {
          await showSubscriptionBottomSheet(context);
        }
        return;
      }
      final chatService = ChatService();
      Chat chat;
      try {
        chat = await chatService.createOrGetChatWithUser(memberId);
      } catch (_) {
        await Future.delayed(const Duration(milliseconds: 800));
        chat = await chatService.createOrGetChatWithUser(memberId);
      }
      // Patch otherUser with known avatar/name if API returned null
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
          MaterialPageRoute(builder: (context) => ChatScreen(chat: chat)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error opening chat: $e')));
      }
    }
  }

  Widget _buildCircularButton({
    required IconData icon,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        width: 34,
        height: 34,
        decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Center(child: Icon(icon, color: color, size: 16)),
        ),
      ),
    );
  }
}
