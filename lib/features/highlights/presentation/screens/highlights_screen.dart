import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/collaborations/presentation/bloc/collaborations_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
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

class _HighlightsScreenState extends State<HighlightsScreen> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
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
    super.build(context);
    return ListenableBuilder(
      listenable: AppConfigService.instance,
      builder: (context, _) {
        final profileState = context.watch<ProfileBloc>().state;
        final profile = profileState is ProfileSuccess
            ? profileState.profile
            : null;

        final homeState = context.watch<HomeBloc>().state;

        final allSections = HighlightHelper.getSections(
          context,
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
      },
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
