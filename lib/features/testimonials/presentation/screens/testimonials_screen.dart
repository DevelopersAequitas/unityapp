import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/shared_widgets/error_state_view.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'dart:convert';
import '../bloc/testimonial_bloc.dart';
import '../bloc/testimonial_event.dart';
import '../bloc/testimonial_state.dart';
import '../widgets/testimonial_card.dart';
import 'testimonial_form_screen.dart';

class TestimonialsScreen extends StatefulWidget {
  const TestimonialsScreen({super.key});

  @override
  State<TestimonialsScreen> createState() => _TestimonialsScreenState();
}

class _TestimonialsScreenState extends State<TestimonialsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final ApiService _apiService = ApiService();

  int? _testimonialsGivenCount;
  int? _testimonialsReceivedCount;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _loadTabData(_tabController.index);
      }
    });

    // Initial load
    _loadGivenTestimonials();
    _loadStats();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _loadTabData(int tabIndex) {
    _loadStats();
    if (tabIndex == 0) {
      _loadGivenTestimonials();
    } else {
      _loadReceivedTestimonials();
    }
  }

  void _loadGivenTestimonials() {
    context.read<TestimonialBloc>().add(
          const FetchTestimonialsEvent(filter: 'given'),
        );
  }

  void _loadReceivedTestimonials() {
    context.read<TestimonialBloc>().add(
          const FetchTestimonialsEvent(filter: 'received'),
        );
  }

  Future<void> _loadStats() async {
    try {
      final authStorage = AuthStorage();
      final userId = await authStorage.getUserId();
      if (userId == null || userId.isEmpty) {
        return;
      }

      final response = await _apiService.get(
        '/users/$userId/testimonials',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final summary = data['data']['summary'];
          if (summary != null) {
            setState(() {
              final rawGiven = summary['testimonials_given'] ?? summary['given_by_total'];
              final rawReceived = summary['testimonials_received'] ?? summary['given_to_total'];
              
              _testimonialsGivenCount = rawGiven is int
                  ? rawGiven
                  : int.tryParse(rawGiven?.toString() ?? '') ?? 0;
              _testimonialsReceivedCount = rawReceived is int
                  ? rawReceived
                  : int.tryParse(rawReceived?.toString() ?? '') ?? 0;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading testimonial stats: $e');
    }
  }

  int _getGivenCount(TestimonialState state) {
    return _testimonialsGivenCount ?? state.givenTestimonials.length;
  }

  int _getReceivedCount(TestimonialState state) {
    return _testimonialsReceivedCount ?? state.receivedTestimonials.length;
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 0,
          ),
          body: SizedBox.expand(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Center(
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Icon(Icons.broken_image, size: 64, color: Colors.white70),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;
    final isTablet = width > 600;
    final horizontalPadding = isTablet ? 24.0 : 16.0;

    return BlocBuilder<TestimonialBloc, TestimonialState>(
      builder: (context, state) {
        final givenCount = _getGivenCount(state);
        final receivedCount = _getReceivedCount(state);

        return Scaffold(
          backgroundColor: AppColor.backgroundLight,
          appBar: SharedAppBar(
            title: const Text('Testimonials'),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(56),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TabBar(
                  controller: _tabController,
                  indicatorColor: AppColor.buttonbackgroundcolor,
                  indicatorWeight: 3,
                  labelColor: AppColor.buttonbackgroundcolor,
                  unselectedLabelColor: AppColor.textSecondary,
                  labelStyle: AppTypography.body.semiBold,
                  unselectedLabelStyle: AppTypography.body.medium,
                  dividerColor: Colors.transparent,
                  tabs: [
                    Tab(text: 'Given ($givenCount)'),
                    Tab(text: 'Received ($receivedCount)'),
                  ],
                ),
              ),
            ),
          ),
          body: Column(
            children: [
              Container(
                padding: EdgeInsets.fromLTRB(horizontalPadding, 16, horizontalPadding, 16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search Testimonials...',
                    hintStyle: AppTypography.body.withColor(AppColor.textTertiary),
                    prefixIcon: Icon(Icons.search_rounded, color: AppColor.iconSecondary, size: 22),
                    suffixIcon: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _searchController,
                      builder: (context, value, child) => value.text.isNotEmpty
                          ? IconButton(
                              icon: Icon(Icons.clear_rounded, color: AppColor.iconSecondary, size: 20),
                              onPressed: () => setState(() => _searchController.clear()),
                            )
                          : const SizedBox.shrink(),
                    ),
                    filled: true,
                    fillColor: AppColor.backgroundLight,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColor.buttonbackgroundcolor, width: 2),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildTestimonialsList(isGiven: true, horizontalPadding: horizontalPadding),
                    _buildTestimonialsList(isGiven: false, horizontalPadding: horizontalPadding),
                  ],
                ),
              ),
            ],
          ),
          floatingActionButton: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const TestimonialFormScreen()),
                ).then((success) {
                  if (success == true) {
                    _loadTabData(_tabController.index);
                  }
                });
              },
              backgroundColor: AppColor.buttonbackgroundcolor,
              elevation: 0,
              icon: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
              label: Text(
                'Add Testimonial',
                style: AppTypography.button.bold.withColor(Colors.white).copyWith(letterSpacing: 0.3),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTestimonialsList({required bool isGiven, required double horizontalPadding}) {
    return BlocBuilder<TestimonialBloc, TestimonialState>(
      builder: (context, state) {
        final isLoading = isGiven ? state.isGivenLoading : state.isReceivedLoading;
        if (isLoading) {
          return _buildShimmerList(horizontalPadding);
        }

        if (state.error != null) {
          return _buildErrorState(state.error!, isGiven ? _loadGivenTestimonials : _loadReceivedTestimonials);
        }

        final list = isGiven ? state.givenTestimonials : state.receivedTestimonials;
        final query = _searchController.text.toLowerCase().trim();
        final filtered = list.where((t) {
          if (query.isEmpty) return true;
          return t.otherUserName.toLowerCase().contains(query) ||
              t.content.toLowerCase().contains(query);
        }).toList();

        if (filtered.isEmpty) {
          return _buildEmptyState(
            list.isNotEmpty ? 'No testimonials found' : (isGiven ? 'No Testimonials Given Yet' : 'No Testimonials Received Yet'),
            list.isNotEmpty ? 'Try adjusting your search query' : (isGiven ? 'Start sharing your appreciation with others!' : 'Testimonials you receive will appear here'),
          );
        }

        return RefreshIndicator(
          onRefresh: () async => _loadTabData(isGiven ? 0 : 1),
          color: AppColor.buttonbackgroundcolor,
          child: ListView.builder(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20),
            itemCount: filtered.length,
            itemBuilder: (context, index) => TestimonialCard(
              testimonial: filtered[index],
              index: index,
              onImageTap: (url) => _showFullScreenImage(context, url),
            ),
          ),
        );
      },
    );
  }

  Widget _buildShimmerList(double horizontalPadding) {
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20),
      itemCount: 4,
      itemBuilder: (context, index) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        height: 180,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: ShimmerWidget(
          child: Container(
            decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(20)),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(String title, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 80, color: AppColor.iconSecondary),
          const SizedBox(height: 16),
          Text(title, style: AppTypography.headingMedium),
          const SizedBox(height: 8),
          Text(message, style: AppTypography.body.withColor(AppColor.textSecondary), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message, VoidCallback onRetry) {
    return ErrorStateView(
      errorMessage: message,
      screenName: 'Testimonials',
      onRetry: onRetry,
    );
  }
}
