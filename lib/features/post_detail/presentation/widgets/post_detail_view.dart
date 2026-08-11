import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/features/home/presentation/widgets/post_card/post_card.dart';
import 'package:unity/screen/edit_post_screen.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/features/post_detail/presentation/bloc/post_detail_bloc.dart';
import 'package:unity/features/post_detail/presentation/bloc/post_detail_event.dart';
import 'package:unity/features/post_detail/presentation/bloc/post_detail_state.dart';
import 'package:unity/features/post_detail/presentation/widgets/post_comments_section.dart';
import 'package:unity/features/post_detail/presentation/widgets/post_likes_section.dart';
import 'package:unity/features/post_detail/presentation/widgets/post_likes_bottom_sheet.dart';
import 'package:unity/features/post_detail/presentation/widgets/post_comment_input.dart';
import 'package:unity/shared_widgets/error_state_view.dart';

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
          final errorView = ErrorStateView(
            onRetry: () {
              context.read<PostDetailBloc>().add(const LoadPostDetails());
            },
          );
          return widget.useScaffold ? Scaffold(body: errorView) : errorView;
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
                        onLikesTap: () {
                          showPostLikesBottomSheet(
                            context,
                            postId: state.post.id,
                            initialLikes: state.likes,
                          );
                        },
                        onComment: _scrollToComments,
                        onShare: () {},
                        onReport: () {},
                        onBlock: () =>
                            _handleBlock(context, state.post.userName),
                        onDelete: () => context.read<PostDetailBloc>().add(
                          const DeletePostRequested(),
                        ),
                        onEdit: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => EditPostScreen(post: state.post),
                            ),
                          );
                          if (result == true && context.mounted) {
                            context.read<PostDetailBloc>().add(const LoadPostDetails());
                          }
                        },
                        currentUserId: state.currentUserId,
                        currentUserDisplayName: state.currentUserDisplayName,
                      ),
                      if (state.post.likes > 0) ...[
                        const Divider(height: 1),
                        PostLikesSection(
                          likesCount: state.post.likes,
                          likes: state.likes,
                          isLoading: state.isLoadingLikes,
                          postId: state.post.id,
                          onTap: () {
                            showPostLikesBottomSheet(
                              context,
                              postId: state.post.id,
                              initialLikes: state.likes,
                            );
                          },
                        ),
                      ],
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
}
