import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/models/referral_system_models.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:unity/widgets/coin_icon.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class MyNetworkScreen extends StatefulWidget {
  const MyNetworkScreen({super.key});

  @override
  State<MyNetworkScreen> createState() => _MyNetworkScreenState();
}

class _MyNetworkScreenState extends State<MyNetworkScreen> {
  final ApiService _apiService = ApiService();

  // Static cache to keep data across screen visits
  static List<ReferralMember>? _cachedMembers;
  static ReferralStats? _cachedStats;
  static String? _cachedCode;
  static String? _cachedLink;

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Only show loading if we don't have cached data
    if (_cachedMembers == null || _cachedStats == null) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    // Try to load cached code immediately from SharedPreferences
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedCode = prefs.getString('referral_code');
      if (cachedCode != null && cachedCode.isNotEmpty) {
        setState(() {
          _cachedCode = cachedCode;
        });
      }
    } catch (_) {}

    try {
      // 1. Load Stats
      final statsResponse = await _apiService.get(
        '/referrals/stats',
        requiresAuth: true,
      );
      if (statsResponse.statusCode == 200) {
        final data = jsonDecode(statsResponse.body);
        if (data['success'] == true && data['data'] != null) {
          _cachedStats = ReferralStats.fromJson(data['data']);
        }
      }

      // 2. Load Members
      final membersResponse = await _apiService.get(
        '/referrals/members',
        requiresAuth: true,
      );
      if (membersResponse.statusCode == 200) {
        final data = jsonDecode(membersResponse.body);
        if (data['success'] == true && data['data'] != null) {
          final items = data['data']['items'] as List?;
          if (items != null) {
            _cachedMembers = items
                .map((e) => ReferralMember.fromJson(e))
                .toList();
          } else {
            _cachedMembers = [];
          }
        }
      }

      // 3. Load Referral Code
      final codeResponse = await _apiService.post(
        '/referrals/generate',
        body: {},
        requiresAuth: true,
      );
      if (codeResponse.statusCode == 200) {
        final data = jsonDecode(codeResponse.body);
        if (data['success'] == true && data['data'] != null) {
          _cachedCode = data['data']['referral_code'];
          _cachedLink = data['data']['referral_link'];

          if (_cachedCode != null) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('referral_code', _cachedCode!);
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading network data: $e');
      // If we have no cached data at all, show an error
      if (_cachedMembers == null) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Error loading network: ${e.toString()}';
          });
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: SharedAppBar(
        title: const Text('Community Rewards'),
        canShowBack: true,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return _buildShimmerList();
    }

    if (_errorMessage != null) {
      return _buildErrorState(_errorMessage!, _loadData);
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColor.buttonbackgroundcolor,
      child: ListView(
        padding: EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 40.0),
        children: [
          _buildReferralCodeCard(),
          SizedBox(height: 16.0),
          _buildStatsGrid(),
          SizedBox(height: 24.0),
          Text('Invited Friends', style: AppTypography.titleSmall.semiBold),
          SizedBox(height: 12.0),
          if ((_cachedMembers ?? []).isEmpty)
            _buildEmptyNetworkState()
          else
            ...(_cachedMembers ?? []).map(
              (member) => _ReferralMemberTile(member: member),
            ),
        ],
      ),
    );
  }

  Widget _buildReferralCodeCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColor.buttonbackgroundcolor,
            AppColor.buttonbackgroundcolor.withValues(alpha: 0.85),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12.0),
        boxShadow: [
          BoxShadow(
            color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.2),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Text(
                  'Your Invite Code: ',
                  style: AppTypography.bodyMedium.withColor(
                    Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                Flexible(
                  child: Text(
                    _cachedCode ?? '---',
                    style: AppTypography.h5.bold.withColor(Colors.white),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              if (_cachedCode != null && _cachedCode!.isNotEmpty) {
                Clipboard.setData(ClipboardData(text: _cachedCode!));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Invite code copied to clipboard'),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
            child: const Padding(
              padding: EdgeInsets.all(6.0),
              child: Icon(Icons.copy, color: Colors.white, size: 20),
            ),
          ),
          if (_cachedLink != null && _cachedLink!.isNotEmpty) ...[
            const SizedBox(width: 4.0),
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                final communityName = AppEnvironment.product == Product.fampreneur
                    ? 'Fempreneur'
                    : (AppEnvironment.product == Product.greenpreneur
                        ? 'Greenpreneur'
                        : 'Peers Global');
                SharePlus.instance.share(
                  ShareParams(
                    text:
                        '''Just joined $communityName - A powerful community where entrepreneurs grow together through collaboration.

It's World's first AI-powered Community of Collaboration.
Join me inside. Use my personal invite link:
👉 $_cachedLink
See you there''',
                  ),
                );
              },
              child: const Padding(
                padding: EdgeInsets.all(6.0),
                child: Icon(Icons.share, color: Colors.white, size: 20),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    final members = _cachedMembers ?? [];

    // Fallback logic: if stats API returns 0 or null but members exist, calculate dynamically
    final int totalInvites =
        (_cachedStats?.totalReferrals != null &&
            _cachedStats!.totalReferrals > 0)
        ? _cachedStats!.totalReferrals
        : members.length;

    final int calculatedCoins = members.fold<int>(0, (sum, m) => sum + m.coins);
    final int totalCoins =
        (_cachedStats?.totalReferralCoins != null &&
            _cachedStats!.totalReferralCoins > 0)
        ? _cachedStats!.totalReferralCoins
        : calculatedCoins;

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16.0,
      crossAxisSpacing: 16.0,
      childAspectRatio: 1.8,
      children: [
        _buildStatCard(
          'Total Invites',
          totalInvites.toString(),
          icon: Icons.group_add_outlined,
        ),
        _buildStatCard(
          'Total Coins',
          totalCoins.toString(),
          customIcon: const CoinIcon(size: 22.0),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String label,
    String value, {
    IconData? icon,
    Widget? customIcon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              if (customIcon != null)
                customIcon
              else if (icon != null)
                Icon(icon, size: 20.0, color: AppColor.buttonbackgroundcolor),
              const SizedBox(width: 8.0),
              Text(label, style: AppTypography.captionSmall),
            ],
          ),
          const SizedBox(height: 6.0),
          Text(value, style: AppTypography.titleSmall.bold),
        ],
      ),
    );
  }

  Widget _buildEmptyNetworkState() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(32.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: AppColor.borderLight,
          style: BorderStyle.solid,
        ),
      ),
      child: Column(
        children: [
          Icon(Icons.people_outline, size: 48, color: Colors.grey.shade400),
          SizedBox(height: 16.0),
          Text(
            'No referrals in your network yet.',
            style: AppTypography.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerList() {
    return ListView.builder(
      padding: EdgeInsets.all(20.0),
      itemCount: 6,
      itemBuilder: (context, index) {
        return Container(
          margin: EdgeInsets.only(bottom: 16.0),
          height: index == 0 ? 122.0 : 80.0,
          child: ShimmerWidget(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(12.0),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildErrorState(String message, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 65.0, color: AppColor.error),
            SizedBox(height: 16.0),
            Text(message, textAlign: TextAlign.center),
            SizedBox(height: 24.0),
            ElevatedButton(onPressed: onRetry, child: Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _ReferralMemberTile extends StatefulWidget {
  final ReferralMember member;

  const _ReferralMemberTile({required this.member});

  @override
  State<_ReferralMemberTile> createState() => _ReferralMemberTileState();
}

class _ReferralMemberTileState extends State<_ReferralMemberTile> {
  MemberDetail? _memberDetail;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchMemberDetails();
  }

  Future<void> _fetchMemberDetails() async {
    if (widget.member.id.isEmpty) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      return;
    }

    try {
      final service = ConnectionService();
      final detail = await service.getMemberDetail(widget.member.id);
      if (mounted) {
        setState(() {
          _memberDetail = detail;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12.0),
        height: 72,
        child: ShimmerWidget(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(12.0),
            ),
          ),
        ),
      );
    }

    final memberObj =
        _memberDetail ??
        {
          'id': widget.member.id,
          'displayName': widget.member.name,
          'companyName': widget.member.businessName,
        };

    return Container(
      margin: const EdgeInsets.only(bottom: 12.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: AppColor.borderLight),
      ),
      child: PeerDetailsTile(
        member: memberObj,
        action: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '+${widget.member.coins} Coins',
              style: AppTypography.labelMedium.semiBold.withColor(Colors.green),
            ),
            const SizedBox(height: 4.0),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8.0,
                vertical: 2.0,
              ),
              decoration: BoxDecoration(
                color: widget.member.rewardStatus.toLowerCase() == 'granted'
                    ? Colors.green.shade50
                    : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: Text(
                widget.member.rewardStatus.toUpperCase(),
                style: AppTypography.captionSmall.semiBold.withColor(
                  widget.member.rewardStatus.toLowerCase() == 'granted'
                      ? Colors.green
                      : Colors.orange,
                ),
              ),
            ),
          ],
        ),
        onTap: () {
          final targetId = widget.member.id.isNotEmpty
              ? widget.member.id
              : (_memberDetail?.id ?? '');
          if (targetId.isNotEmpty) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MemberProfileScreen(
                  memberId: targetId,
                  displayName: widget.member.name.isNotEmpty
                      ? widget.member.name
                      : null,
                ),
              ),
            );
          }
        },
      ),
    );
  }
}
