import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/features/home/presentation/widgets/post_card/post_card.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/features/post_detail/presentation/bloc/post_detail_bloc.dart';
import 'package:unity/features/post_detail/presentation/bloc/post_detail_event.dart';
import 'package:unity/features/post_detail/presentation/bloc/post_detail_state.dart';
import 'package:unity/features/post_detail/presentation/widgets/post_comments_section.dart';
import 'package:unity/features/post_detail/presentation/widgets/post_comment_input.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';

class PostDetailView extends StatefulWidget {
  final bool useScaffold;
  final bool showAppBar;

  const PostDetailView({
    super.key,
    this.useScaffold = true,
    this.showAppBar = true,
  });

  @override
  State<PostDetailView> createState() => _PostDetailViewState();
}

class _PostDetailViewState extends State<PostDetailView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToComments() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PostDetailBloc, PostDetailState>(
      listener: (context, state) {
        if (state is PostDetailSuccess) {
          if (state.isDeleted) {
            Navigator.pop(context, true);
          }
          if (state.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.error!),
                backgroundColor: AppColor.error,
              ),
            );
          }
        }
      },
      builder: (context, state) {
        if (state is PostDetailInitial || state is PostDetailLoading) {
          return widget.useScaffold
              ? Scaffold(body: const Center(child: CircularProgressIndicator()))
              : const Center(child: CircularProgressIndicator());
        }

        if (state is PostDetailError) {
          return widget.useScaffold
              ? Scaffold(body: Center(child: Text(state.message)))
              : Center(child: Text(state.message));
        }

        if (state is PostDetailSuccess) {
          final content = Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  child: Column(
                    children: [
                      PostCard(
                        post: state.post,
                        onLike: () => context.read<PostDetailBloc>().add(
                          const LikePostRequested(),
                        ),
                        onComment: _scrollToComments,
                        onShare: () => _handleShare(context, state.post),
                        onReport: () {},
                        onBlock: () =>
                            _handleBlock(context, state.post.userName),
                        onDelete: () => context.read<PostDetailBloc>().add(
                          const DeletePostRequested(),
                        ),
                        onEdit: () => _handleEdit(context, state.post),
                        currentUserId: state.currentUserId,
                        currentUserDisplayName: state.currentUserDisplayName,
                      ),
                      // const Divider(height: 1),
                      // PostLikesSection(
                      //   likesCount: state.post.likes,
                      // ),
                      const Divider(height: 1),
                      PostCommentsSection(
                        comments: state.comments,
                        isLoading: state.isLoadingComments,
                        currentUserId: state.currentUserId,
                        currentUserDisplayName: state.currentUserDisplayName,
                      ),
                    ],
                  ),
                ),
              ),
              PostCommentInput(
                userAvatar: state.post.userAvatar,
                userName: state.post.userName,
                isAdding: state.isAddingComment,
                onSend: (content) => context.read<PostDetailBloc>().add(
                  AddCommentRequested(content),
                ),
              ),
            ],
          );

          if (!widget.useScaffold) return content;

          return Scaffold(
            backgroundColor: Colors.white,
            appBar: widget.showAppBar
                ? SharedAppBar(title: const Text('Post'))
                : null,
            body: content,
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  void _handleBlock(BuildContext context, String userName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Block User'),
        content: Text('Are you sure you want to block $userName?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColor.error),
            child: const Text('Block'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      context.read<PostDetailBloc>().add(const BlockUserRequested());
    }
  }

  void _handleEdit(BuildContext context, PostModel post) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => CreatePostScreen(post: post)),
    );
    if (result == true && context.mounted) {
      Navigator.pop(context, true);
    }
  }

  Future<void> _handleShare(BuildContext context, PostModel post) async {
    try {
      final mediaQuery = MediaQuery.of(context);
      final size = mediaQuery.size;
      final sharePositionOrigin = Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2),
        width: 100,
        height: 100,
      );

      final buffer = StringBuffer();
      if (post.content.isNotEmpty) {
        buffer.writeln(post.content);
        buffer.writeln();
      }

      if (post.linkPreview != null && post.linkPreview!.url.isNotEmpty) {
        buffer.writeln(post.linkPreview!.url);
      }

      final shareText = buffer.toString().trim().isNotEmpty
          ? buffer.toString().trim()
          : 'Check out this post from ${post.userName}';

      // Handle media sharing (Image or Video)
      String? mediaUrl = post.type == PostType.video
          ? post.videoUrl
          : post.imageUrl;

      if (mediaUrl != null &&
          mediaUrl.isNotEmpty &&
          mediaUrl.startsWith('http')) {
        try {
          final response = await http.get(Uri.parse(mediaUrl));
          if (response.statusCode == 200) {
            final bytes = response.bodyBytes;
            final tempDir = await getTemporaryDirectory();

            // Use appropriate extension based on media type
            final extension = post.type == PostType.video ? 'mp4' : 'jpg';
            final file = File(
              '${tempDir.path}/share_media_${DateTime.now().millisecondsSinceEpoch}.$extension',
            );
            await file.writeAsBytes(bytes);

            // Using Share class from share_plus package
            await SharePlus.instance.share(
              ShareParams(
                text: shareText,
                files: [XFile(file.path)],
                subject: 'Post from ${post.userName}',
                sharePositionOrigin: sharePositionOrigin,
              ),
            );

            // Cleanup after a delay
            Future.delayed(const Duration(seconds: 10), () {
              try {
                if (file.existsSync()) file.deleteSync();
              } catch (_) {}
            });
            return;
          }
        } catch (e) {
          debugPrint('Error downloading media for share: $e');
          // Fallback to text sharing if download fails
        }
      }

      await SharePlus.instance.share(
        ShareParams(
          text: shareText,
          subject: 'Post from ${post.userName}',
          sharePositionOrigin: sharePositionOrigin,
        ),
      );
    } catch (e) {
      if (context.mounted) {
        AppSnackBar.showError(context, 'Error sharing post: $e');
      }
    }
  }
}
