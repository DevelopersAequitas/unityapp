import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/collaborations/presentation/bloc/collaborations_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/screen/leadership_interest_form_screen.dart';
import 'package:unity/features/leadership_form/presentation/screens/leadership_form_history_screen.dart';
import 'package:unity/screen/recommend_peer_form_screen.dart';
import 'package:unity/screen/recommend_peer_history_screen.dart';
import 'package:unity/features/collaborations/presentation/widgets/latest_collaborations_widget.dart';
import 'package:unity/features/collaborations/presentation/bloc/collaborations_bloc.dart';
import 'package:unity/features/collaborations/data/datasources/collaborations_remote_data_source.dart';
import 'package:unity/features/collaborations/data/repositories_impl/collaborations_repository_impl.dart';
import 'package:unity/features/collaborations/domain/usecases/get_collaboration_types_usecase.dart';
import 'package:unity/features/collaborations/domain/usecases/get_industries_tree_usecase.dart';
import 'package:unity/features/collaborations/domain/usecases/submit_collaboration_usecase.dart';
import 'package:unity/features/collaborations/domain/usecases/get_collaboration_history_usecase.dart';
import 'package:unity/features/collaborations/domain/usecases/accept_collaboration_usecase.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/home/presentation/bloc/home_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_event.dart';
import 'package:unity/shared_widgets/activity_grid_card.dart';
import 'package:unity/features/highlights/presentation/widgets/highlight_helper.dart';

class HighlightsScreen extends StatefulWidget {
  final bool isNestedTab;
  const HighlightsScreen({super.key, this.isNestedTab = false});

  @override
  State<HighlightsScreen> createState() => _HighlightsScreenState();
}

class _HighlightsScreenState extends State<HighlightsScreen> {
  late CollaborationsBloc _collaborationsBloc;
  bool _isSearching = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final repository = CollaborationsRepositoryImpl(
      CollaborationsRemoteDataSource(ApiService()),
    );
    _collaborationsBloc = CollaborationsBloc(
      getIndustriesTree: GetIndustriesTreeUseCase(repository),
      getCollaborationTypes: GetCollaborationTypesUseCase(repository),
      submitCollaboration: SubmitCollaborationUseCase(repository),
      getCollaborationHistory: GetCollaborationHistoryUseCase(repository),
      acceptCollaboration: AcceptCollaborationUseCase(repository),
    );
  }

  @override
  void dispose() {
    _collaborationsBloc.close();
    _searchController.dispose();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    if (context.mounted && !widget.isNestedTab) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const MainLayoutScreen(initialIndex: 0),
        ),
        (route) => false,
      );
    }
    return false;
  }

  double scaleFor(double base) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    return base * (screenWidth / 375).clamp(0.82, 1.25);
  }

  double _bottomScrollPadding() {
    final mediaQuery = MediaQuery.of(context);
    const bottomNavBarHeight = 64.0;
    return mediaQuery.padding.bottom + bottomNavBarHeight + scaleFor(20);
  }

  @override
  Widget build(BuildContext context) {
    final profileState = context.watch<ProfileBloc>().state;
    final profile = profileState is ProfileSuccess
        ? profileState.profile
        : null;

    final homeState = context.watch<HomeBloc>().state;

    final allSections = HighlightHelper.getSections(
      context,
      openRecommendPeer: _openRecommendPeerOptions,
      openLeadership: _openLeadershipInterestOptions,
      launchUrl: _launchExternalUrl,
      profile: profile,
      meetingRequestsCount: homeState.meetingRequestsCount,
      includeLogout: false,
    );

    final query = _searchQuery.trim().toLowerCase();
    final filteredSections = query.isEmpty
        ? allSections
        : allSections
              .map((section) {
                final matchedItems = section.items.where((item) {
                  return item.title.toLowerCase().contains(query);
                }).toList();
                return GridSectionDefinition(
                  title: section.title,
                  items: matchedItems,
                );
              })
              .where((section) => section.items.isNotEmpty)
              .toList();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          if (_isSearching) {
            setState(() {
              _isSearching = false;
              _searchQuery = '';
              _searchController.clear();
            });
          } else {
            await _onWillPop();
          }
        }
      },
      child: Container(
        decoration: BoxDecoration(gradient: AppColor.screenGradient),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: SharedAppBar(
            isTransparent: true,
            title: _isSearching
                ? Container(
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFF1F5F9),
                        width: 1.2,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        const Icon(
                          Iconsax.search_normal_1,
                          color: Colors.grey,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            autofocus: true,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF1E293B),
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Search subsections...',
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(vertical: 8),
                            ),
                            onChanged: (val) {
                              setState(() {
                                _searchQuery = val;
                              });
                            },
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _searchController.clear();
                              _searchQuery = '';
                              _isSearching = false;
                            });
                          },
                          child: const Icon(
                            Icons.close,
                            color: Colors.grey,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  )
                : const Text('Highlights'),
            canShowBack: false,
            actions: _isSearching
                ? null
                : [
                    IconButton(
                      icon: const Icon(
                        Iconsax.search_normal_1,
                        color: Color(0xFF64748B),
                        size: 20,
                      ),
                      onPressed: () {
                        setState(() {
                          _isSearching = true;
                        });
                      },
                    ),
                  ],
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              _collaborationsBloc.add(const FetchCollaborationHistoryEvent());
              context.read<ProfileBloc>().add(
                const LoadProfileEvent(isOwnProfile: true),
              );
              context.read<HomeBloc>().add(
                const FetchHomeStats(silent: true),
              );
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                scaleFor(16),
                scaleFor(0),
                scaleFor(16),
                scaleFor(0),
              ),
              child: filteredSections.isEmpty
                  ? Container(
                      padding: const EdgeInsets.symmetric(vertical: 80),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: scaleFor(48),
                            color: AppColor.textTertiary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No subsections found',
                            style: AppTypography.bodyLarge.copyWith(
                              color: AppColor.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...filteredSections.map((section) {
                          return _buildGridSection(
                            scaleFor,
                            section.title,
                            section.items,
                          );
                        }),
                        const SizedBox(height: 24),
                        if (query.isEmpty) ...[
                          BlocProvider.value(
                            value: _collaborationsBloc,
                            child: const LatestCollaborationsWidget(),
                          ),
                          SizedBox(height: _bottomScrollPadding()),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGridSection(
    double Function(double) scaleFor,
    String title,
    List<GridItemDefinition> items,
  ) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != 'Highlights')
          Padding(
            padding: EdgeInsets.only(top: scaleFor(20), bottom: scaleFor(10)),
            child: Text(
              title,
              style: AppTypography.title.bold
                  .withColor(AppColor.textHeading)
                  .copyWith(fontSize: scaleFor(16)),
            ),
          )
        else
          SizedBox(height: scaleFor(16)),
        LayoutBuilder(
          builder: (context, constraints) {
            final screenWidth = constraints.maxWidth;
            final itemWidth = screenWidth / 4;
            final itemHeight = itemWidth * 1.32;

            return Wrap(
              runSpacing: scaleFor(8),
              children: List.generate(items.length, (index) {
                final item = items[index];
                return SizedBox(
                  width: itemWidth,
                  height: itemHeight,
                  child: ActivityGridCard(
                    scaleFor: scaleFor,
                    icon: item.icon,
                    title: item.title,
                    onTap: item.onTap,
                    assetIconPath: item.assetIconPath,
                    locked: item.locked,
                    badgeCount: item.badgeCount,
                  ),
                );
              }),
            );
          },
        ),
      ],
    );
  }

  void _openRecommendPeerOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(scaleFor(20)),
          ),
        ),
        padding: EdgeInsets.all(scaleFor(20)),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColor.borderLight,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              SizedBox(height: scaleFor(20)),
              Text(
                'Recommend A Peer',
                style: AppTypography.title.bold.withColor(AppColor.textHeading),
              ),
              SizedBox(height: scaleFor(8)),
              Text(
                'Fill a new form or view your past recommendations.',
                style: AppTypography.body.withColor(AppColor.textSecondary),
              ),
              SizedBox(height: scaleFor(20)),
              _buildModalOption(
                icon: Icons.edit_note_rounded,
                title: 'Fill new form',
                subtitle: 'Recommend a friend or connection to Peers Global',
                color: AppColor.primary,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const RecommendPeerFormScreen(),
                    ),
                  );
                },
              ),
              SizedBox(height: scaleFor(12)),
              _buildModalOption(
                icon: Icons.history_rounded,
                title: 'Past recommendations',
                subtitle: 'View history of your recommendations',
                color: AppColor.textSecondary,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const RecommendPeerHistoryScreen(),
                    ),
                  );
                },
              ),
              SizedBox(height: scaleFor(16)),
            ],
          ),
        ),
      ),
    );
  }

  void _openLeadershipInterestOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(scaleFor(20)),
          ),
        ),
        padding: EdgeInsets.all(scaleFor(20)),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColor.borderLight,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              SizedBox(height: scaleFor(20)),
              Text(
                'Leadership Interest',
                style: AppTypography.title.bold.withColor(AppColor.textHeading),
              ),
              SizedBox(height: scaleFor(8)),
              Text(
                'Fill a new form or view your past submissions.',
                style: AppTypography.body.withColor(AppColor.textSecondary),
              ),
              SizedBox(height: scaleFor(20)),
              _buildModalOption(
                icon: Icons.edit_note_rounded,
                title: 'Fill new form',
                subtitle: 'Submit a new leadership interest',
                color: AppColor.primary,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const LeadershipInterestFormScreen(),
                    ),
                  );
                },
              ),
              SizedBox(height: scaleFor(12)),
              _buildModalOption(
                icon: Icons.history_rounded,
                title: 'Past submissions',
                subtitle: 'View history of your submissions',
                color: AppColor.textSecondary,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LeadershipFormHistoryScreen(),
                    ),
                  );
                },
              ),
              SizedBox(height: scaleFor(16)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModalOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scaleFor(12)),
        child: Container(
          padding: EdgeInsets.all(scaleFor(16)),
          decoration: BoxDecoration(
            color: color == AppColor.primary
                ? AppColor.primaryUltraLight
                : AppColor.backgroundLight,
            borderRadius: BorderRadius.circular(scaleFor(12)),
            border: Border.all(
              color: color == AppColor.primary
                  ? AppColor.primary.withValues(alpha: 0.2)
                  : AppColor.borderLight,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(scaleFor(10)),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(scaleFor(10)),
                ),
                child: Icon(icon, color: color, size: scaleFor(24)),
              ),
              SizedBox(width: scaleFor(16)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.titleSmall.withColor(
                        AppColor.textHeading,
                      ),
                    ),
                    SizedBox(height: scaleFor(2)),
                    Text(
                      subtitle,
                      style: AppTypography.bodyMedium.withColor(
                        AppColor.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColor.textSecondary,
                size: scaleFor(24),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _launchExternalUrl(String url) async {
    try {
      var urlString = url.trim();
      if (!urlString.startsWith('http://') &&
          !urlString.startsWith('https://')) {
        urlString = 'https://$urlString';
      }
      final uri = Uri.parse(urlString);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else if (mounted) {
        AppSnackBar.show(context, message: 'Could not open link');
      }
    } catch (_) {
      if (mounted) {
        AppSnackBar.show(context, message: 'Could not open link');
      }
    }
  }
}
