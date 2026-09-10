import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/services/app_navigation_service.dart';
import 'package:unity/services/contacts_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/p2p_meetings/presentation/screens/p2p_meetings_screen.dart';
import 'package:unity/features/referrals/presentation/screens/referrals_screen.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonials_screen.dart';
import 'package:unity/screen/create_post_screen.dart';

class ChecklistTask {
  final String key;
  final String title;
  final String subtitle;
  final bool isCompleted;
  final VoidCallback onTap;

  ChecklistTask({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.isCompleted,
    required this.onTap,
  });
}

class GetStartedChecklist extends StatefulWidget {
  final UserProfile? profile;
  final int joinedCirclesCount;
  final VoidCallback onRefresh;

  const GetStartedChecklist({
    super.key,
    required this.profile,
    required this.joinedCirclesCount,
    required this.onRefresh,
  });

  @override
  State<GetStartedChecklist> createState() => _GetStartedChecklistState();
}

class _GetStartedChecklistState extends State<GetStartedChecklist> {
  bool _contactsSynced = false;

  @override
  void initState() {
    super.initState();
    _checkContactsPermission();
  }

  @override
  void didUpdateWidget(covariant GetStartedChecklist oldWidget) {
    super.didUpdateWidget(oldWidget);
    _checkContactsPermission();
  }

  Future<void> _checkContactsPermission() async {
    final hasPerm = await ContactsService.hasPermission();
    if (mounted && _contactsSynced != hasPerm) {
      setState(() {
        _contactsSynced = hasPerm;
      });
    }
  }

  bool get _isProfileCompleted {
    final p = widget.profile;
    if (p == null) return false;
    final hasBio = p.bio.isNotEmpty;
    final hasCompany = p.companyName != null && p.companyName!.isNotEmpty;
    final hasDesignation = p.designation != null && p.designation!.isNotEmpty;
    return hasBio && hasCompany && hasDesignation;
  }

  bool get _hasJoinedCircles => widget.joinedCirclesCount > 0;

  void _triggerProfileReload() {
    context.read<ProfileBloc>().add(const LoadProfileEvent(isOwnProfile: true));
    widget.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final profileState = context.watch<ProfileBloc>().state;
    int p2pMeetingsCount = 0;
    int referralsCount = 0;
    int businessDealsCount = 0;
    int testimonialsCount = 0;
    bool hasPosted = (widget.profile?.posts ?? 0) > 0;

    if (profileState is ProfileSuccess) {
      if (profileState.posts.isNotEmpty) {
        hasPosted = true;
      }
      final activities = profileState.activitySummary?.activities ?? [];
      for (final a in activities) {
        final keyLower = a.key.toLowerCase();
        final labelLower = a.label.toLowerCase();
        if (keyLower.contains('p2p') || labelLower.contains('p2p') || keyLower.contains('meeting') || labelLower.contains('meeting')) {
          p2pMeetingsCount = a.count;
        } else if (keyLower == 'referrals' || labelLower == 'referrals') {
          referralsCount = a.count;
        } else if (keyLower.contains('business') || labelLower.contains('business') || keyLower.contains('deal') || labelLower.contains('deal') || keyLower.contains('thank') || labelLower.contains('thank')) {
          businessDealsCount = a.count;
        } else if (keyLower.contains('testimonial') || labelLower.contains('testimonial')) {
          testimonialsCount = a.count;
        }
      }
    }

    final List<ChecklistTask> allTasks = [
      ChecklistTask(
        key: 'profile',
        title: 'Complete Your Profile',
        subtitle: 'Add details about your background & company',
        isCompleted: _isProfileCompleted,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const ProfileScreen(isOwnProfile: true),
            ),
          ).then((_) => _triggerProfileReload());
        },
      ),
      ChecklistTask(
        key: 'peers',
        title: 'Find Your Peers',
        subtitle: 'Sync contacts to discover familiar faces',
        isCompleted: _contactsSynced,
        onTap: () async {
          if (_contactsSynced) {
            AppNavigationService.instance.switchTab(1);
            return;
          }

          final granted = await ContactsService.requestPermission(
            openSettingsIfDenied: true,
          );
          if (mounted && granted) {
            setState(() {
              _contactsSynced = true;
            });
            _triggerProfileReload();
            AppNavigationService.instance.switchTab(1);
          }
        },
      ),
      ChecklistTask(
        key: 'circles',
        title: 'Explore Circles',
        subtitle: 'Join communities and engage in discussions',
        isCompleted: _hasJoinedCircles,
        onTap: () {
          AppNavigationService.instance.switchTab(3, circlesSubTab: 1);
        },
      ),
      ChecklistTask(
        key: 'post',
        title: 'Create Your First Post',
        subtitle: 'Share an update or question with your network',
        isCompleted: hasPosted,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreatePostScreen(),
            ),
          ).then((_) => _triggerProfileReload());
        },
      ),
      ChecklistTask(
        key: 'p2p',
        title: 'Schedule a P2P Meeting',
        subtitle: 'Connect one-on-one with other members',
        isCompleted: p2pMeetingsCount > 0,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const P2PMeetingsScreen()),
          ).then((_) => _triggerProfileReload());
        },
      ),
      ChecklistTask(
        key: 'referral',
        title: 'Pass a Referral',
        subtitle: 'Share a business opportunity with a peer',
        isCompleted: referralsCount > 0,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ReferralsScreen()),
          ).then((_) => _triggerProfileReload());
        },
      ),
      ChecklistTask(
        key: 'deal',
        title: 'Record a Business Deal',
        subtitle: 'Track closed deals and success with peers',
        isCompleted: businessDealsCount > 0,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const BusinessDealsScreen()),
          ).then((_) => _triggerProfileReload());
        },
      ),
      ChecklistTask(
        key: 'testimonial',
        title: 'Write a Testimonial',
        subtitle: 'Recommend and praise a peer\'s professional work',
        isCompleted: testimonialsCount > 0,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const TestimonialsScreen()),
          ).then((_) => _triggerProfileReload());
        },
      ),
    ];

    final incomplete = allTasks.where((t) => !t.isCompleted).toList();

    // If all tasks are completed, hide the checklist completely
    if (incomplete.isEmpty) {
      return const SizedBox.shrink();
    }

    final displayedTasks = incomplete.take(3).toList();

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Icon(
                  Iconsax.task_square,
                  color: AppColor.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Get Started Checklist',
                  style: AppTypography.title.copyWith(
                    color: AppColor.textHeading,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9), thickness: 1),

          // Render tasks
          ...List.generate(displayedTasks.length, (index) {
            final task = displayedTasks[index];
            final isLast = index == displayedTasks.length - 1;

            return Column(
              children: [
                _buildChecklistItem(
                  title: task.title,
                  subtitle: task.subtitle,
                  isCompleted: task.isCompleted,
                  onTap: task.onTap,
                ),
                if (!isLast)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Divider(height: 1, color: Color(0xFFF1F5F9), thickness: 1),
                  ),
              ],
            );
          }),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _buildChecklistItem({
    required String title,
    required String subtitle,
    required bool isCompleted,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // Check indicator
            isCompleted
                ? Icon(
                    Icons.check_circle_rounded,
                    color: AppColor.success,
                    size: 24,
                  )
                : Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFCBD5E1),
                        width: 1.5,
                      ),
                    ),
                  ),
            const SizedBox(width: 12),

            // Text info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColor.textHeading,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),

            // Chevron arrow
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF94A3B8),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
