import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:unity/screen/member_profile_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/screen/circle_members_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/marquee_text.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/animated_rank_avatar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/circle_join/presentation/bloc/circle_join_bloc.dart';
import 'package:unity/features/circle_join/presentation/widgets/circle_join_dialog.dart';
import 'package:unity/features/circle_join/data/repositories_impl/circle_join_repository_impl.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/connection_service.dart';

/// 8dp-based spacing system (Material 3).
const double _spacingUnit = 8.0;
double _spacing([num units = 1]) => _spacingUnit * units;

enum _JoinButtonState { join, requestSent, joined }

/// Responsive layout values derived from screen constraints.
class _Layout {
  final BuildContext context;
  late final MediaQueryData _media;
  late final Size _size;
  late final double width;
  late final double height;
  late final bool isCompact;
  late final bool isTablet;
  late final double padding;
  late final double tabBarHeight;
  late final int gridColumns;
  late final double avatarSize;
  late final double heroLogoSize;
  late final double minTouchTarget;

  _Layout(this.context) {
    _media = MediaQuery.of(context);
    _size = _media.size;
    width = _size.width;
    height = _size.height;
    final shortestSide = _size.shortestSide;
    isCompact = width < 600;
    isTablet = width >= 600;
    padding = (width < 360 ? 16.0 : (width > 840 ? 24.0 : 20.0)).clamp(
      16.0,
      24.0,
    );
    tabBarHeight = 48.0 + _spacing(2);
    if (width >= 900) {
      gridColumns = 4;
    } else if (width >= 600) {
      gridColumns = 3;
    } else {
      gridColumns = 2;
    }
    avatarSize = (shortestSide * 0.14).clamp(40.0, 64.0);
    heroLogoSize = (shortestSide * 0.22).clamp(64.0, 96.0);
    minTouchTarget = 48.0;
  }

  EdgeInsets get paddingAll => EdgeInsets.all(padding);
  EdgeInsets get paddingHorizontal => EdgeInsets.symmetric(horizontal: padding);
  double get safeBottom => _media.padding.bottom;
  double get safeTop => _media.padding.top;
  double scale(double base) => base * (width / 375).clamp(0.85, 1.2);
}

class CircleDetailsScreen extends StatefulWidget {
  final CircleModel circle;

  const CircleDetailsScreen({super.key, required this.circle});

  @override
  State<CircleDetailsScreen> createState() => _CircleDetailsScreenState();
}

class _CircleDetailsScreenState extends State<CircleDetailsScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _fadeController;
  late AnimationController _checkController;
  late CircleModel _circle;
  final CircleService _circleService = CircleService();
  final ProfileService _profileService = ProfileService();
  final ConnectionService _connectionService = ConnectionService();
  final TextEditingController _joinReasonController = TextEditingController();
  bool _isLoading = true;
  bool _isMembersLoading = true;
  String? _userCity;
  _JoinButtonState _joinState = _JoinButtonState.join;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _circle = widget.circle;

    // Initial join state comes from the CircleModel we receive.
    // FeedScreen already upgrades `isJoined` to true when payment_status is paid.
    final isJoinedEffective = _circle.isJoined;

    _joinState = isJoinedEffective
        ? _JoinButtonState.joined
        : _JoinButtonState.join;
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeController.forward();
    if (isJoinedEffective) _checkController.forward();
    _loadCircleData();
    _loadCircleMembers();
    _loadUserCity();
    _checkExistingJoinRequest();
    _startAutoRefresh();
  }

  Future<void> _loadUserCity() async {
    try {
      final res = await _profileService.getProfile();
      if (res['success'] == true && res['data'] != null) {
        if (mounted) {
          setState(() {
            final cityData = res['data']['city'];
            String fullCity = '';
            if (cityData is Map) {
              fullCity = cityData['name']?.toString() ?? '';
            } else {
              fullCity = cityData?.toString() ?? '';
            }
            // Only keep the first part before any comma (e.g., "Ahmedabad, Gujarat" -> "Ahmedabad")
            _userCity = fullCity.split(',').first.trim();
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading profile city: $e');
    }
  }

  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted && !_circle.isJoined) {
        _loadCircleData(silent: true);
        _checkExistingJoinRequest();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (mounted && !_circle.isJoined) {
        _loadCircleData(silent: true);
        _checkExistingJoinRequest();
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _refreshTimer?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _fadeController.dispose();
    _checkController.dispose();
    _joinReasonController.dispose();
    super.dispose();
  }

  Future<void> _loadCircleData({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);
    try {
      final details = await _circleService.fetchCircleDetails(_circle.id);
      if (!mounted) return;
      if (details != null) {
        setState(() {
          // Preserve joined state if we already treated this circle as joined
          // (for example, because payment_status was paid).
          final effectiveJoined = _circle.isJoined || details.isJoined;

          _circle = _circle.copyWith(
            name: details.name,
            tagline: details.tagline,
            bannerColor: details.bannerColor,
            icon: details.icon,
            memberCount: details.memberCount,
            activityFrequency: details.activityFrequency,
            description: details.description,
            isJoined: effectiveJoined,
          );

          if (effectiveJoined) {
            _joinState = _JoinButtonState.joined;
            _checkController.forward();
          }
        });
      }
    } finally {
      if (mounted && !silent) setState(() => _isLoading = false);
      _loadCircleMembers();
    }
  }

  Future<void> _loadCircleMembers() async {
    setState(() => _isMembersLoading = true);
    try {
      final members = await _circleService.fetchCircleMembers(_circle.id);
      if (!mounted) return;
      setState(() => _circle = _circle.copyWith(members: members));
    } finally {
      if (mounted) setState(() => _isMembersLoading = false);
    }
  }

  Future<void> _checkExistingJoinRequest() async {
    // If already joined, no need to check join requests.
    if (_circle.isJoined) return;
    try {
      final hasRequest = await _circleService.hasActiveJoinRequestForCircle(
        _circle.id,
      );
      if (!mounted) return;
      if (hasRequest) {
        setState(() {
          _joinState = _JoinButtonState.requestSent;
        });
      }
    } catch (_) {
      // Ignore errors; leave join state as-is.
    }
  }

  Color _getBannerColor() {
    switch (_circle.bannerColor) {
      case 'purple':
        return AppColor.buttonbackgroundcolor;
      case 'orange':
        return Colors.orange;
      case 'green':
        return Colors.green;
      case 'dark':
        return Colors.grey.shade800;
      default:
        return AppColor.buttonbackgroundcolor;
    }
  }

  IconData _getIcon() {
    switch (_circle.icon) {
      case 'design':
        return Icons.palette;
      case 'flame':
        return Icons.local_fire_department;
      case 'nature':
        return Icons.eco;
      case 'project':
        return Icons.work;
      case 'book':
        return Icons.book;
      default:
        return Icons.circle;
    }
  }

  Future<void> _onJoinTap() async {
    if (_joinState != _JoinButtonState.join) return;

    setState(() => _isLoading = true);
    try {
      final hasRequest = await _circleService.hasActiveJoinRequestForCircle(
        _circle.id,
      );
      if (!mounted) return;
      setState(() => _isLoading = false);

      if (hasRequest) {
        setState(() => _joinState = _JoinButtonState.requestSent);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'You already have a pending join request for this circle.',
            ),
          ),
        );
        return;
      }

      final result = await showDialog<bool>(
        context: context,
        builder: (context) => BlocProvider(
          create: (context) =>
              CircleJoinBloc(CircleJoinRepositoryImpl(ApiService()))..add(
                FetchCategoriesEvent(
                  _circle.id,
                  defaultSectorName: _circle.type,
                ),
              ),
          child: CircleJoinDialog(circleId: _circle.id),
        ),
      );

      if (result == true) {
        if (!mounted) return;
        setState(() => _joinState = _JoinButtonState.requestSent);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Circle join request submitted successfully.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final layout = _Layout(context);
    final primary = _getBannerColor();

    return Scaffold(
      backgroundColor: AppColor.backgroundSecondary,
      body: FadeTransition(
        opacity: CurvedAnimation(
          parent: _fadeController,
          curve: Curves.easeOut,
        ),
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: 240,
                  pinned: true,
                  stretch: true,
                  backgroundColor: primary,
                  elevation: 0,
                  leading: const BackButton(color: Colors.white),
                  title: MarqueeText(
                    text: _circle.name,
                    style: AppTypography.title.copyWith(color: Colors.white),
                  ),
                  flexibleSpace: FlexibleSpaceBar(
                    background: _buildHeroBackground(layout, primary),
                    stretchModes: const [
                      StretchMode.zoomBackground,
                      StretchMode.blurBackground,
                    ],
                  ),
                ),
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      if (_isLoading)
                        const LinearProgressIndicator(minHeight: 2),
                      _buildAboutTab(layout),
                    ],
                  ),
                ),
              ],
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildStickyCTA(layout),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroBackground(_Layout layout, Color primary) {
    final secondary = AppColor.primaryLight;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primary.withOpacity(0.95),
            primary,
            secondary.withOpacity(0.95),
          ],
          stops: const [0.0, 0.45, 1.0],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            bottom: _spacing(4),
            left: layout.padding,
            right: layout.padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _circle.tagline.isNotEmpty ? _circle.tagline : 'Community',
                  style: AppTypography.titleSmall.copyWith(
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: _spacing(1),
                  runSpacing: _spacing(1),
                  children: [
                    _buildPill(
                      layout,
                      Icons.location_on_rounded,
                      _circle.cityName.isNotEmpty
                          ? '${_circle.cityName} Circle'
                          : 'Global',
                    ),
                    _buildPill(layout, Icons.lock_rounded, 'Private'),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            right: layout.padding,
            bottom: _spacing(2),
            child: Hero(
              tag: 'circle_logo_${_circle.id}',
              child: Container(
                width: layout.heroLogoSize,
                height: layout.heroLogoSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/circlelogo.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(_Layout layout, int activitiesCount) {
    final textStyleLabel = AppTypography.labelSmall.copyWith(
      color: Colors.white.withOpacity(0.85),
    );
    final textStyleValue = AppTypography.titleSmall.copyWith(
      color: Colors.white,
      fontWeight: FontWeight.w700,
    );

    Widget buildStat(IconData icon, String label, String value) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: layout.scale(14),
                  color: Colors.white.withOpacity(0.9),
                ),
                SizedBox(width: _spacing(0.5)),
                Text(label, style: textStyleLabel),
              ],
            ),
            SizedBox(height: _spacing(0.5)),
            Text(value, style: textStyleValue),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(_spacing(1.5)),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(_spacing(2.5)),
        border: Border.all(color: Colors.white.withOpacity(0.22)),
      ),
      child: Row(
        children: [
          buildStat(
            Icons.calendar_today_rounded,
            'Activities',
            activitiesCount.toString(),
          ),
          SizedBox(width: _spacing(1.5)),
          buildStat(Icons.bolt_rounded, 'Activity', _circle.activityFrequency),
        ],
      ),
    );
  }

  Widget _buildPill(_Layout layout, IconData icon, String label) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: _spacing(2),
        vertical: _spacing(1),
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(_spacing(2)),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: layout.scale(12), color: Colors.white),
          SizedBox(width: _spacing(1)),
          Flexible(
            child: Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: Colors.white.withOpacity(0.95),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutTab(_Layout layout) {
    return Padding(
      padding: layout.paddingAll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Basic Info & Status Card
          _buildInfoSection(layout, 'General Information', [
            _buildDetailInfoRow(
              layout,
              'Circle Type',
              _circle.type.isNotEmpty ? _circle.type : 'Community',
            ),
            _buildDetailInfoRow(
              layout,
              'Industry',
              _circle.industryTag.isNotEmpty ? _circle.industryTag : 'Global',
            ),
            _buildDetailInfoRow(
              layout,
              'Stage',
              _circle.stage.isNotEmpty ? _circle.stage : 'Established',
            ),
            _buildDetailInfoRow(
              layout,
              'Ranking',
              _circle.ranking.isNotEmpty ? _circle.ranking : 'N/A',
            ),
            _buildDetailInfoRow(
              layout,
              'Launch Date',
              _circle.launchDate.isNotEmpty ? _circle.launchDate : 'N/A',
            ),
            _buildDetailInfoRow(
              layout,
              'Location',
              '${_circle.cityState}, ${_circle.country}',
            ),
          ], Icons.info_outline_rounded),
          SizedBox(height: _spacing(3)),

          // Description Card
          _buildInfoSection(layout, 'Description', [
            Text(
              _circle.description.isNotEmpty
                  ? _circle.description
                  : 'Details about this circle will appear here once they\'re added.',
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.textSecondary,
                height: 1.55,
              ),
            ),
          ], Icons.description_outlined),
          SizedBox(height: _spacing(3)),

          // Meeting Logistics Card
          _buildInfoSection(layout, 'Meeting Logistics', [
            _buildDetailInfoRow(
              layout,
              'Meeting Date',
              _circle.meetingDate.isNotEmpty ? _circle.meetingDate : 'TBD',
            ),
            _buildDetailInfoRow(layout, 'Frequency', _circle.activityFrequency),
            _buildDetailInfoRow(
              layout,
              'Repeat Pattern',
              _circle.meetingRepeat.isNotEmpty ? _circle.meetingRepeat : 'N/A',
            ),
          ], Icons.event_repeat_rounded),
          SizedBox(height: _spacing(3)),

          // Leadership Card (Founder & Directors)
          _buildInfoSection(layout, 'Leadership', [
            _buildLeadershipDetail(
              layout,
              'Founder',
              _circle.founderName,
              _circle.founderCity,
              _circle.founderCompany,
            ),
            const Divider(height: 32),
            _buildLeadershipDetail(
              layout,
              'Circle Director',
              _circle.directorName,
              _circle.directorCity,
              _circle.directorCompany,
            ),
            const Divider(height: 32),
            _buildLeadershipDetail(
              layout,
              'Industry Director',
              _circle.industryDirectorName,
              _circle.industryDirectorCity,
              _circle.industryDirectorCompany,
            ),
          ], Icons.admin_panel_settings_outlined),
          SizedBox(height: _spacing(3)),

          // Peers Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Circle Peers (${_circle.memberCount})',
                style: AppTypography.title.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColor.textHeading,
                ),
              ),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CircleMembersScreen(circle: _circle),
                  ),
                ),
                child: Text(
                  'See all',
                  style: AppTypography.label.copyWith(color: AppColor.primary),
                ),
              ),
            ],
          ),
          SizedBox(height: _spacing(2)),
          if (_circle.members.isNotEmpty) _buildMembersCardList(layout),
          SizedBox(height: layout.safeBottom + _spacing(10)),
        ],
      ),
    );
  }

  Widget _buildMembersCardList(_Layout layout) {
    final members = _circle.members;
    final displayCount = members.length > 5 ? 5 : members.length;

    return Column(
      children: [
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: displayCount,
          separatorBuilder: (context, index) => Divider(
            height: 1,
            color: Colors.grey.shade200,
            indent: 70, // Align with the start of the text
          ),
          itemBuilder: (context, index) {
            final member = members[index];
            return InkWell(
              onTap: () {
                if (!_circle.isJoined) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'You are not a member of this circle. Join the circle to view member profiles.',
                      ),
                      backgroundColor: AppColor.buttonbackgroundcolor,
                    ),
                  );
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MemberProfileScreen(memberId: member.id),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  children: [
                    // Custom Avatar with Blue Ring and Shadow
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF1E60BF).withOpacity(0.3),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.withOpacity(0.08),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(2.5),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (member.avatar.isNotEmpty && member.avatar != 'null')
                              ? Colors.grey.shade100
                              : const Color(0xFF1E60BF),
                        ),
                        child: ClipOval(
                          child: (member.avatar.isNotEmpty && member.avatar != 'null')
                              ? Image.network(
                                  member.avatar,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Center(
                                    child: Text(
                                      member.name.isNotEmpty ? member.name[0].toUpperCase() : '?',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 20,
                                      ),
                                    ),
                                  ),
                                )
                              : Center(
                                  child: Text(
                                    member.name.isNotEmpty ? member.name[0].toUpperCase() : '?',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 20,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Name and Business
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            member.name.toUpperCase(),
                            style: AppTypography.titleSmall.bold.copyWith(
                              color: const Color(0xFF0D1B2A), // Dark Navy/Black
                              letterSpacing: 0.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                Icons.business_center_outlined,
                                size: 16,
                                color: Colors.grey.shade500,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  member.companyName ?? 'Independent Professional',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: Colors.grey.shade600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Connect Button
                    Material(
                      color: const Color(0xFF1E60BF), // Vibrant Blue from image
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        onTap: () async {
                          try {
                            await _connectionService.sendConnectionRequest(member.id);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Request sent to ${member.name}'),
                                  backgroundColor: AppColor.success,
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to send request: $e'),
                                  backgroundColor: AppColor.error,
                                ),
                              );
                            }
                          }
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.person_add_alt_1_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Connect',
                                style: AppTypography.label.bold.copyWith(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildActivityCard(CircleActivity activity, _Layout layout) {
    final monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return Container(
      margin: EdgeInsets.only(bottom: _spacing(2)),
      padding: EdgeInsets.all(_spacing(2)),
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: BorderRadius.circular(_spacing(2)),
        border: Border.all(color: AppColor.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: layout.scale(48),
            padding: EdgeInsets.symmetric(vertical: _spacing(1)),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColor.primary.withOpacity(0.15),
                  AppColor.primaryLight.withOpacity(0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(_spacing(1.5)),
            ),
            child: Column(
              children: [
                Text(
                  monthNames[activity.date.month - 1],
                  style: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColor.primary,
                  ),
                ),
                Text(
                  '${activity.date.day}',
                  style: AppTypography.titleSmall.copyWith(
                    color: AppColor.primary,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: _spacing(2)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.title,
                  style: AppTypography.titleSmall.copyWith(
                    color: AppColor.textHeading,
                  ),
                ),
                SizedBox(height: _spacing(0.5)),
                Text(
                  activity.description,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivitiesTab(_Layout layout) {
    return SingleChildScrollView(
      padding: layout.paddingAll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Activities',
            style: AppTypography.title.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColor.textHeading,
            ),
          ),
          SizedBox(height: _spacing(2)),
          ..._circle.activities.map((a) => _buildActivityCard(a, layout)),
        ],
      ),
    );
  }

  Widget _buildStickyCTA(_Layout layout) {
    final minHeight = layout.minTouchTarget;
    final horizontalPadding = layout.padding;
    final bottomPadding = (layout.safeBottom).clamp(_spacing(2), _spacing(3));

    if (_joinState == _JoinButtonState.joined) {
      return const SizedBox.shrink();
    } else if (_joinState == _JoinButtonState.requestSent) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            _spacing(1),
            horizontalPadding,
            bottomPadding,
          ),
          child: Container(
            constraints: BoxConstraints(minHeight: minHeight),
            padding: EdgeInsets.symmetric(vertical: _spacing(1.2)),
            decoration: BoxDecoration(
              color: AppColor.background,
              borderRadius: BorderRadius.circular(_spacing(2.5)),
              border: Border.all(color: AppColor.primary.withOpacity(0.4)),
              boxShadow: [
                BoxShadow(
                  color: AppColor.primary.withOpacity(0.15),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.hourglass_top_rounded,
                  color: AppColor.primary,
                  size: layout.scale(24),
                ),
                SizedBox(width: _spacing(1)),
                Text(
                  'Request Sent',
                  style: AppTypography.button.copyWith(
                    color: AppColor.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          _spacing(1),
          horizontalPadding,
          bottomPadding,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _onJoinTap,
            borderRadius: BorderRadius.circular(_spacing(2.5)),
            child: Container(
              width: double.infinity,
              constraints: BoxConstraints(minHeight: minHeight),
              padding: EdgeInsets.symmetric(vertical: _spacing(1.2)),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_spacing(2.5)),
                boxShadow: [
                  BoxShadow(
                    color: AppColor.primary.withOpacity(0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                    spreadRadius: -2,
                  ),
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColor.primary, AppColor.primaryLight],
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: layout.scale(22),
                  ),
                  SizedBox(width: _spacing(1)),
                  Text(
                    'Join Circle',
                    style: AppTypography.button.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoSection(
    _Layout layout,
    String title,
    List<Widget> children,
    IconData icon,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(_spacing(2)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(_spacing(3)),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColor.primary),
              SizedBox(width: _spacing(1)),
              Text(
                title,
                style: AppTypography.titleSmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColor.textHeading,
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          ...children,
        ],
      ),
    );
  }

  Widget _buildDetailInfoRow(_Layout layout, String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: _spacing(1.5)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: AppColor.textSecondary,
            ),
          ),
          Text(
            value,
            style: AppTypography.bodySmall.copyWith(
              color: AppColor.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeadershipDetail(
    _Layout layout,
    String title,
    String name,
    String city,
    String company,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.labelSmall.copyWith(
            color: AppColor.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: _spacing(1)),
        Text(
          name.isNotEmpty ? name : 'Not Assigned',
          style: AppTypography.titleSmall.copyWith(fontWeight: FontWeight.bold),
        ),
        if (company.isNotEmpty || city.isNotEmpty)
          Text(
            '${company.isNotEmpty ? company : ''}${company.isNotEmpty && city.isNotEmpty ? ' • ' : ''}${city.isNotEmpty ? city : ''}',
            style: AppTypography.captionSmall.copyWith(
              color: AppColor.textSecondary,
            ),
          ),
      ],
    );
  }
}
