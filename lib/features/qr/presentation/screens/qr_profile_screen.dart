import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/features/qr/presentation/widgets/qr_scan_tab.dart';
import 'package:unity/features/qr/presentation/widgets/qr_my_code_tab.dart';

class QrProfileScreen extends StatefulWidget {
  final String userId;
  final String userName;
  final String? userAvatar;
  final String? referralCode;

  const QrProfileScreen({
    super.key,
    required this.userId,
    required this.userName,
    this.userAvatar,
    this.referralCode,
  });

  @override
  State<QrProfileScreen> createState() => _QrProfileScreenState();
}

class _QrProfileScreenState extends State<QrProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SharedAppBar(
        titleText: 'QR Profile',
        canShowBack: true,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColor.primary,
          unselectedLabelColor: AppColor.textSecondary,
          indicatorColor: AppColor.primary,
          indicatorSize: TabBarIndicatorSize.label,
          indicatorWeight: 3,
          labelStyle: AppTypography.button.copyWith(
            fontWeight: FontWeight.w800,
          ),
          tabs: const [
            Tab(text: 'Scan QR', icon: Icon(Iconsax.scan)),
            Tab(text: 'My QR Code', icon: Icon(Iconsax.barcode)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          QrScanTab(userId: widget.userId),
          QrMyCodeTab(
            userId: widget.userId,
            userName: widget.userName,
            userAvatar: widget.userAvatar,
            referralCode: widget.referralCode,
          ),
        ],
      ),
    );
  }
}
