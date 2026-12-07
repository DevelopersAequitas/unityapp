import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/offline_prompt_dialog.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../domain/entities/testimonial_entity.dart';
import '../../domain/usecases/get_given_testimonials_usecase.dart';
import '../../domain/usecases/get_received_testimonials_usecase.dart';
import '../../domain/usecases/get_testimonials_leaderboard_usecase.dart';
import '../../domain/usecases/get_user_testimonials_usecase.dart';
import '../bloc/testimonials_bloc.dart';
import '../bloc/testimonials_event.dart';
import '../bloc/testimonials_state.dart';
import '../widgets/add_testimonial_fab.dart';
import '../widgets/testimonial_empty_state.dart';
import '../widgets/testimonial_error_view.dart';
import '../widgets/testimonial_leaderboard_view.dart';
import '../widgets/testimonial_list_view.dart';
import '../widgets/testimonial_skeleton_list.dart';
import '../widgets/testimonial_success_sheet.dart';
import '../widgets/testimonials_bottom_nav.dart';

class TestimonialsScreen extends StatelessWidget {
  final bool isModal;
  final TestimonialTab initialTab;

  const TestimonialsScreen({
    super.key,
    this.isModal = false,
    this.initialTab = TestimonialTab.received,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) {
        final bloc = TestimonialsBloc(
          getReceivedTestimonialsUseCase: ctx.read<GetReceivedTestimonialsUseCase>(),
          getGivenTestimonialsUseCase: ctx.read<GetGivenTestimonialsUseCase>(),
          getUserTestimonialsUseCase: ctx.read<GetUserTestimonialsUseCase>(),
          getTestimonialsLeaderboardUseCase: ctx.read<GetTestimonialsLeaderboardUseCase>(),
        )..add(TestimonialsTabChanged(initialTab));
        return bloc;
      },
      child: _TestimonialsView(isModal: isModal),
    );
  }
}

class _TestimonialsView extends StatefulWidget {
  final bool isModal;
  const _TestimonialsView({required this.isModal});

  @override
  State<_TestimonialsView> createState() => _TestimonialsViewState();
}

class _TestimonialsViewState extends State<_TestimonialsView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      final bloc = context.read<TestimonialsBloc>();
      if (bloc.state.activeTab == TestimonialTab.received) {
        bloc.add(const TestimonialsLoadMoreReceivedRequested());
      } else if (bloc.state.activeTab == TestimonialTab.given) {
        bloc.add(const TestimonialsLoadMoreGivenRequested());
      }
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAddTestimonial() async {
    if (!OfflineGuard.check(context, actionName: 'give testimonials')) {
      return;
    }
    final result = await Navigator.pushNamed(context, AppRoutes.addTestimonial);
    if (!mounted || result == null) return;

    if (result is Map && result['success'] == true) {
      final createdTestimonial = result['testimonial'];
      final coins = (result['coinsEarned'] as int?) ??
          (createdTestimonial is TestimonialEntity ? createdTestimonial.coinsEarned : null);
      final impact = (result['impactEarned'] as int?) ??
          (createdTestimonial is TestimonialEntity ? createdTestimonial.impactEarned : null);

      context.read<TestimonialsBloc>().add(const TestimonialsTabChanged(TestimonialTab.given));
      if (createdTestimonial is TestimonialEntity) {
        context.read<TestimonialsBloc>().add(TestimonialCreatedLocally(createdTestimonial));
      }
      context.read<TestimonialsBloc>().add(const TestimonialsFetchGivenRequested(forceRefresh: true));

      if (mounted) {
        TestimonialSuccessSheet.show(
          context,
          coinsEarned: coins,
          impactEarned: impact,
          onDone: () => Navigator.pop(context),
          onAddAnother: () {
            Navigator.pop(context);
            _openAddTestimonial();
          },
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppColor.darkBackground : AppColor.lightBackground,
      appBar: AppCommonBar(
        title: 'Testimonials',
        showBack: Navigator.canPop(context),
        showSearch: true,
        isSearching: _isSearching,
        searchController: _searchController,
        searchHint: 'Search by peer, city, company...',
        onSearchTap: () => setState(() => _isSearching = true),
        onSearchChanged: (q) => context.read<TestimonialsBloc>().add(TestimonialsSearchChanged(q)),
        onSearchClose: () {
          _searchController.clear();
          context.read<TestimonialsBloc>().add(const TestimonialsSearchChanged(''));
          setState(() => _isSearching = false);
        },
        showNotifications: false,
        showProfile: false,
        showChat: false,
        onProfileTap: () => Navigator.pushNamed(context, AppRoutes.profile),
        onBackTap: Navigator.canPop(context) ? () => Navigator.pop(context) : null,
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ResponsiveContainer(
          child: BlocBuilder<TestimonialsBloc, TestimonialsState>(
            builder: (context, state) {
              if (state.activeTab == TestimonialTab.leaderboard) {
                return const TestimonialLeaderboardView();
              }
              return _buildBodyContent(context, state);
            },
          ),
        ),
      ),
      bottomNavigationBar: BlocBuilder<TestimonialsBloc, TestimonialsState>(
        buildWhen: (prev, curr) => prev.activeTab != curr.activeTab,
        builder: (context, state) {
          return TestimonialsBottomNav(
            activeTab: state.activeTab,
            onTabChanged: (tab) => context
                .read<TestimonialsBloc>()
                .add(TestimonialsTabChanged(tab)),
          );
        },
      ),
      floatingActionButton: AddTestimonialFab(onTap: _openAddTestimonial),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildBodyContent(BuildContext context, TestimonialsState state) {
    final activeTab = state.activeTab;
    final status = state.currentStatus;
    final list = state.currentList;

    if ((status == TestimonialsStatus.initial ||
            status == TestimonialsStatus.loading) &&
        list.isEmpty) {
      return const TestimonialSkeletonList();
    }
    if (status == TestimonialsStatus.failure && list.isEmpty) {
      return TestimonialErrorView(
        onRetry: () {
          final isRec = activeTab == TestimonialTab.received;
          context.read<TestimonialsBloc>().add(isRec
              ? const TestimonialsFetchReceivedRequested(forceRefresh: true)
              : const TestimonialsFetchGivenRequested(forceRefresh: true));
        },
      );
    }
    if (list.isEmpty) {
      return TestimonialEmptyState(
        tab: activeTab,
        searchQuery: state.searchQuery,
        // No inline button: the floating Add button is always shown here.
      );
    }
    return TestimonialListView(
      testimonials: list.cast(),
      tabType: activeTab == TestimonialTab.received ? 'received' : 'given',
      scrollController: _scrollController,
      isLoadingMore: state.isLoadingMore,
      onRefresh: () async {
        final isRec = activeTab == TestimonialTab.received;
        context.read<TestimonialsBloc>().add(isRec
            ? const TestimonialsFetchReceivedRequested(forceRefresh: true)
            : const TestimonialsFetchGivenRequested(forceRefresh: true));
      },
    );
  }
}
