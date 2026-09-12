import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/circles/presentation/bloc/circles_bloc.dart';
import 'package:unity/features/circles/presentation/bloc/circles_state.dart';
import 'package:unity/features/circles/presentation/bloc/circles_event.dart';
import 'package:unity/features/circles/domain/entities/circle_entity.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/features/circle_join/presentation/pages/circle_join_screen.dart';
import 'package:unity/features/circle_join/data/repositories_impl/circle_join_repository_impl.dart';
import 'package:unity/features/circle_join/data/datasources/circle_join_local_data_source.dart';
import 'package:unity/features/circle_join/presentation/bloc/circle_join_status_bloc.dart';
import 'package:unity/features/circle_join/presentation/pages/join_request_status_screen.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/services/firebase_analytics_service.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/models/notification_payload_models.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'category_tile.dart';
import 'join_circle_error_state.dart';
import '../screens/category_circles_screen.dart';
import 'package:unity/features/circle_details/presentation/screens/circle_details_screen.dart'
    as migrated_details;
import 'package:unity/features/circle_details/presentation/bloc/circle_details_bloc.dart';
import 'package:unity/features/circle_details/domain/usecases/circle_details_usecases.dart';
import 'package:unity/features/circle_details/data/repositories_impl/circle_details_repository_impl.dart';
import 'package:unity/features/circle_details/data/datasources/circle_details_remote_data_source.dart';

class JoinCircleList extends StatefulWidget {
  final double Function(double) scaleFor;
  final double horizontalPadding;
  final double verticalPadding;
  final TextEditingController searchController;

  const JoinCircleList({
    super.key,
    required this.scaleFor,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.searchController,
  });

  @override
  State<JoinCircleList> createState() => _JoinCircleListState();
}

class _JoinCircleListState extends State<JoinCircleList> {
  // Category IDs that have a locally-saved pending request (so we
  // can redirect immediately after submission, before the API refreshes).
  final Set<String> _localPendingCategoryIds = {};
  final Map<String, String> _localPendingRequestIds = {};
  final _localDS = CircleJoinLocalDataSource();

  // Convenience getters that delegate to the widget's fields.
  double Function(double) get scaleFor => widget.scaleFor;
  double get horizontalPadding => widget.horizontalPadding;
  double get verticalPadding => widget.verticalPadding;
  TextEditingController get searchController => widget.searchController;

  @override
  void initState() {
    super.initState();
    // Wait until the first frame so context is available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadLocalPendingIds();
    });
  }

  Future<void> _loadLocalPendingIds() async {
    if (!mounted) return;
    final state = context.read<CirclesBloc>().state;
    if (state is! CirclesSuccess) return;

    for (final cat in state.categories) {
      final catIdStr = cat.categoryId.toString();

      // Check if this category is ALREADY JOINED in myCircles
      final isAlreadyJoined = state.myCircles.any((c) =>
          c.id == catIdStr ||
          c.name.trim().toLowerCase() == cat.name.trim().toLowerCase() ||
          c.categories.any((cc) =>
              cc['id']?.toString() == catIdStr ||
              (cc['name'] ?? cc['category_name'])?.toString().trim().toLowerCase() ==
                  cat.name.trim().toLowerCase()));

      // Check if this category has an APPROVED join request
      final hasApprovedRequest = state.joinRequests.any((r) {
        final nameMatch = r.circleName.toLowerCase().contains(cat.name.toLowerCase()) ||
            cat.name.toLowerCase().contains(r.circleName.toLowerCase());
        final idMatch = r.circleId == catIdStr;
        final status = r.status.toLowerCase();
        final payment = r.paymentStatus.toLowerCase();
        final isApproved = status == 'approved' ||
            status == 'accepted' ||
            payment == 'paid' ||
            payment == 'success' ||
            payment == 'completed';
        return (idMatch || nameMatch) && isApproved;
      });

      // Check if this category has an active PENDING join request in state.joinRequests
      final hasPendingInApi = state.joinRequests.any((r) {
        final nameMatch = r.circleName.toLowerCase().contains(cat.name.toLowerCase()) ||
            cat.name.toLowerCase().contains(r.circleName.toLowerCase());
        final idMatch = r.circleId == catIdStr;
        final status = r.status.toLowerCase();
        return (idMatch || nameMatch) &&
            (status.startsWith('pending') ||
                status == 'requested' ||
                status == 'submitted');
      });

      // Check if this category has a REJECTED request in state.joinRequests
      final hasRejectedRequest = state.joinRequests.any((r) {
        final nameMatch = r.circleName.toLowerCase().contains(cat.name.toLowerCase()) ||
            cat.name.toLowerCase().contains(r.circleName.toLowerCase());
        final idMatch = r.circleId == catIdStr;
        final status = r.status.toLowerCase();
        return (idMatch || nameMatch) &&
            (status == 'rejected' || status == 'declined');
      });

      if (isAlreadyJoined || hasApprovedRequest || (hasRejectedRequest && !hasPendingInApi)) {
        // Request accepted, rejected, or circle joined! Clean up local storage and state
        await _localDS.removeJoinRequest(catIdStr);
        if (mounted) {
          setState(() {
            _localPendingCategoryIds.remove(catIdStr);
            _localPendingRequestIds.remove(catIdStr);
          });
        }
        continue;
      }

      // Check SharedPreferences for a locally saved requestId per categoryId
      final localReqId = await _localDS.getRequestId(catIdStr);
      if (localReqId != null && mounted) {
        // Check if this local request is already approved/rejected in joinRequests
        final matchingReq = state.joinRequests.where((r) => r.id == localReqId).firstOrNull;
        if (matchingReq != null) {
          final s = matchingReq.status.toLowerCase();
          final p = matchingReq.paymentStatus.toLowerCase();
          final isApproved = s == 'approved' || s == 'accepted' || p == 'paid';
          final isRejected = s == 'rejected' || s == 'declined';
          if (isApproved || isRejected) {
            await _localDS.removeJoinRequest(catIdStr);
            setState(() {
              _localPendingCategoryIds.remove(catIdStr);
              _localPendingRequestIds.remove(catIdStr);
            });
            continue;
          }
        }

        setState(() {
          _localPendingCategoryIds.add(catIdStr);
          _localPendingRequestIds[catIdStr] = localReqId;
        });
        continue;
      }

      // Fallback: check the API-provided joinRequests list
      bool foundPending = false;
      for (final r in state.joinRequests) {
        final statusStr = r.status.toLowerCase();
        final isPendingStatus = statusStr.startsWith('pending') ||
            statusStr == 'requested' ||
            statusStr == 'submitted';
        if (!isPendingStatus) continue;

        final nameMatch =
            r.circleName.toLowerCase().contains(cat.name.toLowerCase()) ||
            cat.name.toLowerCase().contains(r.circleName.toLowerCase());
        final idMatch = r.circleId == catIdStr;

        if (idMatch || nameMatch) {
          foundPending = true;
          if (mounted) {
            setState(() {
              _localPendingCategoryIds.add(catIdStr);
              _localPendingRequestIds[catIdStr] = r.id;
            });
          }
          break;
        }
      }

      if (!foundPending && mounted) {
        setState(() {
          _localPendingCategoryIds.remove(catIdStr);
          _localPendingRequestIds.remove(catIdStr);
        });
      }
    }
  }

  Future<void> _markCategoryPending(String categoryId, String requestId) async {
    if (!mounted) return;
    setState(() {
      _localPendingCategoryIds.add(categoryId);
      _localPendingRequestIds[categoryId] = requestId;
    });
  }

  String _getUserMainCategory(String? categoryPath) {
    if (categoryPath == null || categoryPath.isEmpty) return '';
    final firstLine = categoryPath.split('\n').first;
    return firstLine.split('>').first.trim();
  }

  bool _isIndustryCategory(dynamic categoryId, String categoryName) {
    final n = categoryName.toLowerCase();
    
    // Explicitly check for Interest (Goal & Purpose)-specific keywords first
    if (n.contains('import') ||
        n.contains('export') ||
        n.contains('trade') ||
        n.contains('startup') ||
        n.contains('founder') ||
        n.contains('sme ipo') ||
        n.contains('investor') ||
        n.contains('global expansion') ||
        n.contains('cross-border') ||
        n.contains('msme') ||
        n.contains('family business') ||
        n.contains('young entrepreneur') ||
        n.contains('young entrepreneurs') ||
        n.contains('leadership') ||
        n.contains('transformation')) {
      return false;
    }

    // Check Industry-specific keywords
    return n.contains('manufacturing') ||
        n.contains('engineering') ||
        n.contains('real estate') ||
        n.contains('construction') ||
        n.contains('infrastructure') ||
        n.contains('technology') ||
        n.contains('digital services') ||
        n.contains('healthcare') ||
        n.contains('wellness') ||
        n.contains('life sciences') ||
        n.contains('education') ||
        n.contains('training') ||
        n.contains('skill development') ||
        n.contains('fashion') ||
        n.contains('apparel') ||
        n.contains('lifestyle') ||
        n.contains('csr') ||
        n.contains('ngo') ||
        n.contains('impact') ||
        n.contains('nation-building') ||
        n.contains('franchise') ||
        n.contains('licensing') ||
        n.contains('sustainable') ||
        n.contains('esg') ||
        n.contains('food') ||
        n.contains('hospitality') ||
        n.contains('travel') ||
        n.contains('finance') ||
        n.contains('banking') ||
        n.contains('industry');
  }

  _CategoryThemeData _getCategoryTheme(String name, String slug) {
    final n = name.toLowerCase();
    final s = slug.toLowerCase();

    if (n.contains('manufacturing') || s.contains('manufacturing')) {
      return _CategoryThemeData(color: const Color(0xFF0F766E), icon: Icons.engineering_rounded);
    }
    if (n.contains('real estate') || s.contains('real-estate') || s.contains('real_estate')) {
      return _CategoryThemeData(color: const Color(0xFFB45309), icon: Icons.apartment_rounded);
    }
    if (n.contains('technology') || s.contains('technology') || s.contains('tech')) {
      return _CategoryThemeData(color: const Color(0xFF1D4ED8), icon: Icons.computer_rounded);
    }
    if (n.contains('healthcare') || n.contains('wellness') || s.contains('healthcare')) {
      return _CategoryThemeData(color: const Color(0xFF047857), icon: Icons.health_and_safety_rounded);
    }
    if (n.contains('education') || s.contains('education') || s.contains('training')) {
      return _CategoryThemeData(color: const Color(0xFF7C3AED), icon: Icons.school_rounded);
    }
    if (n.contains('fashion') || n.contains('apparel') || n.contains('lifestyle') || s.contains('fashion')) {
      return _CategoryThemeData(color: const Color(0xFFBE185D), icon: Icons.palette_rounded);
    }
    if (n.contains('csr') || n.contains('ngo') || s.contains('csr')) {
      return _CategoryThemeData(color: const Color(0xFF0369A1), icon: Icons.volunteer_activism_rounded);
    }
    if (n.contains('global expansion') || s.contains('global-expansion') || s.contains('global_expansion')) {
      return _CategoryThemeData(color: const Color(0xFF0E7490), icon: Icons.public_rounded);
    }
    if (n.contains('sustainable') || n.contains('esg') || s.contains('esg')) {
      return _CategoryThemeData(color: const Color(0xFF15803D), icon: Icons.eco_rounded);
    }
    if (n.contains('import') || n.contains('export') || s.contains('import')) {
      return _CategoryThemeData(color: const Color(0xFF854D0E), icon: Icons.local_shipping_rounded);
    }
    if (n.contains('startup') || s.contains('startup')) {
      return _CategoryThemeData(color: const Color(0xFFEA580C), icon: Icons.rocket_launch_rounded);
    }
    if (n.contains('msme') || s.contains('msme')) {
      return _CategoryThemeData(color: const Color(0xFF475569), icon: Icons.store_rounded);
    }
    if (n.contains('family') || s.contains('family')) {
      return _CategoryThemeData(color: const Color(0xFF0284C7), icon: Icons.groups_rounded);
    }
    if (n.contains('young') || s.contains('young')) {
      return _CategoryThemeData(color: const Color(0xFFD97706), icon: Icons.lightbulb_rounded);
    }
    if (n.contains('leadership') || s.contains('leadership')) {
      return _CategoryThemeData(color: const Color(0xFF4F46E5), icon: Icons.psychology_rounded);
    }
    if (n.contains('ipo') || s.contains('ipo') || s.contains('sme-ipo')) {
      return _CategoryThemeData(color: const Color(0xFF16A34A), icon: Icons.trending_up_rounded);
    }
    if (n.contains('investor') || s.contains('investor')) {
      return _CategoryThemeData(color: const Color(0xFF1E3A8A), icon: Icons.account_balance_wallet_rounded);
    }
    if (n.contains('franchise') || s.contains('franchise')) {
      return _CategoryThemeData(color: const Color(0xFF9333EA), icon: Icons.layers_rounded);
    }

    return _CategoryThemeData(color: const Color(0xFF64748B), icon: Icons.interests_outlined);
  }

  Future<void> _navigateToStatusScreen(
    BuildContext context,
    CircleJoinRequestEntity request,
    String circleName,
  ) async {
    final circlesBloc = context.read<CirclesBloc>();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BlocProvider(
          create: (context) => CircleJoinStatusBloc(
            CircleJoinRepositoryImpl(ApiService()),
          ),
          child: JoinRequestStatusScreen(
            requestId: request.id,
            circleName: circleName,
          ),
        ),
      ),
    );
    if (mounted) {
      circlesBloc.add(
        const FetchCirclesDataEvent(silent: true, forceRefresh: true),
      );
      await _loadLocalPendingIds();
    }
  }

  _ItemInfo _getItemInfo(
    CircleCategoryModel category,
    List<CircleJoinRequestEntity> requests,
    List<CircleEntity> myCircles,
  ) {
    final catIdStr = category.categoryId.toString();

    // 1. If category is ALREADY JOINED or request is APPROVED, strictly NOT pending!
    final isAlreadyJoined = myCircles.any((c) =>
        c.id == catIdStr ||
        c.name.trim().toLowerCase() == category.name.trim().toLowerCase() ||
        c.categories.any((cc) =>
            cc['id']?.toString() == catIdStr ||
            (cc['name'] ?? cc['category_name'])?.toString().trim().toLowerCase() ==
                category.name.trim().toLowerCase()));

    final hasApprovedRequest = requests.any((r) {
      final nameMatch = r.circleName.toLowerCase().contains(category.name.toLowerCase()) ||
          category.name.toLowerCase().contains(r.circleName.toLowerCase());
      final idMatch = r.circleId == catIdStr;
      final status = r.status.toLowerCase();
      final payment = r.paymentStatus.toLowerCase();
      return (idMatch || nameMatch) &&
          (status == 'approved' ||
              status == 'accepted' ||
              payment == 'paid' ||
              payment == 'success' ||
              payment == 'completed');
    });

    final hasRejectedRequest = requests.any((r) {
      final nameMatch = r.circleName.toLowerCase().contains(category.name.toLowerCase()) ||
          category.name.toLowerCase().contains(r.circleName.toLowerCase());
      final idMatch = r.circleId == catIdStr;
      final status = r.status.toLowerCase();
      return (idMatch || nameMatch) && (status == 'rejected' || status == 'declined');
    });

    final hasPendingInApi = requests.any((r) {
      final nameMatch = r.circleName.toLowerCase().contains(category.name.toLowerCase()) ||
          category.name.toLowerCase().contains(r.circleName.toLowerCase());
      final idMatch = r.circleId == catIdStr;
      final status = r.status.toLowerCase();
      return (idMatch || nameMatch) &&
          (status.startsWith('pending') ||
              status == 'requested' ||
              status == 'submitted');
    });

    if (isAlreadyJoined || hasApprovedRequest) {
      return _ItemInfo(isPending: false, request: null);
    }

    if (hasRejectedRequest && !hasPendingInApi) {
      return _ItemInfo(isPending: false, request: null);
    }

    // 2. Check local cache (populated immediately after submission)
    if (_localPendingCategoryIds.contains(catIdStr)) {
      final localRequestId = _localPendingRequestIds[catIdStr] ?? '';
      return _ItemInfo(
        isPending: true,
        request: CircleJoinRequestEntity(
          id: localRequestId,
          circleId: catIdStr,
          circleName: category.name,
          reasonForJoining: '',
          status: 'pending',
          statusLabel: 'Pending Approval',
          displayStatus: 'Pending',
          paymentStatus: 'unpaid',
          requestedAt: DateTime.now(),
        ),
      );
    }

    // 3. Fallback: check API-provided join requests list
    CircleJoinRequestEntity? matchingRequest;
    for (var r in requests) {
      final nameMatch = r.circleName.toLowerCase().contains(category.name.toLowerCase()) ||
          category.name.toLowerCase().contains(r.circleName.toLowerCase());
      final idMatch = r.circleId == catIdStr;
      if (idMatch || nameMatch) {
        final s = r.status.toLowerCase();
        if (s.startsWith('pending') ||
            s == 'requested' ||
            s == 'submitted') {
          matchingRequest = r;
          break;
        }
      }
    }
    return _ItemInfo(
      isPending: matchingRequest != null,
      request: matchingRequest,
    );
  }

  Widget _buildSectionHeader({
    required BuildContext context,
    required String title,
    required IconData icon,
  }) {
    final s = scaleFor;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Row(
        children: [
          Icon(
            icon,
            size: s(20),
            color: AppColor.primary,
          ),
          SizedBox(width: s(8)),
          Expanded(
            child: Text(
              title,
              style: AppTypography.title.bold.copyWith(
                color: AppColor.textHeading,
                fontSize: s(15),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileState = context.read<ProfileBloc>().state;
    String userMainCategory = '';
    List<String> userInterests = [];
    if (profileState is ProfileSuccess) {
      userMainCategory = _getUserMainCategory(profileState.profile.category);
      userInterests = profileState.profile.interests;
    }

    return BlocConsumer<CirclesBloc, CirclesState>(
      listenWhen: (_, current) => current is CirclesSuccess,
      listener: (context, state) async {
        if (state is CirclesSuccess) {
          await _loadLocalPendingIds();
        }
      },
      builder: (context, state) {
        if (state is CirclesLoading) {
          return _buildShimmerLoader();
        }
        if (state is CirclesSuccess) {
          final query = searchController.text.trim().toLowerCase();

          // Step 1: Industry Categories
          var filteredIndustryCats = state.categories.where((cat) {
            final parsedId = int.tryParse(cat.categoryId);
            return _isIndustryCategory(parsedId, cat.name);
          }).toList();

          if (userMainCategory.isNotEmpty) {
            final main = userMainCategory.toLowerCase();
            final matched = filteredIndustryCats.where((cat) {
              final name = cat.name.toLowerCase();
              return name.contains(main) || main.contains(name);
            }).toList();
            
            // Prioritize/sort matching categories to the top instead of filtering out other options!
            if (matched.isNotEmpty) {
              filteredIndustryCats.removeWhere((cat) => matched.any((m) => m.categoryId == cat.categoryId));
              filteredIndustryCats.insertAll(0, matched);
            }
          }

          // Step 2: Interest Categories
          var filteredInterestCats = state.categories.where((cat) {
            final parsedId = int.tryParse(cat.categoryId);
            return !_isIndustryCategory(parsedId, cat.name);
          }).toList();

          if (userInterests.isNotEmpty) {
            final matched = filteredInterestCats.where((cat) {
              final name = cat.name.toLowerCase();
              return userInterests.any((interest) {
                final cleanInterest = interest.toLowerCase();
                return name.contains(cleanInterest) || cleanInterest.contains(name);
              });
            }).toList();
            
            // Prioritize/sort matching categories to the top instead of filtering out other options!
            if (matched.isNotEmpty) {
              filteredInterestCats.removeWhere((cat) => matched.any((m) => m.categoryId == cat.categoryId));
              filteredInterestCats.insertAll(0, matched);
            }
          }

          // Step 3: Search Query Filter
          if (query.isNotEmpty) {
            filteredIndustryCats = filteredIndustryCats.where((cat) => cat.name.toLowerCase().contains(query)).toList();
            filteredInterestCats = filteredInterestCats.where((cat) => cat.name.toLowerCase().contains(query)).toList();
          }

          if (filteredIndustryCats.isEmpty && filteredInterestCats.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<CirclesBloc>().add(
                    const FetchCirclesDataEvent(silent: true),
                  );
            },
            child: CustomScrollView(
              slivers: [
                if (filteredIndustryCats.isNotEmpty) ...[
                  SliverPadding(
                    padding: EdgeInsets.only(top: verticalPadding),
                    sliver: SliverToBoxAdapter(
                      child: _buildSectionHeader(
                        context: context,
                        title: AppConfigService.instance.translate(
                          'industry_specific_circles',
                          AppEnvironment.product == Product.fampreneur
                              ? 'Industry-Specific Chapters'
                              : 'Industry-Specific Circles',
                        ),
                        icon: Icons.business_center_outlined,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: scaleFor(12),
                    ),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: scaleFor(10),
                        crossAxisSpacing: scaleFor(10),
                        childAspectRatio: 0.82,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final category = filteredIndustryCats[index];
                          final itemInfo = _getItemInfo(category, state.joinRequests, state.myCircles);
                          final theme = _getCategoryTheme(category.name, category.iconSlug);
                          return CategoryTile(
                            categoryName: category.name,
                            icon: theme.icon,
                            fillColor: theme.color,
                            isPending: itemInfo.isPending,
                            scaleFor: scaleFor,
                            onTap: itemInfo.isPending
                                ? () => _navigateToStatusScreen(context, itemInfo.request!, category.name)
                                : () => _triggerCategoryJoinFlow(context, category, state.allCircles),
                          );
                        },
                        childCount: filteredIndustryCats.length,
                      ),
                    ),
                  ),
                ],
                if (filteredInterestCats.isNotEmpty) ...[
                  SliverPadding(
                    padding: EdgeInsets.only(top: scaleFor(16)),
                    sliver: SliverToBoxAdapter(
                      child: _buildSectionHeader(
                        context: context,
                        title: AppConfigService.instance.translate(
                          'interest_specific_circles',
                          AppEnvironment.product == Product.fampreneur
                              ? 'Interest-Specific Chapters'
                              : 'Interest-Specific Circles',
                        ),
                        icon: Icons.interests_outlined,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: scaleFor(12),
                    ),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: scaleFor(10),
                        crossAxisSpacing: scaleFor(10),
                        childAspectRatio: 0.82,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final category = filteredInterestCats[index];
                          final itemInfo = _getItemInfo(category, state.joinRequests, state.myCircles);
                          final theme = _getCategoryTheme(category.name, category.iconSlug);
                          return CategoryTile(
                            categoryName: category.name,
                            icon: theme.icon,
                            fillColor: theme.color,
                            isPending: itemInfo.isPending,
                            scaleFor: scaleFor,
                            onTap: itemInfo.isPending
                                ? () => _navigateToStatusScreen(context, itemInfo.request!, category.name)
                                : () => _triggerCategoryJoinFlow(context, category, state.allCircles),
                          );
                        },
                        childCount: filteredInterestCats.length,
                      ),
                    ),
                  ),
                ],
                SliverToBoxAdapter(
                  child: SizedBox(height: scaleFor(100)),
                ),
              ],
            ),
          );
        }
        if (state is CirclesError) {
          return JoinCircleErrorState(
            errorMessage: state.message,
            onRetry: () => context.read<CirclesBloc>().add(
                  const FetchCirclesDataEvent(silent: false),
                ),
            scaleFor: scaleFor,
            horizontalPadding: horizontalPadding,
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding * 2),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.interests_outlined,
              size: scaleFor(56),
              color: AppColor.primary.withValues(alpha: 0.18),
            ),
            SizedBox(height: scaleFor(16)),
            Text(
              'No Circles Found',
              style: AppTypography.title.semiBold.withColor(
                AppColor.textHeading,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: scaleFor(8)),
            Text(
              'There are no circles matching your search/filters right now.',
              style: AppTypography.bodySmall.withColor(AppColor.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerLoader() {
    return GridView.builder(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: scaleFor(8),
      ),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: scaleFor(10),
        crossAxisSpacing: scaleFor(10),
        childAspectRatio: 0.82,
      ),
      itemCount: 6,
      itemBuilder: (context, index) => Container(
        padding: EdgeInsets.all(scaleFor(10)),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ShimmerContainer(
              width: scaleFor(44),
              height: scaleFor(44),
              borderRadius: 22,
            ),
            SizedBox(height: scaleFor(12)),
            ShimmerContainer(
              width: scaleFor(70),
              height: scaleFor(12),
              borderRadius: 4,
            ),
            SizedBox(height: scaleFor(6)),
            ShimmerContainer(
              width: scaleFor(50),
              height: scaleFor(10),
              borderRadius: 4,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _triggerCategoryJoinFlow(
    BuildContext context,
    CircleCategoryModel category,
    List<CircleEntity> allCircles,
  ) async {
    if (!context.mounted) return;

    final circlesBloc = context.read<CirclesBloc>();
    final circlesState = circlesBloc.state;
    final myCircles = circlesState is CirclesSuccess ? circlesState.myCircles : <CircleEntity>[];
    final joinRequests = circlesState is CirclesSuccess ? circlesState.joinRequests : <CircleJoinRequestEntity>[];

    // 1. If user already joined a circle in this category, navigate directly to details
    final alreadyJoinedCircle = myCircles.where((c) {
      final idMatch = c.id == category.categoryId;
      final catMatch = c.categories.any((cat) =>
          cat['id']?.toString() == category.categoryId.toString() ||
          (cat['name'] ?? cat['category_name'])?.toString().trim().toLowerCase() ==
              category.name.trim().toLowerCase());
      final indMatch = c.industryTag.toLowerCase().contains(category.name.toLowerCase()) ||
          category.name.toLowerCase().contains(c.industryTag.toLowerCase());
      final nameMatch = c.name.toLowerCase().contains(category.name.toLowerCase()) ||
          category.name.toLowerCase().contains(c.name.toLowerCase());
      return idMatch || catMatch || indMatch || nameMatch;
    }).firstOrNull;

    if (alreadyJoinedCircle != null) {
      final repository = CircleDetailsRepositoryImpl(
        CircleDetailsRemoteDataSourceImpl(ApiService()),
      );
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => BlocProvider(
            create: (context) => CircleDetailsBloc(
              getCircleDetailsUseCase: GetCircleDetailsUseCase(repository),
              getCircleMembersUseCase: GetCircleMembersUseCase(repository),
              checkJoinRequestUseCase: CheckJoinRequestUseCase(repository),
            ),
            child: migrated_details.CircleDetailsScreen(
              circleId: alreadyJoinedCircle.id,
              initialName: alreadyJoinedCircle.name,
            ),
          ),
        ),
      );
      return;
    }

    // 2. Find matching circles for this category
    final matchingCircles = allCircles.where((c) {
      final idMatch = c.id == category.categoryId;
      final catMatch = c.categories.any((cat) =>
          cat['id']?.toString() == category.categoryId.toString() ||
          (cat['name'] ?? cat['category_name'])?.toString().trim().toLowerCase() ==
              category.name.trim().toLowerCase());
      final indMatch = c.industryTag.toLowerCase().contains(category.name.toLowerCase()) ||
          category.name.toLowerCase().contains(c.industryTag.toLowerCase());
      final nameMatch = c.name.toLowerCase().contains(category.name.toLowerCase()) ||
          category.name.toLowerCase().contains(c.name.toLowerCase());
      return idMatch || catMatch || indMatch || nameMatch;
    }).toList();

    // 3. If multiple circles belong to this category, show CategoryCirclesScreen so user can choose
    if (matchingCircles.length > 1 || category.circlesCount > 1) {
      final result = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (context) => CategoryCirclesScreen(category: category),
        ),
      );
      if (result == true && context.mounted) {
        context.read<CirclesBloc>().add(
          const FetchCirclesDataEvent(silent: true, forceRefresh: true),
        );
        await _loadLocalPendingIds();
      }
      return;
    }

    // 4. Find the best circle to join:
    // Prefer matching circle; otherwise fallback to an available unjoined & unrequested circle from allCircles.
    CircleEntity? targetCircle;
    if (matchingCircles.isNotEmpty) {
      targetCircle = matchingCircles.first;
    } else {
      // Find an available circle that is NOT joined and NOT pending
      targetCircle = allCircles.where((c) {
        final isJoined = myCircles.any((mc) => mc.id == c.id);
        final isPending = joinRequests.any((r) =>
            r.circleId == c.id &&
            (r.status.toLowerCase().startsWith('pending') ||
                r.status.toLowerCase() == 'requested' ||
                r.status.toLowerCase() == 'submitted'));
        return !isJoined && !isPending;
      }).firstOrNull;
    }

    targetCircle ??= allCircles.isNotEmpty ? allCircles.first : null;

    final circleId = targetCircle?.id ?? '';
    if (circleId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active circle available to join for this category.')),
      );
      return;
    }

    final result = await Navigator.push<bool>(
      context,
      CircleJoinScreen.route(
        circleId: circleId,
        defaultSectorName: category.name,
        defaultSectorId: int.tryParse(category.categoryId),
      ),
    );

    if (result == true && context.mounted) {
      context.read<CirclesBloc>().add(
        const FetchCirclesDataEvent(silent: true, forceRefresh: true),
      );
      
      final requestId = await _localDS.getRequestId(circleId) ??
          await _localDS.getRequestId(category.categoryId.toString());
      if (requestId != null) {
        // Save the request ID mapped to the category ID as well
        await _localDS.saveJoinRequest(
          circleId: category.categoryId.toString(),
          requestId: requestId,
          status: 'pending',
        );

        // Update in-memory pending cache so this tile immediately shows as
        // pending and routes to status screen on next tap
        await _markCategoryPending(category.categoryId.toString(), requestId);

        if (context.mounted) {
          FirebaseAnalyticsService.logEvent(
            name: 'join_request_created',
            parameters: {
              'circle_id': circleId,
              'request_id': requestId,
              'category_id': category.categoryId,
            },
          );

          _navigateToStatusScreen(
            context,
            CircleJoinRequestEntity(
              id: requestId,
              circleId: circleId,
              circleName: category.name,
              reasonForJoining: '',
              status: 'pending',
              statusLabel: 'Pending Approval',
              displayStatus: 'Pending',
              paymentStatus: 'unpaid',
              requestedAt: DateTime.now(),
            ),
            category.name,
          );
        }
      }
    }
  }
}



class _CategoryThemeData {
  final Color color;
  final IconData icon;
  _CategoryThemeData({required this.color, required this.icon});
}

class _ItemInfo {
  final bool isPending;
  final CircleJoinRequestEntity? request;
  _ItemInfo({required this.isPending, this.request});
}
