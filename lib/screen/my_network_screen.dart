import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/models/referral_system_models.dart';
import 'package:unity/services/api_service.dart';
import 'package:sizer/sizer.dart';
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
      appBar: SharedAppBar(title: Text('My Referrals'), canShowBack: true),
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
        padding: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 5.h),
        children: [
          _buildReferralCodeCard(),
          SizedBox(height: 2.h),
          _buildStatsGrid(),
          SizedBox(height: 3.h),
          Text('Referred Users', style: AppTypography.titleSmall.semiBold),
          SizedBox(height: 1.5.h),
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
      padding: EdgeInsets.all(2.h),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColor.buttonbackgroundcolor,
            AppColor.buttonbackgroundcolor.withValues(alpha: 0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(2.h),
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
            'Your Referral Code',
            style: AppTypography.labelSmall.withColor(
              Colors.white.withValues(alpha: 0.9),
            ),
          ),
          SizedBox(height: 1.h),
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
                      const SnackBar(content: Text('Code copied to clipboard')),
                    );
                  }
                },
              ),
            ],
          ),
          if (_cachedLink != null) ...[
            SizedBox(height: 1.h),
            TextButton.icon(
              onPressed: () {
                Share.share(
                  '''Just joined Peers Global - A powerful community where entrepreneurs grow together through collaboration.

It's World's first AI-powered Community of Collaboration.
Join me inside. Use my personal invite link:
👉 $_cachedLink
See you there''',
                );
              },
              icon: const Icon(Icons.share, color: Colors.white, size: 18),
              label: Text(
                'Share Referral Link',
                style: AppTypography.button.withColor(Colors.white),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 2.h,
      crossAxisSpacing: 4.w,
      childAspectRatio: 1.8,
      children: [
        _buildStatCard(
          'Total Referrals',
          _cachedStats?.totalReferrals.toString() ?? '0',
          Icons.group_add_outlined,
        ),
        _buildStatCard(
          'Total Coins',
          _cachedStats?.totalReferralCoins.toString() ?? '0',
          Icons.monetization_on_outlined,
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return Container(
      padding: EdgeInsets.all(1.5.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(1.5.h),
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 16.sp, color: AppColor.buttonbackgroundcolor),
              SizedBox(width: 1.5.w),
              Text(label, style: AppTypography.captionSmall),
            ],
          ),
          SizedBox(height: 0.8.h),
          Text(value, style: AppTypography.titleSmall.bold),
        ],
      ),
    );
  }

  Widget _buildMemberCard(ReferralMember member) {
    return Container(
      margin: EdgeInsets.only(bottom: 1.5.h),
      padding: EdgeInsets.all(1.5.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(1.5.h),
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Row(
        children: [
          _buildAvatarImage(),
          SizedBox(width: 3.w),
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
              SizedBox(height: 0.5.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.3.h),
                decoration: BoxDecoration(
                  color: member.rewardStatus == 'granted'
                      ? Colors.green.shade50
                      : Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(1.h),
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
      width: 12.w,
      height: 12.w,
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        shape: BoxShape.circle,
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Icon(
        Icons.person_outline,
        color: AppColor.iconSecondary,
        size: 20.sp,
      ),
    );
  }

  Widget _buildEmptyNetworkState() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(4.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(2.h),
        border: Border.all(
          color: AppColor.borderLight,
          style: BorderStyle.solid,
        ),
      ),
      child: Column(
        children: [
          Icon(Icons.people_outline, size: 48, color: Colors.grey.shade400),
          SizedBox(height: 2.h),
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
      padding: EdgeInsets.all(5.w),
      itemCount: 6,
      itemBuilder: (context, index) {
        return Container(
          margin: EdgeInsets.only(bottom: 2.h),
          height: index == 0 ? 15.h : 10.h,
          child: ShimmerWidget(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(1.5.h),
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
        padding: EdgeInsets.all(6.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 8.h, color: AppColor.error),
            SizedBox(height: 2.h),
            Text(message, textAlign: TextAlign.center),
            SizedBox(height: 3.h),
            ElevatedButton(onPressed: onRetry, child: Text('Retry')),
          ],
        ),
      ),
    );
  }
}
