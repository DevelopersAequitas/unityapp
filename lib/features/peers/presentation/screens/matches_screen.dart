import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:appinio_swiper/appinio_swiper.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});

  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  final AppinioSwiperController _swiperController = AppinioSwiperController();
  bool _showTutorial = false;
  int _currentIndex = 0;

  // Debug flag to test/preview the tutorial overlay.
  // Set to true to force show on every screen load, false for standard persistence.
  static const bool _debugTutorial = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = 0;
    _checkTutorial();

    // Auto-load peers data on screen entry to ensure we have fresh data
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<PeersBloc>().add(const LoadPeersData(forceRefresh: true));
      }
    });
  }

  @override
  void dispose() {
    try {
      ScaffoldMessenger.of(context).clearSnackBars();
    } catch (_) {}
    super.dispose();
  }

  Future<void> _checkTutorial() async {
    if (_debugTutorial) {
      setState(() {
        _showTutorial = true;
      });
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool('seen_matches_tutorial') ?? false;
    if (!seen) {
      setState(() {
        _showTutorial = true;
      });
      await prefs.setBool('seen_matches_tutorial', true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF8FAFF), Color(0xFFFFF5F5)],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: SharedAppBar(
          titleText: 'Discovery',
          // isTransparent: true,
          useRoundedCorners: false,
          // actions: [
          //   BlocBuilder<PeersBloc, PeersState>(
          //     builder: (context, state) {
          //       if (state is PeersLoaded && state.matches.isNotEmpty) {
          //         return Container(
          //           margin: const EdgeInsets.only(right: 16),
          //           padding: const EdgeInsets.symmetric(
          //             horizontal: 12,
          //             vertical: 6,
          //           ),
          //           decoration: BoxDecoration(
          //             color: AppColor.primary.withValues(alpha: 0.1),
          //             borderRadius: BorderRadius.circular(20),
          //             border: Border.all(
          //               color: AppColor.primary.withValues(alpha: 0.2),
          //             ),
          //           ),
          //           child: Row(
          //             children: [
          //               Icon(
          //                 Iconsax.heart5,
          //                 size: 14,
          //                 color: AppColor.primary,
          //               ),
          //               const SizedBox(width: 4),
          //               Text(
          //                 '${state.matches.length >= 10 ? '10+' : state.matches.length} Matches',
          //                 style: AppTypography.bodySmall.copyWith(
          //                   color: AppColor.primary,
          //                   fontWeight: FontWeight.bold,
          //                 ),
          //               ),
          //             ],
          //           ),
          //         ).animate().fadeIn().scale();
          //       }
          //       return const SizedBox.shrink();
          //     },
          //   ),
          // ],
        ),
        body: Stack(
          children: [
            BlocBuilder<PeersBloc, PeersState>(
              builder: (context, state) {
                if (state is PeersLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is PeersError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.cloud_off_rounded, size: 64, color: AppColor.textSecondary),
                          const SizedBox(height: 16),
                          Text(
                            'Failed to load matches: ${state.message}',
                            style: AppTypography.body,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: () {
                              context.read<PeersBloc>().add(const LoadPeersData(forceRefresh: true));
                            },
                            icon: const Icon(Icons.refresh, color: Colors.white),
                            label: const Text('Try Again'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.primary,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                if (state is PeersLoaded) {
                  final matches = state.matches.where((m) {
                    String? currentId = state.currentUserId;
                    if (currentId == null || currentId.isEmpty) {
                      final profileState = context.read<ProfileBloc>().state;
                      if (profileState is ProfileSuccess) {
                        currentId = profileState.profile.id;
                      }
                    }
                    return m.id != currentId;
                  }).toList();
                  if (matches.isEmpty) {
                    return _buildEmptyState();
                  }

                  return Column(
                    children: [
                      const SizedBox(height: 10),
                      Expanded(
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: 0.68,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 0,
                              ),
                              child: AppinioSwiper(
                                controller: _swiperController,
                                cardCount: matches.length,
                                loop: true,
                                backgroundCardCount: 3,
                                backgroundCardScale: 0.9,
                                swipeOptions: const SwipeOptions.only(
                                  left: true,
                                  right: true,
                                  up: false,
                                  down: false,
                                ),
                                cardBuilder: (context, index) {
                                  return _buildMatchCard(matches[index % matches.length]);
                                },
                                onSwipeEnd:
                                    (previousIndex, targetIndex, activity) {
                                      _currentIndex = targetIndex;
                                      if (activity is Swipe) {
                                        final member = matches[previousIndex % matches.length];
                                        if (activity.direction ==
                                            AxisDirection.right) {
                                          _onAccept(member.id);
                                        } else if (activity.direction ==
                                            AxisDirection.left) {
                                          _onRemove(member.id);
                                        }
                                      }
                                    },
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      _buildActionButtons(matches),
                      const SizedBox(height: 45),
                    ],
                  );
                }
                return const SizedBox.shrink();
              },
            ),
            if (_showTutorial) _buildTutorialOverlay(),
          ],
        ),
      ),
    );
  }



  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Iconsax.people, size: 80, color: AppColor.textSecondary),
          const SizedBox(height: 16),
          Text(
            'No matches found yet',
            style: AppTypography.h3.copyWith(color: AppColor.textPrimary),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48),
            child: Text(
              'Try updating your profile interests to find more peers!',
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColor.textSecondary,
              ),
            ),
          ),
        ],
      ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.1),
    );
  }

  void _onAccept(String memberId) async {
    await AccessControlService.refreshFromServerIfPossible();
    final bool isFree = AccessControlService.isFreePeer;
    if (!mounted) return;

    final peersState = context.read<PeersBloc>().state;
    bool alreadySent = false;
    if (peersState is PeersLoaded) {
      alreadySent = peersState.sentRequests.any((r) => r.memberId == memberId);
    }

    if (alreadySent) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Connection request already sent!'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColor.primary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    context.read<ProfileBloc>().add(ConnectUserEvent(memberId));
    context.read<PeersBloc>().add(
      SyncPeerStatusLocally(memberId: memberId, status: 'pending'),
    );
    if (isFree) {
      Navigator.of(context).push(SubscriptionScreen.route());
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Connection request sent!'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColor.primary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  void _onRemove(String memberId) async {
    await AccessControlService.refreshFromServerIfPossible();
    if (!mounted) return;
    if (AccessControlService.isFreePeer) {
      showSubscriptionBottomSheet(context);
      return;
    }
    context.read<PeersBloc>().add(DismissMatchEvent(memberId));
  }

  Widget _buildMatchCard(MemberListItem member) {
    final int matchPercentage = member.profileMatch?.percentage ?? 0;
    final peersState = context.read<PeersBloc>().state;
    bool isPending = false;
    if (peersState is PeersLoaded) {
      isPending = peersState.sentRequests.any((r) => r.memberId == member.id);
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top portion: Image inside a Stack
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    child:
                        member.profilePhotoUrl != null &&
                            member.profilePhotoUrl!.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: member.profilePhotoUrl!,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: Colors.grey[100],
                              child: const Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) =>
                                _buildPlaceholderImage(member),
                          )
                        : _buildPlaceholderImage(member),
                  ),
                ),
                // Top-right match percentage badge
                Positioned(
                  top: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.bolt,
                          color: AppColor.textPrimary,
                          size: 18,
                        ),
                        Text(
                          '$matchPercentage%',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColor.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isPending)
                  Positioned(
                    top: 16,
                    left: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColor.primary,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_outline,
                            color: Colors.white,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Request Sent',
                            style: AppTypography.bodySmall.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Bottom portion: Details panel
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name & Reward Points Star
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        member.displayName.toUpperCase(),
                        style: TextStyle(
                          color: AppColor.textPrimary,
                          fontWeight: FontWeight.w500,
                          fontSize: 16,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(Icons.person, color: AppColor.primary, size: 18),
                    const SizedBox(width: 4),
                    Text(
                      (member.lifeImpactedCount ?? 0).toString(),
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColor.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 0),
                // City / Location
                Text(
                  member.city ?? '',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColor.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),

                // Job/Designation Info Container
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F3F9),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      // Square grey icon container
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.business,
                            color: Colors.grey,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Role & Company text
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              member.companyName?.toUpperCase() ?? '',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColor.textPrimary,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            RichText(
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text:
                                        member.designation?.toUpperCase() ?? '',
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: AppColor.textSecondary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  TextSpan(
                                    text: member.category != null
                                        ? ', ${member.category}'
                                        : '',
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: AppColor.textSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // const SizedBox(height: 12),

                // // Bio / Description Greeting
                // Text(
                //   'Hello, I am ${member.displayName.toUpperCase()}.',
                //   style: AppTypography.bodyMedium.copyWith(
                //     color: AppColor.textSecondary,
                //   ),
                //   maxLines: 2,
                //   overflow: TextOverflow.ellipsis,
                // ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderImage(MemberListItem member) {
    String initials = '';
    final names = member.displayName.trim().split(' ');
    if (names.isNotEmpty && names[0].isNotEmpty) {
      initials += names[0][0].toUpperCase();
      if (names.length > 1 && names[names.length - 1].isNotEmpty) {
        initials += names[names.length - 1][0].toUpperCase();
      }
    }

    return Container(
      color: AppColor.primary.withValues(alpha: 0.1),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              initials,
              style: AppTypography.h1.copyWith(
                color: AppColor.primary,
                fontSize: 60,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'No Profile Image',
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.primary.withValues(alpha: 0.6),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(List<MemberListItem> matches) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildActionButton(
          icon: Icons.close,
          backgroundColor: const Color(0xFFFF3548), // vibrant premium red
          iconColor: Colors.white,
          onTap: () => _swiperController.swipeLeft(),
        ),
        const SizedBox(width: 32),
        _buildActionButton(
          icon: Iconsax.user_add,
          backgroundColor: const Color(0xFF1B3F9E), // vibrant deep blue
          iconColor: Colors.white,
          onTap: () {
            if (_currentIndex < matches.length) {
              final member = matches[_currentIndex];
              final peersState = context.read<PeersBloc>().state;
              bool alreadySent = false;
              if (peersState is PeersLoaded) {
                alreadySent = peersState.sentRequests.any((r) => r.memberId == member.id);
              }
              if (alreadySent) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Connection request already sent!'),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: AppColor.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                );
                return;
              }
            }
            _swiperController.swipeRight();
          },
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color backgroundColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 64,
        width: 64,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: backgroundColor.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(child: Icon(icon, color: iconColor, size: 28)),
      ),
    );
  }

  Widget _buildSwipingCardsAnimation() {
    return SizedBox(
      height: 200,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background Glow
          Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColor.primary.withValues(alpha: 0.15),
                ),
              )
              .animate(onPlay: (controller) => controller.repeat(reverse: true))
              .scale(
                begin: const Offset(0.8, 0.8),
                end: const Offset(1.2, 1.2),
                duration: 2.seconds,
              )
              .blur(begin: const Offset(10, 10), end: const Offset(20, 20)),

          // Left card (being swiped out)
          Positioned(
                left: 40,
                child: Transform.rotate(
                  angle: -0.2,
                  child: Container(
                    width: 90,
                    height: 130,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white24, width: 1.5),
                    ),
                    child: const Center(
                      child: Icon(
                        Iconsax.close_circle,
                        color: Colors.redAccent,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              )
              .animate(onPlay: (controller) => controller.repeat())
              .slideX(
                begin: 0,
                end: -0.5,
                duration: 2.seconds,
                curve: Curves.easeInOut,
              )
              .fadeOut(duration: 2.seconds),

          // Right card (being swiped out)
          Positioned(
                right: 40,
                child: Transform.rotate(
                  angle: 0.2,
                  child: Container(
                    width: 90,
                    height: 130,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white24, width: 1.5),
                    ),
                    child: Center(
                      child: Icon(
                        Iconsax.user_add,
                        color: AppColor.primary,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              )
              .animate(onPlay: (controller) => controller.repeat())
              .slideX(
                begin: 0,
                end: 0.5,
                delay: 1.seconds,
                duration: 2.seconds,
                curve: Curves.easeInOut,
              )
              .fadeOut(delay: 1.seconds, duration: 2.seconds),

          // Center static card
          Container(
            width: 100,
            height: 140,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white54, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 15,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: const Center(
              child: Icon(Iconsax.heart5, color: Colors.orange, size: 40),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTutorialOverlay() {
    return GestureDetector(
      onTap: () => setState(() => _showTutorial = false),
      child: Container(
        color: Colors.black.withValues(alpha: 0.8),
        width: double.infinity,
        height: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            //  Lottie.network(
            //   'https://assets9.lottiefiles.com/packages/lf20_m6cuL6.json',
            //   height: 200,
            //   errorBuilder: (context, error, stackTrace) => const Icon(
            //     Iconsax.info_circle,
            //     color: Colors.white,
            //     size: 64,
            //   ),
            // ),
            _buildSwipingCardsAnimation(),
            const SizedBox(height: 32),
            Text(
              'Find Your Perfect Match',
              style: AppTypography.h1.copyWith(color: Colors.white),
            ).animate().fadeIn().slideY(begin: 0.2),
            const SizedBox(height: 48),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildTutorialItem(
                    icon: Iconsax.arrow_left,
                    label: 'Swipe Left\nto Skip',
                    color: Colors.red,
                  ),
                  _buildTutorialItem(
                    icon: Iconsax.arrow_right,
                    label: 'Swipe Right\nto Connect',
                    color: AppColor.primary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 64),
            ElevatedButton(
              onPressed: () => setState(() => _showTutorial = false),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 60,
                  vertical: 18,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(35),
                ),
                elevation: 10,
                shadowColor: AppColor.primary.withValues(alpha: 0.4),
              ),
              child: const Text(
                'Start Connecting',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ).animate().scale(delay: 500.ms),
          ],
        ),
      ),
    );
  }

  Widget _buildTutorialItem({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
          ),
          child: Icon(icon, color: Colors.white, size: 32),
        ),
        const SizedBox(height: 16),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    ).animate().fadeIn(delay: 300.ms);
  }
}
