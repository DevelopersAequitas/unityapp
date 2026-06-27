import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/peers/presentation/screens/matches_screen.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';

class HomeMatchSuggestions extends StatefulWidget {
  const HomeMatchSuggestions({super.key});

  @override
  State<HomeMatchSuggestions> createState() => _HomeMatchSuggestionsState();
}

class _HomeMatchSuggestionsState extends State<HomeMatchSuggestions> {
  int _startIndex = 0;
  bool _isLoaded = false;
  final Set<String> _dismissedIds = {};

  @override
  void initState() {
    super.initState();
    _loadAndRotateIndex();
  }

  Future<void> _loadAndRotateIndex() async {
    try {
      final peersBloc = context.read<PeersBloc>();
      final prefs = await SharedPreferences.getInstance();
      final lastIndex = prefs.getInt('home_match_suggestion_index') ?? -1;
      
      final peersState = peersBloc.state;
      if (peersState is PeersLoaded && peersState.matches.isNotEmpty) {
        final nextIndex = (lastIndex + 1) % peersState.matches.length;
        await prefs.setInt('home_match_suggestion_index', nextIndex);
        if (mounted) {
          setState(() {
            _startIndex = nextIndex;
            _isLoaded = true;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isLoaded = true;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoaded = true;
        });
      }
    }
  }

  void _navigateToMatches(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (newContext) => BlocProvider.value(
          value: context.read<PeersBloc>(),
          child: const MatchesScreen(),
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

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required Color bgColor,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: bgColor,
          shape: BoxShape.circle,
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Center(
            child: Icon(
              icon,
              color: color,
              size: 15,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded) return const SizedBox.shrink();

    return BlocBuilder<PeersBloc, PeersState>(
      builder: (context, state) {
        if (state is! PeersLoaded || state.matches.isEmpty) {
          return const SizedBox.shrink();
        }

        // Rotate list so a different person starts first on each launch
        final rotated = <MemberListItem>[];
        for (int i = 0; i < state.matches.length; i++) {
          final m = state.matches[(_startIndex + i) % state.matches.length];
          if (!_dismissedIds.contains(m.id)) {
            rotated.add(m);
          }
        }

        if (rotated.isEmpty) return const SizedBox.shrink();
        final suggested = rotated.take(5).toList();
        final connectedIds = state.connections.map((c) => c.id).toSet();
        final sentRequestIds = state.sentRequests.map((c) => c.memberId).toSet();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Suggested Matches',
                    style: AppTypography.headingMedium.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColor.textHeading,
                    ),
                  ),
                  TextButton(
                    onPressed: () => _navigateToMatches(context),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(50, 20),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'See All',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColor.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 170,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: suggested.length,
                itemBuilder: (context, index) {
                  final member = suggested[index];
                  final photoUrl = member.profilePhotoUrl;
                  final isConnected = connectedIds.contains(member.id);
                  final isPending = sentRequestIds.contains(member.id);

                  return Container(
                    width: 125,
                    margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 8,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: AppColor.cardBorder.withValues(alpha: 0.4),
                          width: 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          Positioned(
                            top: 2,
                            right: 2,
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _dismissedIds.add(member.id);
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(4.0),
                                child: Icon(
                                  Icons.close,
                                  size: 14,
                                  color: AppColor.textTertiary.withValues(alpha: 0.8),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(6, 12, 6, 8),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: AppColor.primary.withValues(alpha: 0.08),
                                  backgroundImage: photoUrl != null && photoUrl.isNotEmpty
                                      ? CachedNetworkImageProvider(photoUrl)
                                      : null,
                                  child: photoUrl == null || photoUrl.isEmpty
                                      ? const Icon(
                                          Icons.person_outline,
                                          color: AppColor.primary,
                                          size: 18,
                                        )
                                      : null,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  member.displayName,
                                  textAlign: TextAlign.center,
                                  style: AppTypography.bodySmall.copyWith(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColor.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  member.companyName ?? member.designation ?? '',
                                  textAlign: TextAlign.center,
                                  style: AppTypography.bodySmall.copyWith(
                                    fontSize: 9,
                                    color: AppColor.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  member.city ?? '',
                                  textAlign: TextAlign.center,
                                  style: AppTypography.bodySmall.copyWith(
                                    fontSize: 8.5,
                                    color: AppColor.textTertiary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _buildActionButton(
                                      icon: isConnected
                                          ? Icons.check
                                          : (isPending
                                              ? Icons.access_time_rounded
                                              : Iconsax.user_add),
                                      color: isPending
                                          ? AppColor.textTertiary
                                          : (isConnected
                                              ? Colors.green
                                              : AppColor.primary),
                                      bgColor: isPending
                                          ? Colors.grey.shade100
                                          : (isConnected
                                              ? Colors.green.withValues(alpha: 0.08)
                                              : AppColor.primary.withValues(alpha: 0.08)),
                                      onTap: isConnected || isPending
                                          ? null
                                          : () async {
                                              await AccessControlService.refreshFromServerIfPossible();
                                              if (AccessControlService.isFreePeer) {
                                                if (context.mounted) {
                                                  await showSubscriptionBottomSheet(context);
                                                }
                                                return;
                                              }
                                              if (!context.mounted) return;
                                              context.read<ProfileBloc>().add(ConnectUserEvent(member.id));
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(content: Text('Connection request sent')),
                                              );
                                              context.read<PeersBloc>().add(
                                                SyncPeerStatusLocally(
                                                  memberId: member.id,
                                                  status: 'pending',
                                                ),
                                              );
                                            },
                                    ),
                                    const SizedBox(width: 8),
                                    _buildActionButton(
                                      icon: Iconsax.message,
                                      color: isConnected ? AppColor.primary : AppColor.textTertiary,
                                      bgColor: isConnected
                                          ? AppColor.primary.withValues(alpha: 0.08)
                                          : Colors.grey.shade100,
                                      onTap: () => _openChat(context, member.id),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
