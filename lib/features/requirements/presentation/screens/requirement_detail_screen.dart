

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/database_service.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/services/requirement_share_service.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/error_state_view.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/requirement_share_card.dart';

import '../../domain/entities/requirement.dart';
import '../bloc/requirement_bloc.dart';
import '../bloc/requirement_event.dart';
import '../bloc/requirement_state.dart';
import '../widgets/requirement_attachments.dart';
import '../widgets/requirement_comments_section.dart';
import '../widgets/requirement_detail_widgets.dart';
import '../widgets/requirement_user_section.dart';

class RequirementDetailScreen extends StatefulWidget {
  final Requirement? requirement;
  final String? requirementId;
  final bool isOwner;

  const RequirementDetailScreen({
    super.key,
    this.requirement,
    this.requirementId,
    this.isOwner = false,
  }) : assert(
          requirement != null || requirementId != null,
          'Either requirement or requirementId must be provided',
        );

  @override
  State<RequirementDetailScreen> createState() => _RequirementDetailScreenState();
}

class _RequirementDetailScreenState extends State<RequirementDetailScreen> {
  final GlobalKey _shareKey = GlobalKey();
  final TextEditingController _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<CommentModel> _comments = [];
  bool _isProcessing = false;
  bool _isSubmittingComment = false;
  Requirement? _localRequirement;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _localRequirement = widget.requirement;
    _refreshAccessAndFetch();
  }

  @override
  void dispose() {
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _refreshAccessAndFetch() async {
    await AccessControlService.refreshFromServerIfPossible();
    if (!mounted) return;
    final reqId = _localRequirement?.id ?? widget.requirementId;
    final postId = _localRequirement?.postId;
    if (_localRequirement == null && reqId != null) {
      // Bloc will fetch requirement, and on RequirementDetailLoaded it will fire comments fetch
      context.read<RequirementBloc>().add(FetchRequirementByIdEvent(reqId));
    } else if (reqId != null) {
      // Requirement already available, just load comments via bloc
      try {
        context.read<RequirementBloc>().add(FetchRequirementCommentsEvent(reqId, postId: postId));
      } catch (e) {
        debugPrint('Comments event notification: $e');
      }
    }
    if (mounted) setState(() {});
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSendComment() async {
    final text = _commentController.text.trim();
    final reqId = _localRequirement?.id ?? widget.requirementId;
    final postId = _localRequirement?.postId;
    if (text.isEmpty || reqId == null || _isSubmittingComment) return;

    setState(() => _isSubmittingComment = true);

    await MembersCacheService.instance.getCurrentUserProfile();
    if (!mounted) return;
    final currentUserId = MembersCacheService.instance.currentUserId ?? '';
    final currentUserName = MembersCacheService.instance.currentUserDisplayName ?? 'You';
    final currentUserAvatar = MembersCacheService.instance.currentUserAvatarUrl ?? '';

    final optimisticComment = CommentModel(
      id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
      userId: currentUserId,
      userName: currentUserName.isNotEmpty ? currentUserName : 'You',
      userAvatar: currentUserAvatar,
      content: text,
      timestamp: DateTime.now(),
    );

    setState(() {
      _comments.removeWhere((c) => c.id.startsWith('temp_') && c.content == text);
      _comments.add(optimisticComment);
      _commentController.clear();
    });
    _scrollToBottom();

    try {
      context.read<RequirementBloc>().add(AddRequirementCommentEvent(reqId, text, postId: postId));
    } catch (e) {
      debugPrint('Add comment event notification: $e');
    }

    try {
      final jsonList = _comments.map((c) => c.toJson()).toList();
      DatabaseService.instance.set('req_comments_$reqId', jsonList);
      if (postId != null && postId.isNotEmpty) {
        DatabaseService.instance.set('req_comments_$postId', jsonList);
        DatabaseService.instance.set('post_comments_$postId', jsonList);
      }
    } catch (_) {}
  }

  Future<void> _handleShare() async {
    if (_isProcessing || _localRequirement == null) return;
    setState(() => _isProcessing = true);
    try {
      final appTitle = AppEnvironment.product == Product.fampreneur
          ? 'Fempreneur Unity'
          : (AppEnvironment.product == Product.greenpreneur
              ? 'Greenpreneur Unity'
              : 'Peers Global Unity');
      await RequirementShareService.instance.shareRequirement(
        key: _shareKey,
        requirement: _localRequirement!,
        shareText:
            'Check out this requirement: ${_localRequirement!.subject} on $appTitle!',
      );
    } catch (e) {
      if (mounted) AppSnackBar.show(context, message: 'Error sharing: $e', type: SnackBarType.error);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleSave() async {
    if (_isProcessing || _localRequirement == null) return;
    setState(() => _isProcessing = true);
    try {
      await RequirementShareService.instance.saveRequirementImage(
        key: _shareKey,
        requirement: _localRequirement!,
      );
      if (mounted) AppSnackBar.show(context, message: 'Image saved successfully!', type: SnackBarType.success);
    } catch (e) {
      if (mounted) AppSnackBar.show(context, message: 'Error saving image: $e', type: SnackBarType.error);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showShareOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Share Requirement', style: AppTypography.title.bold),
            const SizedBox(height: 24),
            ListTile(
              leading: Icon(Iconsax.share, color: AppColor.primary),
              title: const Text('Share as Image Card'),
              onTap: () { Navigator.pop(context); _handleShare(); },
            ),
            ListTile(
              leading: Icon(Iconsax.document_download, color: AppColor.info),
              title: const Text('Save Image Card to Device'),
              onTap: () { Navigator.pop(context); _handleSave(); },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (AccessControlService.isFreePeer && !widget.isOwner) {
      return const RequirementBlockedView();
    }

    return BlocConsumer<RequirementBloc, RequirementState>(
      listener: (context, state) {
        if (state is RequirementSuccess) {
          AppSnackBar.show(context, message: state.message, type: SnackBarType.success);
          if (state.message.contains('completed')) {
            setState(() {
              _localRequirement = _localRequirement?.copyWith(status: 'completed');
            });
          }
        } else if (state is RequirementError) {
          setState(() => _isSubmittingComment = false);
          if (_localRequirement == null) {
            setState(() => _errorMessage = state.message);
          } else {
            AppSnackBar.show(context, message: state.message, type: SnackBarType.error);
          }
        } else if (state is RequirementDetailLoaded) {
          setState(() {
            _localRequirement = state.requirement;
            _errorMessage = null;
          });
          // Only fetch comments if we don't already have them loaded
          if (_comments.isEmpty) {
            context.read<RequirementBloc>().add(FetchRequirementCommentsEvent(state.requirement.id, postId: state.requirement.postId));
          }
        } else if (state is RequirementCommentsLoaded) {
          setState(() {
            // Merge server comments with current list, deduplicating by id
            final Map<String, CommentModel> merged = {
              for (var c in _comments.where((c) => !c.id.startsWith('temp_'))) c.id: c,
            };
            for (var c in state.comments) {
              merged[c.id] = c; // server wins for real ids
            }
            // Re-add any pending temp (optimistic) comments that aren't yet confirmed
            final tempComments = _comments.where((c) => c.id.startsWith('temp_') && !state.comments.any((s) => s.content == c.content && s.userName == c.userName)).toList();
            _comments
              ..clear()
              ..addAll(merged.values)
              ..addAll(tempComments);
          });
        } else if (state is RequirementCommentAdded) {
          setState(() {
            _isSubmittingComment = false;
            // Remove the optimistic temp comment and any duplicate with same content+author
            _comments.removeWhere((c) =>
                c.id.startsWith('temp_') ||
                (c.content == state.comment.content && c.userName == state.comment.userName && c.id != state.comment.id));
            if (!_comments.any((c) => c.id == state.comment.id)) {
              _comments.add(state.comment);
            }
          });
          _scrollToBottom();
          AppSnackBar.show(context, message: 'Comment added successfully', type: SnackBarType.success);
        }
      },
      builder: (context, state) {
        if (_errorMessage != null) {
          return Scaffold(
            appBar: SharedAppBar(titleText: 'Error'),
            body: ErrorStateView(
              onRetry: () {
                setState(() => _errorMessage = null);
                if (widget.requirementId != null) {
                  context.read<RequirementBloc>().add(FetchRequirementByIdEvent(widget.requirementId!));
                }
              },
            ),
          );
        }

        if (_localRequirement == null) {
          return Scaffold(
            appBar: SharedAppBar(titleText: 'Loading...'),
            body: Center(child: CircularProgressIndicator(color: AppColor.primary)),
          );
        }

        return _buildMainContent(_localRequirement!);
      },
    );
  }

  Widget _buildMainContent(Requirement requirement) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(
        titleText: 'Requirement Details',
        actions: [
          IconButton(icon: const Icon(Iconsax.share), onPressed: _showShareOptions),
        ],
      ),
      body: Stack(
        children: [
          if (_isProcessing)
            Positioned(
              left: -9999,
              child: RepaintBoundary(
                key: _shareKey,
                child: Padding(
                  padding: const EdgeInsets.all(40.0),
                  child: RequirementShareCard(requirement: requirement),
                ),
              ),
            ),
          SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (requirement.user != null) ...[
                  RequirementUserSection(user: requirement.user!, isOwner: widget.isOwner),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 24),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(requirement.subject, style: AppTypography.title.bold)),
                    RequirementStatusBadge(requirement: requirement),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Submitted on ${DateFormat('MMM dd, yyyy').format(DateTime.parse(requirement.submittedAt))}',
                  style: AppTypography.caption,
                ),
                const SizedBox(height: 24),
                RequirementDetailInfoChips(requirement: requirement),
                const SizedBox(height: 24),
                Text('Description', style: AppTypography.titleSmall.bold),
                const SizedBox(height: 8),
                Text(requirement.description, style: AppTypography.body),
                RequirementAttachments(media: requirement.media),
                const SizedBox(height: 32),
                const Divider(),
                const SizedBox(height: 24),
                RequirementCommentsSection(
                  comments: _comments,
                  controller: _commentController,
                  isSubmitting: _isSubmittingComment,
                  onSend: _handleSendComment,
                ),
                const SizedBox(height: 48),
                if (widget.isOwner && requirement.isOpen)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        context.read<RequirementBloc>().add(
                              CompleteRequirementEvent(requirement.id, subject: requirement.subject),
                            );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.success,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('Mark as Completed', style: AppTypography.button),
                    ),
                  ),
              ],
            ),
          ),
          if (_isProcessing)
            Container(
              color: Colors.black.withValues(alpha: 0.3),
              child: Center(child: CircularProgressIndicator(color: AppColor.primary)),
            ),
        ],
      ),
    );
  }
}
