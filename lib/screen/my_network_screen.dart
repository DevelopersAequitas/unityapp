import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/models/referral_system_models.dart';
import 'package:unity/services/api_service.dart';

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
      appBar: SharedAppBar(title: const Text('Community Rewards'), canShowBack: true),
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
            ...(_cachedMembers ?? []).map((member) => _buildMemberCard(member)),
        ],
      ),
    );
  }

  Widget _buildReferralCodeCard() {
    return Container(
      padding: EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColor.buttonbackgroundcolor,
            AppColor.buttonbackgroundcolor.withValues(alpha: 0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: [
          BoxShadow(
            color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'Your Invite Code',
            style: AppTypography.labelSmall.withColor(
              Colors.white.withValues(alpha: 0.9),
            ),
          ),
          SizedBox(height: 8.0),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _cachedCode ?? '---',
                style: AppTypography.h4.bold.withColor(Colors.white),
              ),
              IconButton(
                icon: const Icon(Icons.copy, color: Colors.white, size: 20),
                onPressed: () {
                  if (_cachedCode != null) {
                    Clipboard.setData(ClipboardData(text: _cachedCode!));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Invite code copied to clipboard')),
                    );
                  }
                },
              ),
            ],
          ),
          if (_cachedLink != null) ...[
            SizedBox(height: 8.0),
            TextButton.icon(
              onPressed: () {
                SharePlus.instance.share(
                  ShareParams(
                    text:
                        '''Just joined Peers Global - A powerful community where entrepreneurs grow together through collaboration.

It's World's first AI-powered Community of Collaboration.
Join me inside. Use my personal invite link:
👉 $_cachedLink
See you there''',
                  ),
                );
              },
              icon: const Icon(Icons.share, color: Colors.white, size: 18),
              label: Text(
                'Share Invite Link',
                style: AppTypography.button.withColor(Colors.white),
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
    final int totalInvites = (_cachedStats?.totalReferrals != null && _cachedStats!.totalReferrals > 0)
        ? _cachedStats!.totalReferrals
        : members.length;

    final int calculatedCoins = members.fold<int>(0, (sum, m) => sum + m.coins);
    final int totalCoins = (_cachedStats?.totalReferralCoins != null && _cachedStats!.totalReferralCoins > 0)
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
          Icons.group_add_outlined,
        ),
        _buildStatCard(
          'Total Coins',
          totalCoins.toString(),
          Icons.monetization_on_outlined,
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return Container(
      padding: EdgeInsets.all(12.0),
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
              Icon(icon, size: 20.0, color: AppColor.buttonbackgroundcolor),
              SizedBox(width: 6.0),
              Text(label, style: AppTypography.captionSmall),
            ],
          ),
          SizedBox(height: 6.0),
          Text(value, style: AppTypography.titleSmall.bold),
        ],
      ),
    );
  }

  Widget _buildMemberCard(ReferralMember member) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.0),
      padding: EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Row(
        children: [
          _buildAvatarImage(),
          SizedBox(width: 12.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.name, style: AppTypography.titleSmall.semiBold),
                Text(member.email, style: AppTypography.caption),
                if (member.businessName != null)
                  Text(member.businessName!, style: AppTypography.captionSmall),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '+${member.coins} Coins',
                style: AppTypography.labelMedium.semiBold.withColor(
                  Colors.green,
                ),
              ),
              SizedBox(height: 4.0),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
                decoration: BoxDecoration(
                  color: member.rewardStatus == 'granted'
                      ? Colors.green.shade50
                      : Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: Text(
                  member.rewardStatus.toUpperCase(),
                  style: AppTypography.captionSmall.semiBold.withColor(
                    member.rewardStatus == 'granted'
                        ? Colors.green
                        : Colors.orange,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarImage() {
    return Container(
      width: 45.0,
      height: 45.0,
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        shape: BoxShape.circle,
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Icon(
        Icons.person_outline,
        color: AppColor.iconSecondary,
        size: 24.0,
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
