// import 'package:flutter/material.dart';
// import 'package:unity/models/post_model.dart';
// import 'package:unity/services/post_service.dart';
// import 'package:unity/services/api_service.dart';
// import 'package:unity/features/home/presentation/widgets/post_card/post_card.dart';
// import 'package:unity/theme/color/app_color.dart';
// import 'package:unity/theme/typography/app_typography.dart';
// import 'package:unity/theme/avatar/app_avatar_sizes.dart';
// import 'dart:convert';

// import 'package:unity/shared_widgets/shared_app_bar.dart';
// import 'package:unity/services/peer_service.dart';
// import 'package:unity/widgets/animated_rank_avatar.dart';

// class PostDetailScreen extends StatefulWidget {
//   final PostModel post;

//   const PostDetailScreen({super.key, required this.post});

//   @override
//   State<PostDetailScreen> createState() => _PostDetailScreenState();
// }

// class _PostDetailScreenState extends State<PostDetailScreen> {
//   final PostService _postService = PostService();
//   final ApiService _apiService = ApiService();
//   final PeerService _peerService = PeerService();
//   final TextEditingController _commentController = TextEditingController();
//   final ScrollController _scrollController = ScrollController();
//   late PostModel _post;
//   bool _isLiking = false;
//   List<CommentModel> _comments = [];
//   bool _isLoadingComments = false;
//   bool _isAddingComment = false;
//   List<LikeModel> _likes = [];
//   bool _isLoadingLikes = false;
//   bool _showLikesList = false;
//   String? _currentUserId;
//   String? _currentUserDisplayName;

//   @override
//   void initState() {
//     super.initState();
//     _post = widget.post;
//     _commentController.addListener(() {
//       setState(() {}); // Update UI when text changes
//     });
//     _loadComments();
//     _loadLikes();
//     _loadCurrentUserFromSession();
//   }

//   /// Parses display name from `/auth/me` (and nested `user`) payloads.
//   String? _parseSessionDisplayName(Map<String, dynamic> m) {
//     for (final k in [
//       'display_name',
//       'displayName',
//       'name',
//       'full_name',
//       'fullName',
//     ]) {
//       final v = m[k];
//       if (v != null) {
//         final s = v.toString().trim();
//         if (s.isNotEmpty) return s;
//       }
//     }
//     final fn = '${m['first_name'] ?? m['firstName'] ?? ''}'.trim();
//     final ln = '${m['last_name'] ?? m['lastName'] ?? ''}'.trim();
//     final combined = '$fn $ln'.trim();
//     if (combined.isNotEmpty) return combined;
//     final email = m['email']?.toString().trim();
//     if (email != null && email.contains('@')) return email.split('@').first;
//     return null;
//   }

//   /// Current user id + display name from auth/me (for like list when API omits liker name).
//   Future<void> _loadCurrentUserFromSession() async {
//     try {
//       final response = await _apiService.get('/auth/me', requiresAuth: true);
//       if (response.statusCode == 200 || response.statusCode == 201) {
//         final data = jsonDecode(response.body) as Map<String, dynamic>;
//         final payload = data['data'] ?? data;
//         if (payload is! Map) return;
//         final root = Map<String, dynamic>.from(payload);
//         final nestedUser = root['user'];
//         final userMap = nestedUser is Map
//             ? Map<String, dynamic>.from(nestedUser)
//             : root;
//         if (mounted) {
//           setState(() {
//             _currentUserId =
//                 userMap['id']?.toString() ?? root['id']?.toString();
//             _currentUserDisplayName =
//                 _parseSessionDisplayName(userMap) ??
//                 _parseSessionDisplayName(root);
//           });
//         }
//       }
//     } catch (e) {
//       // Leave session fields null
//     }
//   }

//   @override
//   void dispose() {
//     _commentController.dispose();
//     _scrollController.dispose();
//     super.dispose();
//   }

//   Future<void> _loadComments() async {
//     setState(() {
//       _isLoadingComments = true;
//     });

//     try {
//       final result = await _postService.fetchComments(_post.id);

//       if (mounted) {
//         if (result['success'] == true) {
//           final items = result['data']?['items'] as List<dynamic>? ?? [];
//           setState(() {
//             _comments = items
//                 .map(
//                   (item) => CommentModel.fromJson(item as Map<String, dynamic>),
//                 )
//                 .toList();
//             _isLoadingComments = false;
//           });
//         } else {
//           setState(() {
//             _comments = [];
//             _isLoadingComments = false;
//           });
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() {
//           _comments = [];
//           _isLoadingComments = false;
//         });
//       }
//     }
//   }

//   Future<void> _loadLikes() async {
//     setState(() {
//       _isLoadingLikes = true;
//     });

//     try {
//       final result = await _postService.fetchLikes(_post.id);

//       if (mounted) {
//         if (result['success'] == true) {
//           final items = result['data']?['items'] as List<dynamic>? ?? [];
//           setState(() {
//             _likes = items
//                 .map((item) => LikeModel.fromJson(item as Map<String, dynamic>))
//                 .toList();
//             _isLoadingLikes = false;
//           });
//         } else {
//           setState(() {
//             _likes = [];
//             _isLoadingLikes = false;
//           });
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() {
//           _likes = [];
//           _isLoadingLikes = false;
//         });
//       }
//     }
//   }

//   Future<void> _handleLike() async {
//     if (_isLiking) return;

//     setState(() {
//       _isLiking = true;
//       // Optimistic update
//       _post = _post.copyWith(
//         isLiked: !_post.isLiked,
//         likes: _post.isLiked ? _post.likes - 1 : _post.likes + 1,
//       );
//     });

//     try {
//       final result = _post.isLiked
//           ? await _postService.unlikePost(_post.id)
//           : await _postService.likePost(_post.id);

//       if (mounted) {
//         if (result['success'] == true) {
//           final likeCount = result['like_count'] as int?;
//           if (likeCount != null) {
//             setState(() {
//               _post = _post.copyWith(likes: likeCount);
//             });
//           }
//           // Reload likes to reflect the change
//           _loadLikes();
//         } else {
//           // Revert optimistic update on error
//           setState(() {
//             _post = _post.copyWith(
//               isLiked: !_post.isLiked,
//               likes: _post.isLiked ? _post.likes + 1 : _post.likes - 1,
//             );
//           });
//           if (mounted) {
//             ScaffoldMessenger.of(context).showSnackBar(
//               SnackBar(
//                 content: Text(result['message'] ?? 'Failed to update like'),
//                 backgroundColor: Colors.red,
//               ),
//             );
//           }
//         }
//       }
//     } catch (e) {
//       // Revert optimistic update on error
//       if (mounted) {
//         setState(() {
//           _post = _post.copyWith(
//             isLiked: !_post.isLiked,
//             likes: _post.isLiked ? _post.likes + 1 : _post.likes - 1,
//           );
//         });
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('Error updating like'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } finally {
//       if (mounted) {
//         setState(() {
//           _isLiking = false;
//         });
//       }
//     }
//   }

//   void _handleComment() {
//     // Scroll to comments section
//     Future.delayed(const Duration(milliseconds: 100), () {
//       if (_scrollController.hasClients) {
//         _scrollController.animateTo(
//           _scrollController.position.maxScrollExtent,
//           duration: const Duration(milliseconds: 300),
//           curve: Curves.easeOut,
//         );
//       }
//       // Focus on comment input
//       FocusScope.of(context).requestFocus(FocusNode());
//       Future.delayed(const Duration(milliseconds: 350), () {
//         FocusScope.of(context).requestFocus(FocusNode());
//       });
//     });
//   }

//   Future<void> _addComment() async {
//     final content = _commentController.text.trim();
//     if (content.isEmpty || _isAddingComment) return;

//     setState(() {
//       _isAddingComment = true;
//     });

//     try {
//       final result = await _postService.addComment(_post.id, content);

//       if (mounted) {
//         if (result['success'] == true) {
//           _commentController.clear();
//           // Reload comments to show the new one
//           await _loadComments();
//           // Update post comment count
//           setState(() {
//             _post = _post.copyWith(comments: _post.comments + 1);
//           });
//         } else {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text(result['message'] ?? 'Failed to add comment'),
//               backgroundColor: Colors.red,
//             ),
//           );
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('Error adding comment'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } finally {
//       if (mounted) {
//         setState(() {
//           _isAddingComment = false;
//         });
//       }
//     }
//   }

//   void _handleShare() {
//     // TODO: Implement share functionality
//     ScaffoldMessenger.of(
//       context,
//     ).showSnackBar(const SnackBar(content: Text('Share feature coming soon')));
//   }

//   Future<void> _handleDelete() async {
//     try {
//       final result = await _postService.deletePost(_post.id);

//       if (mounted) {
//         if (result['success'] == true) {
//           // Navigate back with result indicating post was deleted
//           Navigator.pop(
//             context,
//             true,
//           ); // Return true to indicate post was deleted
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(
//               content: Text('Post deleted successfully'),
//               backgroundColor: Colors.green,
//             ),
//           );
//         } else {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text(result['message'] ?? 'Failed to delete post'),
//               backgroundColor: Colors.red,
//             ),
//           );
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Error deleting post: ${e.toString()}'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     }
//   }

//   void _handleReport() {
//     // TODO: Implement report functionality
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Report Post'),
//         content: const Text('Are you sure you want to report this post?'),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: const Text('Cancel'),
//           ),
//           TextButton(
//             onPressed: () {
//               Navigator.pop(context);
//               ScaffoldMessenger.of(
//                 context,
//               ).showSnackBar(const SnackBar(content: Text('Post reported')));
//             },
//             child: const Text('Report', style: TextStyle(color: Colors.red)),
//           ),
//         ],
//       ),
//     );
//   }

//   Future<void> _handleBlock() async {
//     final confirm = await showDialog<bool>(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Block User'),
//         content: Text('Are you sure you want to block ${_post.userName}? All their posts will be removed from your feed.'),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context, false),
//             child: const Text('Cancel'),
//           ),
//           TextButton(
//             onPressed: () => Navigator.pop(context, true),
//             style: TextButton.styleFrom(foregroundColor: AppColor.error),
//             child: const Text('Block'),
//           ),
//         ],
//       ),
//     );

//     if (confirm == true) {
//       final success = await _peerService.blockPeer(_post.userId);
//       if (success) {
//         if (mounted) {
//           Navigator.pop(context, true); // Pop back to feed
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(content: Text('User blocked successfully')),
//           );
//         }
//       }
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: SharedAppBar(
      
//         title: Text('Post',),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.more_vert, color: Colors.black),
//             onPressed: _handleReport,
//           ),
//         ],
//       ),
//       body: Column(
//         children: [
//           Expanded(
//             child: SingleChildScrollView(
//               controller: _scrollController,
//               child: Column(
//                 children: [
//                   PostCard(
//                     post: _post,
//                     onLike: _handleLike,
//                     onComment: _handleComment,
//                     onShare: _handleShare,
//                     onReport: _handleReport,
//                     onBlock: _handleBlock,
//                     onDelete: _handleDelete,
//                     currentUserId: _currentUserId,
//                   ),
//                   const Divider(height: 1),
//                   _buildLikesSection(),
//                   const Divider(height: 1),
//                   _buildCommentsSection(),
//                 ],
//               ),
//             ),
//           ),
//           _buildCommentInput(),
//         ],
//       ),
//     );
//   }

//   Widget _buildLikesSection() {
//     if (_isLoadingLikes) {
//       return const Padding(
//         padding: EdgeInsets.all(20.0),
//         child: Center(child: CircularProgressIndicator()),
//       );
//     }

//     if (_likes.isEmpty) {
//       return const SizedBox.shrink();
//     }

//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           GestureDetector(
//             onTap: () {
//               setState(() {
//                 _showLikesList = !_showLikesList;
//               });
//             },
//             child: Row(
//               children: [
//                 const Icon(Icons.favorite, color: Colors.red, size: 18),
//                 const SizedBox(width: 8),
//                 Text(
//                   '${_likes.length} ${_likes.length == 1 ? 'like' : 'likes'}',
//                   style: AppTypography.listTitle.semiBold.withColor(
//                     Colors.black,
//                   ),
//                 ),
//                 const Spacer(),
//                 Icon(
//                   _showLikesList ? Icons.expand_less : Icons.expand_more,
//                   color: Colors.grey.shade600,
//                 ),
//               ],
//             ),
//           ),
//           if (_showLikesList) ...[
//             const SizedBox(height: 12),
//             ListView.builder(
//               shrinkWrap: true,
//               physics: const NeverScrollableScrollPhysics(),
//               itemCount: _likes.length,
//               itemBuilder: (context, index) {
//                 return _buildLikeItem(_likes[index]);
//               },
//             ),
//           ],
//         ],
//       ),
//     );
//   }

//   Widget _buildLikeItem(LikeModel like) {
//     final isMe =
//         _currentUserId != null &&
//         like.userId.isNotEmpty &&
//         like.userId == _currentUserId;
//     final resolvedName =
//         (like.userName == 'Unknown User' || like.userName.trim().isEmpty) &&
//             isMe &&
//             (_currentUserDisplayName != null &&
//                 _currentUserDisplayName!.trim().isNotEmpty)
//         ? _currentUserDisplayName!.trim()
//         : like.userName.trim().isEmpty
//         ? 'User'
//         : like.userName;

//     return Padding(
//       padding: const EdgeInsets.only(bottom: 12.0),
//       child: Row(
//         children: [
//           // Avatar
//           AnimatedRankAvatar(
//             avatarUrl: like.userAvatar,
//             userName: resolvedName,
//             size: AppAvatarSizes.getDiameter(AppAvatarSizes.medium),
//           ),
//           const SizedBox(width: 12),
//           // User name
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   resolvedName,
//                   style: AppTypography.listTitle.semiBold.withColor(
//                     Colors.black,
//                   ),
//                 ),
//                 const SizedBox(height: 2),
//                 Text(
//                   like.timeAgo,
//                   style: AppTypography.caption.withColor(Colors.grey.shade600),
//                 ),
//               ],
//             ),
//           ),
//           // Heart icon
//           Icon(Icons.favorite, size: 18, color: Colors.red.shade400),
//         ],
//       ),
//     );
//   }

//   Widget _buildCommentsSection() {
//     if (_isLoadingComments) {
//       return const Padding(
//         padding: EdgeInsets.all(20.0),
//         child: Center(child: CircularProgressIndicator()),
//       );
//     }

//     if (_comments.isEmpty) {
//       return Padding(
//         padding: const EdgeInsets.all(40.0),
//         child: Column(
//           children: [
//             Icon(Icons.comment_outlined, size: 48, color: Colors.grey.shade400),
//             const SizedBox(height: 16),
//             Text(
//               'No comments yet',
//               style: AppTypography.titleSmall.medium.withColor(
//                 Colors.grey.shade600,
//               ),
//             ),
//             const SizedBox(height: 8),
//             Text(
//               'Be the first to comment!',
//               style: AppTypography.body.withColor(Colors.grey.shade500),
//             ),
//           ],
//         ),
//       );
//     }

//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Padding(
//             padding: const EdgeInsets.symmetric(vertical: 12.0),
//             child: Text(
//               'Comments (${_comments.length})',
//               style: AppTypography.titleSmall.withColor(Colors.black),
//             ),
//           ),
//           ListView.builder(
//             shrinkWrap: true,
//             physics: const NeverScrollableScrollPhysics(),
//             itemCount: _comments.length,
//             itemBuilder: (context, index) {
//               return _buildCommentItem(_comments[index]);
//             },
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildCommentItem(CommentModel comment) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 16.0),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Avatar
//           AnimatedRankAvatar(
//             avatarUrl: comment.userAvatar,
//             userName: comment.userName,
//             size: 40,
//           ),
//           const SizedBox(width: 12),
//           // Comment content
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: Colors.grey.shade100,
//                     borderRadius: BorderRadius.circular(16),
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         comment.userName,
//                         style: AppTypography.listTitle.semiBold.withColor(
//                           Colors.black,
//                         ),
//                       ),
//                       const SizedBox(height: 4),
//                       Text(
//                         comment.content,
//                         style: AppTypography.body
//                             .withColor(Colors.black87)
//                             .copyWith(height: 1.4),
//                       ),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//                 Padding(
//                   padding: const EdgeInsets.only(left: 4.0),
//                   child: Text(
//                     comment.timeAgo,
//                     style: AppTypography.caption.withColor(
//                       Colors.grey.shade600,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildCommentInput() {
//     return Container(
//       decoration: BoxDecoration(
//         color: Colors.white,
//         border: Border(top: BorderSide(color: Colors.grey.shade200, width: 1)),
//       ),
//       padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
//       child: SafeArea(
//         child: Row(
//           children: [
//             // Avatar
//             AnimatedRankAvatar(
//               avatarUrl: _post.userAvatar,
//               userName: _post.userName,
//               size: AppAvatarSizes.getDiameter(AppAvatarSizes.small),
//             ),
//             const SizedBox(width: 12),
//             // Text input
//             Expanded(
//               child: TextField(
//                 controller: _commentController,
//                 decoration: InputDecoration(
//                   hintText: 'Add a comment...',
//                   hintStyle: TextStyle(color: Colors.grey.shade500),
//                   border: OutlineInputBorder(
//                     borderRadius: BorderRadius.circular(24),
//                     borderSide: BorderSide(color: Colors.grey.shade300),
//                   ),
//                   enabledBorder: OutlineInputBorder(
//                     borderRadius: BorderRadius.circular(24),
//                     borderSide: BorderSide(color: Colors.grey.shade300),
//                   ),
//                   focusedBorder: OutlineInputBorder(
//                     borderRadius: BorderRadius.circular(24),
//                     borderSide: BorderSide(
//                       color: AppColor.buttonbackgroundcolor,
//                       width: 2,
//                     ),
//                   ),
//                   contentPadding: const EdgeInsets.symmetric(
//                     horizontal: 16,
//                     vertical: 10,
//                   ),
//                   filled: true,
//                   fillColor: Colors.grey.shade50,
//                 ),
//                 maxLines: null,
//                 textInputAction: TextInputAction.send,
//                 onSubmitted: (_) => _addComment(),
//               ),
//             ),
//             const SizedBox(width: 8),
//             // Send button
//             IconButton(
//               icon: _isAddingComment
//                   ? const SizedBox(
//                       width: 20,
//                       height: 20,
//                       child: CircularProgressIndicator(strokeWidth: 2),
//                     )
//                   : Icon(
//                       Icons.send,
//                       color: _commentController.text.trim().isEmpty
//                           ? Colors.grey.shade400
//                           : AppColor.buttonbackgroundcolor,
//                     ),
//               onPressed:
//                   _commentController.text.trim().isEmpty || _isAddingComment
//                   ? null
//                   : _addComment,
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

