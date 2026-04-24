import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leadership_chat/data/datasources/leadership_chat_remote_datasource.dart';
import 'package:unity/features/leadership_chat/data/repositories_impl/leadership_chat_repository_impl.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_circles_bloc.dart';
import 'package:unity/features/leadership_chat/presentation/screens/leadership_chat_screen.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/features/leadership_chat/data/datasources/leadership_chat_cache_service.dart';

class LeadershipCircleListScreen extends StatelessWidget {
  const LeadershipCircleListScreen({super.key});

  @override
  Widget build(BuildContext context) {
<<<<<<< HEAD
    final repository = LeadershipChatRepositoryImpl(
      LeadershipChatRemoteDataSourceImpl(ApiService()),
    );

    final cacheService = LeadershipChatCacheService();

    return BlocProvider(
      create: (context) => LeadershipCirclesBloc(
        circleService: CircleService(),
        repository: repository,
        cacheService: cacheService,
      )..add(FetchLeadershipCirclesEvent()),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: BlocBuilder<LeadershipCirclesBloc, LeadershipCirclesState>(
          builder: (context, state) {
            if (state is LeadershipCirclesLoading) {
              return _buildLoadingState(context);
            } else if (state is LeadershipCirclesError) {
              return _buildErrorState(context, state.message);
            } else if (state is LeadershipCirclesLoaded) {
              if (state.circles.isEmpty) {
                return _buildEmptyState(context);
              }
              return _buildCircleList(context, state.circles);
=======
    return Scaffold(
      backgroundColor: Colors.white,
      body: BlocBuilder<LeadershipCirclesBloc, LeadershipCirclesState>(
        builder: (context, state) {
          if (state is LeadershipCirclesLoading) {
            return _buildLoadingState(context);
          } else if (state is LeadershipCirclesError) {
            return _buildErrorState(context, state.message);
          } else if (state is LeadershipCirclesLoaded) {
            if (state.circles.isEmpty) {
              return _buildEmptyState(context);
>>>>>>> 89206922be56fcf05c33c65a75cc5f708463c6a4
            }
            return _buildCircleList(context, state.circles);
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildCircleList(BuildContext context, List<CircleModel> circles) {
    return _LeadershipCircleListView(circles: circles);
  }
}

class _LeadershipCircleListView extends StatefulWidget {
  final List<CircleModel> circles;
  const _LeadershipCircleListView({required this.circles});

  @override
  State<_LeadershipCircleListView> createState() =>
      _LeadershipCircleListViewState();
}

class _LeadershipCircleListViewState extends State<_LeadershipCircleListView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      final state = context.read<LeadershipCirclesBloc>().state;
      if (state is LeadershipCirclesLoaded &&
          !state.hasReachedMax &&
          !state.isFetchingMore) {
        context.read<LeadershipCirclesBloc>().add(
          LoadMoreLeadershipCirclesEvent(),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        context.read<LeadershipCirclesBloc>().add(
          FetchLeadershipCirclesEvent(),
        );
      },
      color: AppColor.primary,
      child: ListView.separated(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount:
            context.watch<LeadershipCirclesBloc>().state
                    is LeadershipCirclesLoaded &&
                !(context.watch<LeadershipCirclesBloc>().state
                        as LeadershipCirclesLoaded)
                    .hasReachedMax
            ? widget.circles.length + 1
            : widget.circles.length,
        separatorBuilder: (context, index) => const Divider(
          height: 1,
          indent: 80,
          endIndent: 16,
          color: AppColor.borderLight,
        ),
        itemBuilder: (context, index) {
          if (index >= widget.circles.length) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          }
          final circle = widget.circles[index];
          return _LeadershipCircleItem(circle: circle);
        },
      ),
    );
  }
}

class _LeadershipCircleItem extends StatelessWidget {
  final CircleModel circle;
  const _LeadershipCircleItem({required this.circle});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
<<<<<<< HEAD
          gradient: LinearGradient(
            colors: [
              Colors.blue.withValues(alpha: 0.1),
              Colors.blue.withValues(alpha: 0.2),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
=======
          color: AppColor.primary.withOpacity(0.1),
          shape: BoxShape.circle,
>>>>>>> 89206922be56fcf05c33c65a75cc5f708463c6a4
        ),
        child: ClipOval(
          child: circle.icon.startsWith('http')
              ? Image.network(
                  circle.icon,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Image.asset(
                      'assets/circlelogo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Image.asset(
                    'assets/circlelogo.png',
                    fit: BoxFit.contain,
                  ),
                ),
        ),
      ),
      title: Text(
        '${circle.name} (Leaders)',
        style: AppTypography.bodyMedium.semiBold,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        circle.lastMessage ?? 'Leadership Chat',
        style: AppTypography.captionSmall.withColor(AppColor.textSecondary),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColor.textSecondary,
        size: 16,
      ),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => LeadershipChatScreen(circle: circle),
          ),
        );
      },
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
}

Widget _buildLoadingState(BuildContext context) {
  return ListView.builder(
    padding: const EdgeInsets.all(16),
    itemCount: 5,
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
        Icon(
          Icons.lock_person_rounded,
          size: 64,
          color: AppColor.primary.withOpacity(0.2),
        ),
        const SizedBox(height: 16),
        Text('No Leadership Access', style: AppTypography.bodyLarge.semiBold),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: Text(
            'Leadership chat is only available to circle directors and authorized roles.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.withColor(AppColor.textSecondary),
          ),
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
        ElevatedButton(
          onPressed: () => context.read<LeadershipCirclesBloc>().add(
            FetchLeadershipCirclesEvent(),
          ),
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
