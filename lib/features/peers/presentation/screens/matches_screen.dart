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
import 'package:shared_preferences/shared_preferences.dart';
import 'package:appinio_swiper/appinio_swiper.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lottie/lottie.dart';

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});

  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  final AppinioSwiperController _swiperController = AppinioSwiperController();
  bool _showTutorial = false;

  @override
  void initState() {
    super.initState();
    _checkTutorial();
  }

  Future<void> _checkTutorial() async {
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
          isTransparent: true,
          useRoundedCorners: false,
          actions: [
            BlocBuilder<PeersBloc, PeersState>(
              builder: (context, state) {
                if (state is PeersLoaded && state.matches.isNotEmpty) {
                  return Container(
                    margin: const EdgeInsets.only(right: 16),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColor.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColor.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Iconsax.heart5,
                          size: 14,
                          color: AppColor.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${state.matches.length >= 50 ? '50+' : state.matches.length} Matches',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColor.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn().scale();
                }
                return const SizedBox.shrink();
              },
            ),
          ],
        ),
        body: Stack(
          children: [
            BlocBuilder<PeersBloc, PeersState>(
              builder: (context, state) {
                if (state is PeersLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is PeersLoaded) {
                  final matches = state.matches;
                  if (matches.isEmpty || _isFinished) {
                    return _buildEmptyState();
                  }

                  return Column(
                    children: [
                      const SizedBox(height: 10),
                      Expanded(
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: 0.8,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 0,
                              ),
                              child: AppinioSwiper(
                                controller: _swiperController,
                                cardCount: matches.length,
                                backgroundCardCount: 3,
                                backgroundCardScale: 0.9,
                                cardBuilder: (context, index) {
                                  return _buildMatchCard(matches[index]);
                                },
                                onSwipeEnd:
                                    (previousIndex, targetIndex, activity) {
                                      if (activity is Swipe) {
                                        final member = matches[previousIndex];
                                        if (activity.direction ==
                                            AxisDirection.right) {
                                          _onAccept(member.id);
                                        } else if (activity.direction ==
                                            AxisDirection.left) {
                                          _onRemove(member.id);
                                        }
                                      }
                                    },
                                onEnd: () {
                                  setState(() {
                                    _isFinished = true;
                                  });
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildActionButtons(matches),
                      const SizedBox(height: 50),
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

  bool _isFinished = false;

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Iconsax.people, size: 80, color: AppColor.textSecondary),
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

  void _onAccept(String memberId) {
    context.read<ProfileBloc>().add(ConnectUserEvent(memberId));
    context.read<PeersBloc>().add(
      SyncPeerStatusLocally(memberId: memberId, status: 'pending'),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Connection request sent!'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColor.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _onRemove(String memberId) {
    context.read<PeersBloc>().add(DismissMatchEvent(memberId));
  }

  Widget _buildMatchCard(MemberListItem member) {
    final int matchPercentage = member.profileMatch?.percentage ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // Profile Image
            Positioned.fill(
              child:
                  member.profilePhotoUrl != null &&
                      member.profilePhotoUrl!.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: member.profilePhotoUrl!,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: Colors.grey[100],
                        child: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      errorWidget: (context, url, error) =>
                          _buildPlaceholderImage(member),
                    )
                  : _buildPlaceholderImage(member),
            ),

            // Bottom Gradient Overlay
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.5, 0.8, 1.0],
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.5),
                      Colors.black.withValues(alpha: 0.85),
                    ],
                  ),
                ),
              ),
            ),

            // Top Match Badge
            Positioned(
              top: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Iconsax.flash, size: 18, color: Colors.orange),
                    const SizedBox(width: 6),
                    Text(
                      '$matchPercentage% Match',
                      style: AppTypography.bodySmall.copyWith(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 300.ms).slideX(begin: 0.5),
            ),

            // User Info
            Positioned(
              bottom: 24,
              left: 24,
              right: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          member.displayName.toUpperCase(),
                          style: TextStyle(color: Colors.white, fontSize: 18),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (member.medalRank != null) ...[
                        const SizedBox(width: 8),
                        _buildRankBadge(member.medalRank!),
                      ],
                    ],
                  ),
                  // const SizedBox(height: 8),
                  if (member.designation != null &&
                      member.designation!.isNotEmpty)
                    Text(
                      member.designation!,
                      style: TextStyle(color: Colors.white, fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (member.companyName != null &&
                      member.companyName!.isNotEmpty)
                    Text(
                      member.companyName!,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  // const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (member.city != null && member.city!.isNotEmpty)
                        _buildInfoTag(member.city!),
                      if (member.category != null &&
                          member.category!.isNotEmpty)
                        _buildInfoTag(member.category!),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTag(String text) {
    return Container(
      // padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      // decoration: BoxDecoration(
      //   color: Colors.white.withValues(alpha: 0.15),
      //   borderRadius: BorderRadius.circular(6),
      // ),
      child: Text(text, style: TextStyle(color: Colors.white, fontSize: 12)),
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

  Widget _buildRankBadge(String rank) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColor.primary,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        rank.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildActionButtons(List<MemberListItem> matches) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 60),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildActionButton(
            icon: Iconsax.close_circle,
            color: Colors.blueGrey,
            onTap: () => _swiperController.swipeLeft(),
            isLarge: true,
          ),
          _buildActionButton(
            icon: Iconsax.user_add,
            color: AppColor.primary,
            onTap: () => _swiperController.swipeRight(),
            isLarge: true,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool isLarge = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: isLarge ? 70 : 56,
        width: isLarge ? 70 : 56,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.15),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
          border: Border.all(color: color.withValues(alpha: 0.1), width: 1),
        ),
        child: Icon(icon, color: color, size: isLarge ? 32 : 24),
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
            Lottie.network(
              'https://assets9.lottiefiles.com/packages/lf20_m6cuL6.json',
              height: 200,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Iconsax.info_circle,
                color: Colors.white,
                size: 64,
              ),
            ),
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
