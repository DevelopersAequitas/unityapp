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
import 'package:unity/services/chat_service.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';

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

  @override
  void initState() {
    super.initState();
    final peersState = context.read<PeersBloc>().state;
    final currentUserId = (peersState is PeersLoaded)
        ? peersState.currentUserId
        : null;
    _filteredItems = widget.items.where((item) {
      final memberId = _getProp(item, 'id');
      return memberId != currentUserId;
    }).toList();
  }

  void _filterItems(String query) {
    final peersState = context.read<PeersBloc>().state;
    final currentUserId = (peersState is PeersLoaded)
        ? peersState.currentUserId
        : null;
    setState(() {
      if (query.isEmpty) {
        _filteredItems = widget.items.where((item) {
          final memberId = _getProp(item, 'id');
          return memberId != currentUserId;
        }).toList();
      } else {
        final q = query.toLowerCase();
        _filteredItems = widget.items.where((item) {
          final memberId = _getProp(item, 'id');
          if (memberId == currentUserId) return false;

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
      return null;
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFDDE4FF), Color(0xFFFFF1F1)],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: SharedAppBar(
          // isTransparent: true,
          useRoundedCorners: false,
          titleText: _isSearching ? null : widget.title,
          title: _isSearching
              ? TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: AppTypography.bodyLarge.copyWith(
                    color: AppColor.textPrimary,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Search...',
                    border: InputBorder.none,
                  ),
                  onChanged: _filterItems,
                )
              : null,
          actions: [
            IconButton(
              icon: Icon(
                _isSearching ? Iconsax.close_circle : Iconsax.search_normal_1,
                color: AppColor.textPrimary,
              ),
              onPressed: () {
                setState(() {
                  if (_isSearching) {
                    _searchController.clear();
                    _filterItems('');
                    _isSearching = false;
                  } else {
                    _isSearching = true;
                  }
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
                final currentUserId = state.currentUserId;
                // Update based on which list we are showing
                if (widget.title == 'Incoming Requests') {
                  final oldLength = _filteredItems.length;
                  _filteredItems = state.incomingRequests.where((item) {
                    final memberId = _getProp(item, 'id');
                    return memberId != currentUserId;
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
                  _filteredItems = state.connections.where((item) {
                    final memberId = _getProp(item, 'id');
                    return memberId != currentUserId;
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
                      memberId = item.id;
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
                      onFollowTap: isFollowing
                          ? null
                          : () {
                              context.read<PeersBloc>().add(FollowPeerEvent(memberId));
                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(const SnackBar(content: Text('Following')));
                            },
                      connectButtonText: widget.title == 'My Connections'
                          ? 'Message'
                          : 'Connect',
                      onConnectTap: widget.title == 'My Connections'
                          ? () => _openChat(context, memberId)
                          : null,
                      onViewProfileTap: () {
                        // Navigate to profile
                        final bool? isFollowing = (state is PeersLoaded)
                            ? state.followedUserIds.contains(memberId)
                            : null;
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
                      showActionOnRight: true,
                      action: item is ConnectionRequestModel
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _buildCircularButton(
                                  icon: Icons.check,
                                  color: const Color(0xFF10B981),
                                  bgColor: const Color(0xFFEFFDF5),
                                  onTap: () async {
                                    await AccessControlService.refreshFromServerIfPossible();
                                    if (AccessControlService.isFreePeer) {
                                      if (context.mounted) {
                                        await showSubscriptionBottomSheet(context);
                                      }
                                      return;
                                    }
                                    if (!context.mounted) return;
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
                                    await AccessControlService.refreshFromServerIfPossible();
                                    if (AccessControlService.isFreePeer) {
                                      if (context.mounted) {
                                        await showSubscriptionBottomSheet(context);
                                      }
                                      return;
                                    }
                                    if (!context.mounted) return;
                                    setState(() {
                                      _filteredItems.remove(item);
                                    });
                                    context.read<PeersBloc>().add(
                                      DeclineConnectionRequestEvent(item.id),
                                    );
                                  },
                                ),
                              ],
                            )
                          : null,
                      onTap: () {
                        final bool? isFollowing = (state is PeersLoaded)
                            ? state.followedUserIds.contains(memberId)
                            : null;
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

  Future<void> _openChat(BuildContext context, String memberId) async {
    try {
      final chatService = ChatService();
      final chat = await chatService.createOrGetChatWithUser(memberId);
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
