import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_state.dart';

import 'package:unity/features/home/presentation/bloc/home_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_state.dart';
import 'package:unity/features/home/presentation/widgets/home_app_bar.dart';
import 'package:unity/features/home/presentation/widgets/home_feed.dart';
import 'package:unity/features/home/presentation/widgets/home_membership_banner.dart';
import 'package:unity/features/maintenance/presentation/widgets/scheduled_maintenance_banner.dart';
import 'package:unity/core/constants/app_environment.dart';

import 'package:unity/models/post_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/widgets/comment_bottom_sheet.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/screen/report_post_dialog_home.dart';
import 'package:unity/screen/edit_post_screen.dart';
import 'package:unity/bloc/my_circles/my_circles_bloc.dart';
import 'package:unity/bloc/my_circles/my_circles_event.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/services/circle_chat_service.dart';
import 'package:unity/services/circle_chat_cache_service.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/coin_service.dart';

class HomeScreen extends StatefulWidget {
  final bool isNestedTab;
  final GlobalKey<HomeFeedState>? feedKey;

  const HomeScreen({super.key, this.isNestedTab = false, this.feedKey});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with AutomaticKeepAliveClientMixin {
  final GlobalKey<HomeFeedState> _feedKey = GlobalKey<HomeFeedState>();
  final ApiService _apiService = ApiService();

  @override
  bool get wantKeepAlive => true;

  void _handleLike(BuildContext context, PostModel post) {
    context.read<PostFeedBloc>().add(
      ToggleLikeEvent(postId: post.id, isLiked: post.isLiked),
    );
  }

  Future<void> _handleComment(BuildContext context, PostModel post) async {
    final updatedPost = await showModalBottomSheet<PostModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentBottomSheet(post: post),
    );

    if (updatedPost != null && updatedPost.comments != post.comments) {
      if (!context.mounted) return;
      context.read<PostFeedBloc>().add(const RefreshPostsEvent());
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

      final shareLink = 'https://${AppEnvironment.appDomain}/share?type=post&id=${post.id}';
      final postUserName = post.userName.trim().toLowerCase().startsWith('peer ')
          ? post.userName.trim()
          : 'Peer ${post.userName.trim()}';
      final shareText = buffer.toString().trim().isNotEmpty
          ? '${buffer.toString().trim()}\n\n$shareLink'
          : 'Check out this post from $postUserName:\n$shareLink';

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
                subject: 'Post from $postUserName',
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
          subject: 'Post from $postUserName',
          sharePositionOrigin: sharePositionOrigin,
        ),
      );
      } catch (e) {
        if (context.mounted) {
          AppSnackBar.showError(context, 'Error sharing post: $e');
        }
      }
  }

  void _handleReport(BuildContext context, PostModel post) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return ReportPostDialogHomeScreen(post: post, apiService: _apiService);
      },
    );
  }

  Future<void> _handleBlock(BuildContext context, PostModel post) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Block User'),
        content: Text(
          'Are you sure you want to block ${post.userName}? All their posts will be removed from your feed.',
        ),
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
      context.read<PostFeedBloc>().add(BlockUserEvent(userId: post.userId));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User blocked successfully')),
      );
    }
  }

  // void _onTabTapped(BuildContext context, int index) {
  //   if (index == 2) {
  //     showActivitiesBottomSheet(context);
  //     return;
  //   }

  //   if (index == 0) {
  //     _feedKey.currentState?.scrollToTop();
  //   } else {
  //     if (!isNestedTab) {
  //       Navigator.pushAndRemoveUntil(
  //         context,
  //         MaterialPageRoute(
  //           builder: (context) => MainLayoutScreen(initialIndex: index),
  //         ),
  //         (route) => false,
  //       );
  //     } else {
  //       final mainLayoutState = context.findAncestorStateOfType<MainLayoutScreenState>();
  //       mainLayoutState?.changeTab(index);
  //     }
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => MyCirclesBloc(
            circleService: CircleService(),
            chatService: CircleChatService(),
            cacheService: CircleChatCacheService(),
          )..add(FetchMyCirclesEvent()),
        ),
      ],
      child: BlocListener<CoinBloc, CoinState>(
listener: (context, state) async {
  final isCurrent = ModalRoute.of(context)?.isCurrent ?? false;
  if (isCurrent && state is CoinLoaded && state.hasIncreased) {
    final String coinName = AppEnvironment.product == Product.fampreneur
        ? 'Fem Coins'
        : (AppEnvironment.product == Product.greenpreneur
            ? 'Greenpreneur Coins'
            : 'Peers Global Coins');
    String message = coinName;
    String? activityName;
    int? impactEarned;
    String? transactionId;
    DateTime? transactionTime;
    final coinService = CoinService();
    try {
      final result = await coinService.fetchCoinHistory();
      if (result['success'] == true && result['data'] != null) {
        final data = result['data'] as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];
        if (items.isNotEmpty) {
          final latestItem = items.first as Map<String, dynamic>;
          transactionId = latestItem['id']?.toString();
          final createdAtStr = latestItem['created_at']?.toString();
          if (createdAtStr != null) {
            transactionTime = DateTime.tryParse(createdAtStr)?.toLocal();
          }

          final activityType =
              latestItem['activity_type']?.toString().toLowerCase() ??
              '';
          final reasonLabel =
              latestItem['reason_label']?.toString().toLowerCase() ??
              '';
          final activityTitle =
              latestItem['activity_title']?.toString().toLowerCase() ??
              '';
          final rawActivityTitle = latestItem['activity_title']?.toString();
          final rawReasonLabel = latestItem['reason_label']?.toString();
          
          activityName = rawActivityTitle ?? rawReasonLabel;
          if (activityName != null && activityName.toLowerCase().startsWith('activity:')) {
            activityName = activityName.substring(9).trim();
          }

          final combined = '$activityType $reasonLabel $activityTitle';
          if (combined.contains('business') ||
              combined.contains('deal') ||
              combined.contains('thank')) {
            message = '$coinName for Business Deal';
          } else if (combined.contains('p2p') ||
              combined.contains('meeting')) {
            message = '$coinName for P2P Meeting';
          } else if (combined.contains('referral')) {
            message = '$coinName for Referral Passed';
          } else if (combined.contains('testimonial')) {
            message = '$coinName for Testimonial';
          } else if (combined.contains('requirement')) {
            message = '$coinName for Requirement';
          }

          if (combined.contains('business') ||
              combined.contains('deal') ||
              combined.contains('thank') ||
              combined.contains('testimonial')) {
            impactEarned = 5;
          } else if (combined.contains('p2p') ||
              combined.contains('meeting') ||
              combined.contains('referral')) {
            impactEarned = 1;
          }

          if (latestItem['impact_delta'] != null && int.tryParse(latestItem['impact_delta'].toString()) != null && int.parse(latestItem['impact_delta'].toString()) > 0) {
            impactEarned = int.tryParse(latestItem['impact_delta'].toString());
          } else if (latestItem['impact'] != null && int.tryParse(latestItem['impact'].toString()) != null && int.parse(latestItem['impact'].toString()) > 0) {
            impactEarned = int.tryParse(latestItem['impact'].toString());
          }
        }
      }
    } catch (_) {}

    // Suppress if the transaction occurred before the current app session started
    if (transactionTime != null && transactionTime.isBefore(CoinNotificationDialog.appStartTime.subtract(const Duration(minutes: 1)))) {
      return;
    }

    if (!context.mounted) return;
    await CoinNotificationDialog.show(
      context,
      coinsEarned: state.increaseAmount ?? 0,
      message: message,
      activityName: activityName,
      impactEarned: impactEarned,
      transactionId: transactionId,
    );
  }
},
            
        child: BlocBuilder<HomeBloc, HomeState>(
          builder: (context, homeState) {
            return BlocBuilder<CoinBloc, CoinState>(
              builder: (context, coinState) {
                int coins = 0;
                if (coinState is CoinLoaded) {
                  coins = coinState.coinsBalance;
                }

                return Container(
                  decoration: BoxDecoration(
                    gradient: AppColor.screenGradient,
                  ),
                  child: Scaffold(
                    backgroundColor: Colors.transparent,
                    extendBodyBehindAppBar: false,
                    appBar: const HomeAppBar(),
                    body: Column(
                      children: [
                        const ScheduledMaintenanceBanner(),
                        if (homeState.profile != null)
                          HomeMembershipBanner(profile: homeState.profile!),
                        Expanded(
                          child: HomeFeed(
                            key: widget.feedKey ?? _feedKey,
                            profile: homeState.profile,
                            livesImpacted: homeState.totalImpactCount,
                            coins: coins,
                            onLike: (post) => _handleLike(context, post),
                            onComment: (post) => _handleComment(context, post),
                            onShare: (post) => _handleShare(context, post),
                            onReport: (post) => _handleReport(context, post),
                            onBlock: (post) => _handleBlock(context, post),
                            onDelete: (post) {
                              context.read<PostFeedBloc>().add(
                                    DeletePostEvent(postId: post.id),
                                  );
                            },
                            onEdit: (post) async {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => EditPostScreen(post: post),
                                ),
                              );
                              if (result == true && context.mounted) {
                                context.read<PostFeedBloc>().add(const RefreshPostsEvent());
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
