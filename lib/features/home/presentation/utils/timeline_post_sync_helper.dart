import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/home/domain/entities/timeline_author_entity.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/saved_discovery_tip.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../peers/presentation/bloc/peer_profile_bloc.dart';
import '../../../peers/presentation/bloc/peer_profile_event.dart';
import '../../../profile/presentation/bloc/profile_posts_bloc.dart';
import '../../../profile/presentation/bloc/profile_posts_event.dart';
import '../../../profile/presentation/bloc/profile_saved_posts_bloc.dart';
import '../../../profile/presentation/bloc/profile_saved_posts_event.dart';
import '../../domain/entities/timeline_item_entity.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';

class TimelinePostSyncHelper {
  const TimelinePostSyncHelper._();

  /// Toggles like optimistically: executes remote API in ONLY ONE active bloc
  /// and synchronizes state across all active blocs in memory immediately without duplicate API calls.
  static void toggleLike(BuildContext context, TimelineItemEntity item) {
    final currentLiked = item.isLikedByMe;
    final newLiked = !currentLiked;
    final newCount = (item.likesCount + (newLiked ? 1 : -1)).clamp(0, 9999999);

    bool apiTriggered = false;

    // 1. HomeBloc (Primary)
    try {
      final homeBloc = context.read<HomeBloc>();
      homeBloc.add(
        HomePostLikeToggled(postId: item.id, isCurrentlyLiked: currentLiked),
      );
      apiTriggered = true;
    } catch (_) {}

    // 2. ProfilePostsBloc
    try {
      final profilePostsBloc = context.read<ProfilePostsBloc>();
      if (!apiTriggered) {
        profilePostsBloc.add(ProfilePostLikeToggled(item.id));
        apiTriggered = true;
      } else {
        profilePostsBloc.add(
          ProfilePostLikeSyncRequested(
            postId: item.id,
            isLiked: newLiked,
            likesCount: newCount,
          ),
        );
      }
    } catch (_) {}

    // 3. ProfileSavedPostsBloc
    try {
      final savedPostsBloc = context.read<ProfileSavedPostsBloc>();
      if (!apiTriggered) {
        savedPostsBloc.add(ProfileSavedPostLikeToggled(item.id));
        apiTriggered = true;
      } else {
        savedPostsBloc.add(
          ProfileSavedPostLikeSyncRequested(
            postId: item.id,
            isLiked: newLiked,
            likesCount: newCount,
          ),
        );
      }
    } catch (_) {}

    // 4. PeerProfileBloc
    try {
      final peerBloc = context.read<PeerProfileBloc>();
      if (!apiTriggered) {
        peerBloc.add(PeerProfilePostLikeToggled(item.id));
        apiTriggered = true;
      } else {
        peerBloc.add(
          PeerProfilePostLikeSyncRequested(
            postId: item.id,
            isLiked: newLiked,
            likesCount: newCount,
          ),
        );
      }
    } catch (_) {}
  }

  /// Toggles bookmark/save optimistically: executes remote API in ONLY ONE active bloc
  /// and synchronizes state across all active blocs in memory immediately without duplicate API calls.
  static void toggleSave(BuildContext context, TimelineItemEntity item) {
    final currentSaved = item.isSaved;
    final newSaved = !currentSaved;

    if (newSaved) {
      SavedDiscoveryTip.showIfFirstTime(
        context,
        type: SavedTipType.post,
        onViewTap: () => Navigator.of(context).pushNamed(
          AppRoutes.profile,
          arguments: {'openSavedTab': true},
        ),
      );
    }

    bool apiTriggered = false;

    // 1. HomeBloc (Primary)
    try {
      final homeBloc = context.read<HomeBloc>();
      homeBloc.add(
        HomePostSaveToggled(postId: item.id, isCurrentlySaved: currentSaved),
      );
      apiTriggered = true;
    } catch (_) {}

    // 2. ProfilePostsBloc
    try {
      final profilePostsBloc = context.read<ProfilePostsBloc>();
      if (!apiTriggered) {
        profilePostsBloc.add(ProfilePostSaveToggled(item.id));
        apiTriggered = true;
      } else {
        profilePostsBloc.add(
          ProfilePostSaveSyncRequested(postId: item.id, isSaved: newSaved),
        );
      }
    } catch (_) {}

    // 3. ProfileSavedPostsBloc
    try {
      final savedPostsBloc = context.read<ProfileSavedPostsBloc>();
      if (!apiTriggered) {
        savedPostsBloc.add(ProfileSavedPostSaveToggled(item.id));
        apiTriggered = true;
      } else {
        savedPostsBloc.add(
          ProfileSavedPostSaveSyncRequested(postId: item.id, isSaved: newSaved),
        );
      }
    } catch (_) {}

    // 4. PeerProfileBloc
    try {
      final peerBloc = context.read<PeerProfileBloc>();
      if (!apiTriggered) {
        peerBloc.add(PeerProfilePostSaveToggled(item.id));
        apiTriggered = true;
      } else {
        peerBloc.add(
          PeerProfilePostSaveSyncRequested(postId: item.id, isSaved: newSaved),
        );
      }
    } catch (_) {}
  }

  /// Increments comment count on post across all active blocs in memory.
  static void incrementCommentCount(BuildContext context, String postId) {
    try {
      context.read<HomeBloc>().add(HomePostCommentCountIncremented(postId));
    } catch (_) {}
    try {
      context.read<ProfilePostsBloc>().add(
        ProfilePostCommentCountIncremented(postId),
      );
    } catch (_) {}
    try {
      context.read<ProfileSavedPostsBloc>().add(
        ProfileSavedPostCommentCountIncremented(postId),
      );
    } catch (_) {}
    try {
      context.read<PeerProfileBloc>().add(
        PeerProfilePostCommentCountIncremented(postId),
      );
    } catch (_) {}
  }

  /// Handles author navigation cleanly across feeds.
  static void handleAuthorTap(
    BuildContext context,
    TimelineAuthorEntity? author,
  ) {
    final authorId = author?.id ?? '';
    if (authorId.isEmpty) return;

    final isSystemAccount =
        (author?.companyName == null || author!.companyName!.isEmpty) &&
        (author!.designation == null || author.designation!.isEmpty) &&
        (author.level4Category == null || author.level4Category!.isEmpty);
    if (isSystemAccount) return;

    final authUser = context.read<AuthBloc>().state.user;
    final myId = authUser?.id ?? '';
    if (myId.isNotEmpty && authorId == myId) {
      Navigator.of(context).pushNamed(AppRoutes.profile);
    } else {
      Navigator.of(
        context,
      ).pushNamed(AppRoutes.peerProfile, arguments: authorId);
    }
  }
}
