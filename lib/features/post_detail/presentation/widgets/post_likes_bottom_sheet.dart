import 'package:flutter/material.dart';
import 'package:unity/features/post_detail/data/repositories_impl/post_detail_repository_impl.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/user_status_avatar.dart';

Future<void> showPostLikesBottomSheet(
  BuildContext context, {
  required String postId,
  List<LikeModel>? initialLikes,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) =>
        PostLikesBottomSheet(postId: postId, initialLikes: initialLikes),
  );
}

class PostLikesBottomSheet extends StatefulWidget {
  final String postId;
  final List<LikeModel>? initialLikes;

  const PostLikesBottomSheet({
    super.key,
    required this.postId,
    this.initialLikes,
  });

  @override
  State<PostLikesBottomSheet> createState() => _PostLikesBottomSheetState();
}

class _PostLikesBottomSheetState extends State<PostLikesBottomSheet> {
  List<LikeModel>? _likes;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialLikes != null && widget.initialLikes!.isNotEmpty) {
      _likes = widget.initialLikes;
    } else {
      _fetchLikes();
    }
  }

  Future<void> _fetchLikes() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final repository = PostDetailRepositoryImpl(ApiService());
      final fetchedLikes = await repository.getLikes(widget.postId);
      if (mounted) {
        setState(() {
          _likes = fetchedLikes;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Failed to load likes';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.65,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Likes',
                  style: AppTypography.title.bold.withColor(
                    AppColor.textPrimary,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading && (_likes == null || _likes!.isEmpty)) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && (_likes == null || _likes!.isEmpty)) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_error!, style: AppTypography.bodySmall),
            const SizedBox(height: 8),
            TextButton(onPressed: _fetchLikes, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (_likes == null || _likes!.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.favorite_outline, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(
              'No likes yet',
              style: AppTypography.bodyMedium.withColor(Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      itemCount: _likes!.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final like = _likes![index];

        final currentUserId = MembersCacheService.instance.currentUserId;
        final isMe =
            currentUserId != null &&
            like.userId.isNotEmpty &&
            like.userId == currentUserId;

        String resolvedName = like.userName;
        if (isMe &&
            (MembersCacheService.instance.currentUserDisplayName?.isNotEmpty ==
                true)) {
          resolvedName = MembersCacheService.instance.currentUserDisplayName!;
        } else if (resolvedName == 'Unknown User' ||
            resolvedName.trim().isEmpty) {
          resolvedName = 'Member';
        }

        return InkWell(
          onTap: () {
            Navigator.pop(context);
            if (like.userId.isNotEmpty) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      MemberProfileScreen(memberId: like.userId),
                ),
              );
            }
          },
          borderRadius: BorderRadius.circular(8),
          child: Row(
            children: [
              UserStatusAvatar(
                userId: like.userId,
                avatarUrl: like.userAvatar,
                userName: resolvedName,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      resolvedName,
                      style: AppTypography.bodyMedium.bold.withColor(
                        AppColor.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      like.timeAgo,
                      style: AppTypography.caption.withColor(
                        Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.favorite, size: 18, color: Colors.red.shade400),
            ],
          ),
        );
      },
    );
  }
}
