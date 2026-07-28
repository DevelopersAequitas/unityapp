import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/label_extension.dart';
import '../bloc/my_impacts_bloc.dart';
import '../bloc/my_impacts_event.dart';
import '../widgets/activities_tab.dart';
import '../widgets/peers_impacted_tab.dart';

class AddImpactScreen extends StatefulWidget {
  const AddImpactScreen({super.key});

  @override
  State<AddImpactScreen> createState() => _AddImpactScreenState();
}

class _AddImpactScreenState extends State<AddImpactScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<MyImpactsBloc>().add(const FetchImpactActionsEvent());
        context.read<MyImpactsBloc>().add(const FetchMyImpactsEvent());
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Widget _buildSegmentedTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFE3E6EF),
          borderRadius: BorderRadius.circular(999),
        ),
        child: TabBar(
          controller: _tabController,
          padding: const EdgeInsets.all(2),
          labelStyle: AppTypography.labelMedium,
          unselectedLabelStyle: AppTypography.labelMedium,
          labelColor: Colors.white,
          unselectedLabelColor: AppColor.textSecondary,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          indicator: BoxDecoration(
            color: AppColor.primary,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          tabs: [
            Tab(text: 'activities'.trWithFallback('Activities')),
            Tab(text: 'peers_impacted'.trWithFallback('Peers Impacted')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColor.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'add_impact'.trWithFallback('Add Impact'),
          style: AppTypography.title.copyWith(color: AppColor.textPrimary),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: _buildSegmentedTabs(),
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabController,
          children: [
            ActivitiesTab(
              onSubmitSuccess: () {
                _tabController.animateTo(1);
              },
            ),
            const PeersImpactedTab(),
          ],
        ),
      ),
    );
  }
}
