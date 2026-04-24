import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/my_circles/my_circles_bloc.dart';
import 'package:unity/bloc/my_circles/my_circles_event.dart';
import 'package:unity/bloc/my_circles/my_circles_state.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/screen/circle_group_chat_screen.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/services/circle_chat_service.dart';
import 'package:unity/services/circle_chat_cache_service.dart';

class CircleChatListScreen extends StatelessWidget {
  const CircleChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => MyCirclesBloc(
        circleService: CircleService(),
        chatService: CircleChatService(),
        cacheService: CircleChatCacheService(),
      )..add(FetchMyCirclesEvent()),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: BlocBuilder<MyCirclesBloc, MyCirclesState>(
          builder: (context, state) {
            if (state is MyCirclesLoading) {
              return _buildLoadingState(context);
            } else if (state is MyCirclesError) {
              return _buildErrorState(context, state.message);
            } else if (state is MyCirclesLoaded) {
              if (state.circles.isEmpty) {
                return _buildEmptyState(context);
              }
              return _buildCircleList(context, state.circles);
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  Widget _buildCircleList(BuildContext context, List<CircleModel> circles) {
    return RefreshIndicator(
      onRefresh: () async {
        context.read<MyCirclesBloc>().add(FetchMyCirclesEvent());
      },
      color: AppColor.primary,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: circles.length,
        separatorBuilder: (context, index) => const Divider(
          height: 1,
          indent: 80,
          endIndent: 16,
          color: AppColor.borderLight,
        ),
        itemBuilder: (context, index) {
          final circle = circles[index];
          return _buildCircleItem(context, circle);
        },
      ),
    );
  }

  Widget _buildCircleItem(BuildContext context, CircleModel circle) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.blue.withValues(alpha: 0.1),
              Colors.blue.withValues(alpha: 0.2),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: ClipOval(
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Image.asset('assets/circlelogo.png', fit: BoxFit.contain),
          ),
        ),
      ),
      title: Text(
        circle.name,
        style: AppTypography.bodyMedium.semiBold,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                circle.lastMessage ?? circle.tagline,
                style: AppTypography.captionSmall
                    .withColor(
                      circle.unreadCount > 0
                          ? AppColor.textPrimary
                          : AppColor.textSecondary,
                    )
                    .copyWith(
                      fontWeight: circle.unreadCount > 0
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (circle.lastMessageTime != null)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  _formatTime(circle.lastMessageTime!),
                  style: AppTypography.captionSmall
                      .withColor(
                        circle.unreadCount > 0
                            ? AppColor.primary
                            : AppColor.textSecondary,
                      )
                      .copyWith(
                        fontSize: 10,
                        fontWeight: circle.unreadCount > 0
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                ),
              ),
          ],
        ),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (circle.unreadCount > 0)
            Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: AppColor.primary,
                shape: BoxShape.circle,
              ),
              child: Text(
                '${circle.unreadCount}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          else if (circle.lastMessage != null)
            const SizedBox(height: 22), // Space to align with chevron
          const SizedBox(height: 4),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColor.textSecondary,
            size: 16,
          ),
        ],
      ),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CircleGroupChatScreen(circle: circle),
          ),
        ).then((_) {
          // Refresh when coming back
          context.read<MyCirclesBloc>().add(FetchMyCirclesEvent());
        });
      },
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 8,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          children: [
            const ShimmerContainer(height: 56, width: 56, borderRadius: 16),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerContainer(
                    height: 16,
                    width: MediaQuery.of(context).size.width * 0.5,
                  ),
                  const SizedBox(height: 8),
                  ShimmerContainer(
                    height: 12,
                    width: MediaQuery.of(context).size.width * 0.3,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColor.primary.withOpacity(0.05),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.forum_outlined,
              size: 64,
              color: AppColor.primary.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'No circles joined yet',
            style: AppTypography.bodyLarge.semiBold,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48),
            child: Text(
              'Join circles from the highlights section to start group chatting with peers.',
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.withColor(AppColor.textSecondary),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () =>
                context.read<MyCirclesBloc>().add(FetchMyCirclesEvent()),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text('Refresh'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 48,
            color: AppColor.error,
          ),
          const SizedBox(height: 16),
          Text(error, style: AppTypography.bodyMedium),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () =>
                context.read<MyCirclesBloc>().add(FetchMyCirclesEvent()),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Color _getBannerColor(String colorName) {
    switch (colorName.toLowerCase()) {
      case 'purple':
        return const Color(0xFF8B5CF6);
      case 'orange':
        return const Color(0xFFF59E0B);
      case 'green':
        return const Color(0xFF10B981);
      case 'blue':
        return const Color(0xFF3B82F6);
      case 'red':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF6366F1);
    }
  }

  IconData _getIcon(String iconName) {
    switch (iconName.toLowerCase()) {
      case 'design':
        return Icons.palette_rounded;
      case 'flame':
        return Icons.local_fire_department_rounded;
      case 'nature':
        return Icons.terrain_rounded;
      case 'project':
        return Icons.rocket_launch_rounded;
      case 'book':
        return Icons.menu_book_rounded;
      default:
        return Icons.groups_rounded;
    }
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    return '${time.day}/${time.month}/${time.year}';
  }
}
