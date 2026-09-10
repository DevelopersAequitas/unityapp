import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/post_detail/data/repositories_impl/post_detail_repository_impl.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/app_config_service.dart';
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
      padding: EdgeInsets.fromLTRB(
        16.0,
        12.0,
        16.0,
        MediaQuery.of(context).padding.bottom + 16.0,
      ),
      itemCount: _likes!.length,
      separatorBuilder: (_, _) => const Divider(height: 16, color: Color(0xFFF1F5F9)),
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

        final city = like.resolvedCity;
        final designation = like.resolvedDesignation;
        final business = like.resolvedCompanyName;
        final category = like.resolvedCategory;
        final impactScore = like.resolvedImpactScore;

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
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UserStatusAvatar(
                  userId: like.userId,
                  avatarUrl: like.userAvatar,
                  userName: resolvedName,
                  size: 46,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Name & Impact score
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              resolvedName,
                              style: AppTypography.bodyMedium.bold.withColor(
                                AppColor.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (AppConfigService.instance.isFeatureEnabled('impact_score') && impactScore > 0) ...[
                            const SizedBox(width: 6),
                            Icon(Icons.person, size: 12, color: AppColor.primary),
                            const SizedBox(width: 2),
                            Text(
                              '$impactScore',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColor.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),

                      // 2. City
                      if (city != null && city.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Iconsax.location,
                              size: 11,
                              color: Color(0xFF64748B),
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                city.trim(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],

                      // 3. Designation
                      if (designation != null && designation.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          designation.trim(),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF475569),
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],

                      // 4. Business
                      if (business != null && business.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          business.trim(),
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColor.primary,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],

                      // 5. Category
                      if (category != null && category.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          category.trim(),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],

                      const SizedBox(height: 3),
                      Text(
                        like.timeAgo,
                        style: AppTypography.caption.withColor(
                          Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Icon(Icons.favorite, size: 18, color: Colors.red.shade400),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
