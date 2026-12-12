import 'dart:io';
import '../widgets/profile_cover_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../home/presentation/widgets/complete_business_profile_prompt.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_image_picker_helper.dart';
import '../../../../core/widgets/app_gradient_background.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/offline_prompt_dialog.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';
import '../bloc/profile_state.dart';
import '../bloc/profile_posts_bloc.dart';
import '../bloc/profile_posts_event.dart';
import '../bloc/profile_saved_posts_bloc.dart';
import '../bloc/profile_saved_posts_event.dart';
import '../bloc/profile_edit_bloc.dart';
import '../bloc/profile_edit_event.dart';
import '../bloc/profile_edit_state.dart';
import '../widgets/profile_header_card.dart';
import '../widgets/profile_stats_row.dart';
import '../widgets/profile_who_viewed_card.dart';
import '../widgets/profile_membership_card.dart';
import '../widgets/profile_circles_card.dart';
import '../../../circles/presentation/bloc/circles_bloc.dart';
import '../../../circles/presentation/bloc/circles_event.dart';
import '../widgets/profile_introduced_peers_card.dart';
import '../widgets/profile_content_tabs.dart';
import '../widgets/profile_posts_tab.dart';
import '../widgets/profile_saved_posts_tab.dart';
import '../widgets/profile_media_tab.dart';
import '../widgets/profile_about_tab.dart';
import '../widgets/profile_skeleton_loader.dart';
import '../widgets/profile_share_card_sheet.dart';
import 'edit_profile_overview_screen.dart';
import '../../../highlights/presentation/bloc/top_builders/top_builders_bloc.dart';
import '../../../highlights/presentation/bloc/top_builders/top_builders_event.dart';
import '../../../testimonials/domain/usecases/get_given_testimonials_usecase.dart';
import '../../../testimonials/domain/usecases/get_received_testimonials_usecase.dart';
import '../../../testimonials/domain/usecases/get_user_testimonials_usecase.dart';
import '../../../testimonials/presentation/bloc/testimonials_bloc.dart';
import '../../../testimonials/presentation/bloc/testimonials_event.dart';
import '../../../testimonials/presentation/widgets/testimonials_card.dart';
import '../../../menu/presentation/bloc/menu_bloc.dart';
import '../../../menu/presentation/bloc/menu_state.dart';
import '../../../menu/presentation/screens/menu_screen.dart';
import '../../../ai_chatbot/presentation/widgets/ai_chatbot_floating_button.dart';

class ProfileScreen extends StatelessWidget {
  final bool highlightMembership;
  final String? highlightPostId;
  final bool openComments;
  final bool promptBusinessDetails;
  final bool openSavedTab;

  const ProfileScreen({
    super.key,
    this.highlightMembership = false,
    this.highlightPostId,
    this.openComments = false,
    this.promptBusinessDetails = false,
    this.openSavedTab = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => TestimonialsBloc(
        getReceivedTestimonialsUseCase: ctx.read<GetReceivedTestimonialsUseCase>(),
        getGivenTestimonialsUseCase: ctx.read<GetGivenTestimonialsUseCase>(),
        getUserTestimonialsUseCase: ctx.read<GetUserTestimonialsUseCase>(),
      )..add(const TestimonialsFetchReceivedRequested()),
      child: _ProfileView(
        highlightMembership: highlightMembership,
        highlightPostId: highlightPostId,
        openComments: openComments,
        promptBusinessDetails: promptBusinessDetails,
        openSavedTab: openSavedTab,
      ),
    );
  }
}

class _ProfileView extends StatefulWidget {
  final bool highlightMembership;
  final String? highlightPostId;
  final bool openComments;
  final bool promptBusinessDetails;
  final bool openSavedTab;

  const _ProfileView({
    this.highlightMembership = false,
    this.highlightPostId,
    this.openComments = false,
    this.promptBusinessDetails = false,
    this.openSavedTab = false,
  });

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  late ProfileTab _selectedTab;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _membershipCardKey = GlobalKey();
  bool _hasScrolledToMembership = false;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.openSavedTab ? ProfileTab.saved : ProfileTab.posts;
    context.read<ProfileBloc>().add(const ProfileFetchRequested());
    if (widget.promptBusinessDetails) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          CompleteBusinessProfilePrompt.maybeShow(context, force: true);
        }
      });
    }
    if (widget.highlightPostId != null && widget.highlightPostId!.isNotEmpty) {
      _selectedTab = ProfileTab.posts;
      context.read<ProfilePostsBloc>().add(const ProfilePostsRefreshRequested());
    } else {
      context.read<ProfilePostsBloc>().add(const ProfilePostsFetchRequested());
    }
    context.read<ProfileSavedPostsBloc>().add(const ProfileSavedPostsFetchRequested());
    context.read<TopBuildersBloc>().add(const FetchTopBuildersDataEvent());
    context.read<CirclesBloc>().add(const CirclesFetchRequested());
  }

    @override
  void didUpdateWidget(covariant _ProfileView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.highlightPostId != null &&
        widget.highlightPostId != oldWidget.highlightPostId) {
      setState(() => _selectedTab = ProfileTab.posts);
      context.read<ProfilePostsBloc>().add(const ProfilePostsRefreshRequested());
    }
  }

  void _scrollToMembershipIfNeeded() {
    if (widget.highlightMembership && !_hasScrolledToMembership) {
      _hasScrolledToMembership = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (!mounted) return;
          final ctx = _membershipCardKey.currentContext;
          if (ctx != null && ctx.mounted) {
            Scrollable.ensureVisible(
              ctx,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
              alignment: 0.2,
            );
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    context.read<ProfileBloc>().add(const ProfileRefreshRequested());
    context.read<ProfilePostsBloc>().add(const ProfilePostsRefreshRequested());
    context.read<ProfileSavedPostsBloc>().add(const ProfileSavedPostsRefreshRequested());
    context.read<TopBuildersBloc>().add(const FetchTopBuildersDataEvent(isRefresh: true));
    context.read<TestimonialsBloc>().add(const TestimonialsFetchReceivedRequested());
    context.read<CirclesBloc>().add(const CirclesRefreshRequested());
  }

  Future<void> _handleEditPhoto({required bool isCover}) async {
    if (!OfflineGuard.check(context, actionName: 'update your profile photos')) return;
    final File? photo;
    if (isCover) {
      try {
        photo = await pickProfileCover(context);
      } catch (_) {
        if (mounted) AppSnackBar.showError(context, 'Could not prepare this cover. Please try again.');
        return;
      }
    } else {
      final picked = await AppImagePickerHelper.pickProfilePhoto(context);
      photo = picked == null ? null : File(picked.path);
    }

    if (photo != null && mounted) {
      context.read<ProfileEditBloc>().add(
            ProfileUploadPhotoRequested(
              file: photo,
              isCover: isCover,
            ),
          );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isCover ? 'Updating cover banner...' : 'Processing profile photo...'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _navigateToEditProfile() {
    if (!OfflineGuard.check(context, actionName: 'edit your profile')) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const EditProfileOverviewScreen()),
    );
  }

  void _navigateToMenu() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const MenuScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColor.darkBackground : AppColor.lightBackground;
    final textPrimary = isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;

    return Scaffold(
      backgroundColor: bgColor,
      floatingActionButton: const AiChatbotFloatingButton(isProfileScreen: true),
      appBar: AppBar(
        title: Text(
          'My Profile',
          style: AppTypography.titleMedium.copyWith(
            fontWeight: FontWeight.w500,
            color: textPrimary,
          ),
        ),
        centerTitle: false,
        backgroundColor: bgColor,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          // statusBarColor intentionally omitted: deprecated with edge-to-edge (Android 15+).
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: textPrimary),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        actions: [
          BlocBuilder<ProfileBloc, ProfileState>(
            builder: (context, state) {
              final profile = state.profile;
              if (profile == null) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.share_outlined, size: 20, color: AppColor.lightTextPrimary),
                onPressed: () => ProfileShareCardSheet.show(
                  context,
                  profile: profile,
                  isOwnProfile: true,
                ),
              );
            },
          ),
          BlocBuilder<MenuBloc, MenuState>(
            builder: (context, menuState) {
              final count = menuState.summary.meetingRequestsCount;
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    tooltip: 'Menu',
                    icon: const Icon(Icons.menu_rounded, size: 22, color: AppColor.lightTextPrimary),
                    onPressed: _navigateToMenu,
                  ),
                  if (count > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppColor.error,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                        child: Text(
                          count > 9 ? '9+' : count.toString(),
                          style: AppTypography.labelSmall.copyWith(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: BlocListener<ProfileEditBloc, ProfileEditState>(
        listenWhen: (previous, current) =>
            previous.status != current.status &&
            (current.status == ProfileEditStatus.uploaded ||
                current.status == ProfileEditStatus.failure),
        listener: (context, editState) {
          if (editState.status == ProfileEditStatus.uploaded) {
            AppSnackBar.showSuccess(
              context,
              editState.successMessage ?? 'Profile updated successfully!',
            );
            context.read<ProfileBloc>().add(const ProfileFetchRequested(forceRefresh: true));
          } else if (editState.status == ProfileEditStatus.failure && editState.errorMessage != null) {
            AppSnackBar.showWarning(
              context,
              editState.errorMessage!,
              duration: const Duration(seconds: 5),
            );
          }
        },
        child: AppGradientBackground(
          child: BlocBuilder<ProfileBloc, ProfileState>(
          builder: (context, state) {
            if (state.status == ProfileStatus.loading && state.profile == null) {
              return const ProfileSkeletonLoader();
            }

            if (state.status == ProfileStatus.failure && state.profile == null) {
              return _buildErrorState(state.errorMessage);
            }

            final profile = state.profile;
            if (profile == null) return const SizedBox.shrink();
            _scrollToMembershipIfNeeded();

            return RefreshIndicator(
              onRefresh: _handleRefresh,
              color: AppColor.primaryBlue,
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildUploadProgressBanner(),
                    ProfileHeaderCard(
                      profile: profile,
                      onEditCover: () => _handleEditPhoto(isCover: true),
                      onEditPhoto: () => _handleEditPhoto(isCover: false),
                      onEditProfile: _navigateToEditProfile,
                    ),
                    const SizedBox(height: 12),
                    ProfileMembershipCard(
                      key: _membershipCardKey,
                      profile: profile,
                      highlightMembership: widget.highlightMembership,
                    ),
                    const SizedBox(height: 12),
                    ProfileStatsRow(profile: profile),
                    const SizedBox(height: 12),
                    ProfileWhoViewedCard(profile: profile),
                    const SizedBox(height: 12),
                    ProfileCirclesCard(profile: profile),
                    const SizedBox(height: 12),
                    const ProfileIntroducedPeersCard(),
                    const SizedBox(height: 12),
                    TestimonialsCard(
                      peerId: profile.id,
                      peerName: profile.displayName,
                      isOwnProfile: true,
                    ),
                    const SizedBox(height: 12),
                    ProfileContentTabs(
                      selectedTab: _selectedTab,
                      onTabSelected: (tab) => setState(() => _selectedTab = tab),
                      postCount: profile.postsCount,
                    ),
                    const SizedBox(height: 12),
                    if (_selectedTab == ProfileTab.posts)
                      ProfilePostsTab(
                        scrollController: _scrollController,
                        highlightPostId: widget.highlightPostId,
                        openComments: widget.openComments,
                      )
                    else if (_selectedTab == ProfileTab.media)
                      ProfileMediaTab(profile: profile)
                    else if (_selectedTab == ProfileTab.saved)
                      ProfileSavedPostsTab(scrollController: _scrollController)
                    else
                      ProfileAboutTab(profile: profile),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

  Widget _buildUploadProgressBanner() {
    return BlocBuilder<ProfileEditBloc, ProfileEditState>(
      builder: (context, editState) {
        if (editState.status != ProfileEditStatus.uploading) return const SizedBox.shrink();
        final rawType = editState.uploadType ?? 'Processing photo...';
        final displayText = rawType.endsWith('...') ? '$rawType Please wait' : '$rawType... Please wait';

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColor.lightSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColor.primaryBlue.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(AppColor.primaryBlue),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      displayText,
                      style: AppTypography.labelSmall.copyWith(
                        fontWeight: FontWeight.w500,
                        color: AppColor.primaryBlue,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: editState.uploadProgress > 0 ? editState.uploadProgress : null,
                backgroundColor: AppColor.lightSurfaceSubtle,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColor.primaryBlue),
                minHeight: 3,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildErrorState(String? errorMessage) {
    return AppErrorView(
      title: 'Unable to Load Profile',
      message: errorMessage,
      onRetry: () => context
          .read<ProfileBloc>()
          .add(const ProfileFetchRequested(forceRefresh: true)),
      screenName: 'My Profile',
    );
  }
}
