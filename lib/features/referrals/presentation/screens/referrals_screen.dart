import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/referrals/presentation/screens/referral_passed_form_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonial_form_screen.dart';
import 'package:unity/screen/deal_form_screen.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import '../../domain/entities/referral.dart';
import '../../domain/entities/referral_status_option.dart';
import '../bloc/referral_bloc.dart';
import '../bloc/referral_event.dart';
import '../bloc/referral_state.dart';
import '../widgets/referral_card.dart';
import '../widgets/referral_custom_tabs.dart';
import '../widgets/referral_search_bar.dart';
import '../widgets/referral_status_bottom_sheet.dart';

class ReferralsScreen extends StatefulWidget {
  const ReferralsScreen({super.key});

  @override
  State<ReferralsScreen> createState() => _ReferralsScreenState();
}

class _ReferralsScreenState extends State<ReferralsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    context.read<ReferralBloc>().add(const FetchReferralsEvent());
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<Referral> _filterReferrals(List<Referral> items) {
    if (_searchController.text.trim().isEmpty) return items;
    final query = _searchController.text.toLowerCase();
    return items.where((r) {
      return r.otherUserName.toLowerCase().contains(query) ||
          r.referralOf.toLowerCase().contains(query) ||
          r.email.toLowerCase().contains(query) ||
          r.phone.contains(query) ||
          r.remarks.toLowerCase().contains(query);
    }).toList();
  }

  void _showFullScreenImage(String imageUrl) {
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
              child: Center(child: Image.network(imageUrl, fit: BoxFit.contain)),
            ),
          ),
        ),
      ),
    );
  }

  void _showStatusBottomSheet(Referral referral) {
    final bloc = context.read<ReferralBloc>();
    bloc.add(const FetchReferralStatusesEvent());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      builder: (ctx) {
        return BlocBuilder<ReferralBloc, ReferralState>(
          builder: (context, state) {
            return ReferralStatusBottomSheet(
              referral: referral,
              statusOptions: state.statusOptions,
              isLoading: state.statusOptions.isEmpty,
              onSelectStatus: (opt) => _handleStatusSelection(ctx, referral, opt),
            );
          },
        );
      },
    );
  }

  void _handleStatusSelection(
    BuildContext sheetContext,
    Referral referral,
    ReferralStatusOption status,
  ) {
    final statusId = status.id;
    final cleanName = status.name.trim().toLowerCase();

    if (statusId == 4 || cleanName == 'got the business') {
      Navigator.pop(sheetContext);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => DealFormScreen(
            referralId: referral.id,
            toUserId: referral.fromUserId,
          ),
        ),
      ).then((val) {
        if (!mounted) return;
        if (val == true) {
          context.read<ReferralBloc>().add(
                UpdateReferralStatusEvent(
                  referralId: referral.id,
                  statusId: 4,
                ),
              );
        }
      });
    } else if (statusId == 5 || cleanName == 'got things done') {
      Navigator.pop(sheetContext);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TestimonialFormScreen(
            referralId: referral.id,
            toUserId: referral.fromUserId,
          ),
        ),
      ).then((val) {
        if (!mounted) return;
        if (val == true) {
          context.read<ReferralBloc>().add(
                UpdateReferralStatusEvent(
                  referralId: referral.id,
                  statusId: 5,
                ),
              );
        }
      });
    } else {
      Navigator.pop(sheetContext);
      context.read<ReferralBloc>().add(
            UpdateReferralStatusEvent(
              referralId: referral.id,
              statusId: statusId,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ReferralBloc, ReferralState>(
      listener: (context, state) {
        if (state.successMessage != null && state.isUpdatingStatus == false) {
          AppSnackBar.showSuccess(context, state.successMessage!);
        } else if (state.error != null) {
          AppSnackBar.showError(context, state.error!);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: const SharedAppBar(titleText: 'Referrals'),
        body: BlocBuilder<ReferralBloc, ReferralState>(
          builder: (context, state) {
            return Column(
              children: [
                ReferralCustomTabs(
                  tabController: _tabController,
                  givenCount: state.givenCount,
                  receivedCount: state.receivedCount,
                ),
                ReferralSearchBar(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  onClear: () => setState(() => _searchController.clear()),
                ),
                const SizedBox(height: 16.0),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildTabList(
                        items: _filterReferrals(state.givenReferrals),
                        isLoading: state.isLoadingGiven,
                        emptyTitle: 'No Referrals Given Yet',
                        emptyMsg: 'Start sharing referrals with others!',
                        onRefresh: () async => context
                            .read<ReferralBloc>()
                            .add(const FetchGivenReferralsEvent()),
                      ),
                      _buildTabList(
                        items: _filterReferrals(state.receivedReferrals),
                        isLoading: state.isLoadingReceived,
                        emptyTitle: 'No Referrals Received Yet',
                        emptyMsg: 'Referrals you receive will appear here',
                        onRefresh: () async => context
                            .read<ReferralBloc>()
                            .add(const FetchReceivedReferralsEvent()),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        floatingActionButton: _buildFab(),
      ),
    );
  }

  Widget _buildFab() {
    return Container(
      width: 180.0,
      height: 52.0,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12.0),
        color: AppColor.buttonbackgroundcolor,
        boxShadow: [
          BoxShadow(
            color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.3),
            blurRadius: 8.0,
            offset: const Offset(0, 4.0),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12.0),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ReferralPassedFormScreen(),
              ),
            );
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add, color: Colors.white, size: 24.0),
              const SizedBox(width: 8.0),
              Text('Add Referral', style: AppTypography.button),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabList({
    required List<Referral> items,
    required bool isLoading,
    required String emptyTitle,
    required String emptyMsg,
    required Future<void> Function() onRefresh,
  }) {
    if (isLoading) {
      return _buildShimmerList();
    }

    if (items.isEmpty) {
      return _buildEmptyState(emptyTitle, emptyMsg);
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColor.buttonbackgroundcolor,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 80.0),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final referral = items[index];
          return ReferralCard(
            referral: referral,
            onAvatarTap: _showFullScreenImage,
            onUpdateStatus: () => _showStatusBottomSheet(referral),
          );
        },
      ),
    );
  }

  Widget _buildShimmerList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: 4,
      itemBuilder: (context, index) => Container(
        margin: const EdgeInsets.only(bottom: 16.0),
        height: 180.0,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.0),
        ),
        child: ShimmerWidget(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(16.0),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(String title, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.handshake_outlined, size: 80.0, color: AppColor.iconSecondary),
            const SizedBox(height: 16.0),
            Text(title, style: AppTypography.headingMedium, textAlign: TextAlign.center),
            const SizedBox(height: 8.0),
            Text(message, style: AppTypography.body.withColor(AppColor.textSecondary), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
