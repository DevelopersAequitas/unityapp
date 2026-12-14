import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/offline_prompt_dialog.dart';
import '../../../profile/domain/entities/profile_entity.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../domain/entities/timeline_item_entity.dart';
import '../../domain/usecases/add_post_comment_usecase.dart';
import '../utils/genie_celebration_helper.dart';
import '../utils/timeline_post_sync_helper.dart';
import 'genie_add_celebration_date_sheet.dart';

/// Compact one-tap Auto-Wish bar displayed below Peers Global Genie
/// Birthday & Anniversary creative posts.
///
/// Tapping it:
/// 1. Posts a wish comment on the timeline post mentioning the celebrant.
/// 2. Sends a direct chat message to the celebrant using the existing chat flow.
/// 3. Checks if the current user is missing their Birthday or Anniversary date
///    on their profile and prompts them to add it.
class GenieAutoWishBar extends StatefulWidget {
  final TimelineItemEntity item;
  final GenieCelebrationInfo celebration;

  const GenieAutoWishBar({
    super.key,
    required this.item,
    required this.celebration,
  });

  @override
  State<GenieAutoWishBar> createState() => _GenieAutoWishBarState();
}

class _GenieAutoWishBarState extends State<GenieAutoWishBar> {
  bool _isSending = false;
  bool _hasWished = false;

  @override
  void initState() {
    super.initState();
    _syncWishedState();
  }

  @override
  void didUpdateWidget(covariant GenieAutoWishBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id ||
        oldWidget.item.isWishedByMe != widget.item.isWishedByMe) {
      _isSending = false;
      _syncWishedState();
    }
  }

  void _syncWishedState() {
    final userId = GenieCelebrationHelper.getCurrentUserId(context);
    final wishedSync = widget.item.isWishedByMe ||
        GenieCelebrationHelper.hasWishedPost(widget.item.id, userId: userId);
    _hasWished = wishedSync;

    if (!wishedSync) {
      final postId = widget.item.id;
      GenieCelebrationHelper.hasWishedPostAsync(postId, userId: userId).then((
        wishedAsync,
      ) {
        if (!mounted || widget.item.id != postId) return;
        if (wishedAsync && !_hasWished) {
          setState(() => _hasWished = true);
        }
      });
    }
  }

  Future<void> _handleAutoWish() async {
    if (_isSending || _hasWished) return;
    if (!OfflineGuard.check(context, actionName: 'send wishes')) return;

    final celebration = widget.celebration;
    final postId = widget.item.id;
    final currentUserId = GenieCelebrationHelper.getCurrentUserId(context);
    final addCommentUseCase = context.read<AddPostCommentUseCase>();
    final deps = context.read<AppDependencies>();
    ProfileBloc? profileBloc;
    try {
      profileBloc = context.read<ProfileBloc>();
    } catch (_) {}

    // Optimistic UI & real-time comment count update immediately on tap
    setState(() {
      _isSending = false;
      _hasWished = true;
    });
    TimelinePostSyncHelper.incrementCommentCount(context, postId);
    GenieCelebrationHelper.markPostWished(postId, userId: currentUserId);

    bool commentSent = false;
    bool dmSent = false;

    // 1. Post wish/congrats comment with mention in background
    try {
      await addCommentUseCase(
        postId,
        celebration.buildCommentContent(),
        mentions: celebration.buildCommentMentions(),
      );
      commentSent = true;
    } catch (e) {
      debugPrint('[GenieAutoWish] Comment failed: $e');
    }

    // 2. Send direct message to the celebrant via existing chat flow in background
    if (celebration.hasTargetUserId) {
      try {
        debugPrint(
          '[GenieAutoWish] Sending DM to targetUserId=${celebration.targetUserId} (${celebration.targetName})',
        );
        final conversation = await deps.getOrCreateDirectChatUseCase(
          celebration.targetUserId!.trim(),
        );
        if (conversation.id.trim().isNotEmpty) {
          await deps.sendDirectMessageUseCase(
            conversation.id,
            content: celebration.buildDirectMessageContent(),
          );
          dmSent = true;
        }
      } catch (e) {
        debugPrint('[GenieAutoWish] Direct message failed: $e');
      }
    }

    if (!mounted) return;

    if (commentSent || dmSent) {
      final String message;
      final actionWord = celebration.isWelcome
          ? 'Welcome message'
          : '${celebration.occasionLabel} wish';
      if (commentSent && dmSent) {
        message =
            '${celebration.emoji} $actionWord commented & sent to ${celebration.targetName}!';
      } else if (commentSent) {
        message = '${celebration.emoji} $actionWord posted on the timeline!';
      } else {
        message =
            '${celebration.emoji} $actionWord sent to ${celebration.targetName} in chat!';
      }
      AppSnackBar.showSuccess(context, message);

      // 3. Check if current user is missing their own Birthday or Anniversary
      // date and prompt them to add it so Genie & peers can celebrate them too.
      await _maybePromptForOwnCelebrationDate(
        deps: deps,
        profileBloc: profileBloc,
        postCelebrationType: celebration.type,
      );
    } else {
      setState(() => _hasWished = false);
      AppSnackBar.showError(
        context,
        'Could not send wish right now. Please try again.',
      );
    }
  }

  Future<void> _maybePromptForOwnCelebrationDate({
    required AppDependencies deps,
    required ProfileBloc? profileBloc,
    required GenieCelebrationType postCelebrationType,
  }) async {
    ProfileEntity? profile = profileBloc?.state.profile;
    if (profile == null) {
      try {
        profile = await deps.getProfileUseCase();
      } catch (e) {
        debugPrint('[GenieAutoWish] Could not load current user profile: $e');
        return;
      }
    }

    if (!mounted) return;

    final missingPromptType = GenieCelebrationHelper.resolveMissingPromptType(
      profile,
      postCelebrationType,
    );

    debugPrint(
      '[GenieAutoWish] Profile date check: dob="${profile.dob}", '
      'anniversary="${profile.anniversaryDate}", '
      'postType=$postCelebrationType -> promptType=$missingPromptType',
    );

    if (missingPromptType == null) {
      return;
    }

    await Future.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;

    final saved = await GenieAddCelebrationDateSheet.show(
      context,
      celebrationType: missingPromptType,
      profile: profile,
    );
    if (saved != true) {
      GenieCelebrationHelper.markDatePromptDismissed(missingPromptType);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!GenieCelebrationHelper.isWithinWishWindow(widget.item)) {
      return const SizedBox.shrink();
    }
    if (GenieCelebrationHelper.isCurrentUser(
      context,
      widget.celebration.targetUserId,
    )) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final celebration = widget.celebration;

    if (_hasWished) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: AppColor.success.withValues(alpha: isDark ? 0.14 : 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColor.success.withValues(alpha: isDark ? 0.35 : 0.25),
              width: 0.9,
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: AppColor.success,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  celebration.hasTargetUserId
                      ? (celebration.isWelcome
                            ? 'Welcomed ${celebration.targetName} | Commented & messaged'
                            : 'Wished ${celebration.targetName} | Commented & messaged')
                      : (celebration.isWelcome
                            ? 'Welcomed ${celebration.targetName} | Commented on post'
                            : 'Wished ${celebration.targetName} | Commented on post'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : AppColor.lightTextPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [
                    AppColor.primaryBlue.withValues(alpha: 0.16),
                    AppColor.primaryPink.withValues(alpha: 0.14),
                  ]
                : [
                    AppColor.primaryBlue.withValues(alpha: 0.07),
                    AppColor.primaryPink.withValues(alpha: 0.07),
                  ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColor.primaryBlue.withValues(alpha: isDark ? 0.30 : 0.18),
            width: 0.9,
          ),
        ),
        child: Row(
          children: [
            Text(
              celebration.emoji,
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    celebration.isWelcome
                        ? 'Welcome ${celebration.targetName}'
                        : 'Wish ${celebration.targetName}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AppColor.lightTextPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    celebration.hasTargetUserId
                        ? (celebration.isWelcome
                              ? 'Sends a welcome comment & message'
                              : 'Comments with mention & sends a DM')
                        : (celebration.isWelcome
                            ? 'Comments a welcome message on this post'
                            : 'Comments a ${celebration.occasionLabel.toLowerCase()} wish on this post'),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: isDark
                          ? AppColor.darkTextSecondary
                          : AppColor.lightTextSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _isSending ? null : _handleAutoWish,
                borderRadius: BorderRadius.circular(20),
                child: Ink(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppColor.brandGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColor.primaryBlue.withValues(alpha: 0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: _isSending
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.auto_awesome_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              celebration.isBirthday
                                  ? 'Wish Birthday'
                                  : (celebration.isWelcome
                                      ? 'Say Welcome'
                                      : 'Wish Anniversary'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
