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
    _filteredItems = widget.items;
  }

  void _filterItems(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredItems = widget.items;
      } else {
        final q = query.toLowerCase();
        _filteredItems = widget.items.where((item) {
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
            return null;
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
          isTransparent: true,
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
                // Update based on which list we are showing
                if (widget.title == 'Incoming Requests') {
                  final oldLength = _filteredItems.length;
                  _filteredItems = state.incomingRequests;
                  if (oldLength > _filteredItems.length) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Request processed successfully'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } else if (widget.title == 'My Connections') {
                  _filteredItems = state.connections;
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
              return ListView.builder(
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

                  return PeerDetailsTile(
                    member: item,
                    showRank: false,
                    action: item is ConnectionRequestModel
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Iconsax.tick_circle,
                                  color: Colors.green,
                                ),
                                onPressed: () {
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
                                constraints: const BoxConstraints(),
                                padding: const EdgeInsets.all(4),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Iconsax.close_circle,
                                  color: Colors.red,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _filteredItems.remove(item);
                                  });
                                  context.read<PeersBloc>().add(
                                    DeclineConnectionRequestEvent(item.id),
                                  );
                                },
                                constraints: const BoxConstraints(),
                                padding: const EdgeInsets.all(4),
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
              );
            },
          ),
        ),
      ),
    );
  }
}
