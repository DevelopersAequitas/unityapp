import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import '../bloc/p2p_meeting_bloc.dart';
import '../bloc/p2p_meeting_event.dart';
import '../bloc/p2p_meeting_state.dart';
import '../widgets/p2p_meeting_card.dart';
import 'peer_meeting_form_screen.dart';

class P2PMeetingsScreen extends StatefulWidget {
  const P2PMeetingsScreen({super.key});

  @override
  State<P2PMeetingsScreen> createState() => _P2PMeetingsScreenState();
}

class _P2PMeetingsScreenState extends State<P2PMeetingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _loadTab(_tabController.index);
      }
    });
    _loadTab(0);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _loadTab(int index, {bool isRefresh = false}) {
    final filter = index == 0 ? 'given' : 'received';
    context.read<P2PMeetingBloc>().add(
          FetchP2PMeetingsEvent(filter: filter, isRefresh: isRefresh),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('P2P Meetings'),
            Text('Manage your peer meetings', style: AppTypography.appBarSubtitle),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TabBar(
              controller: _tabController,
              indicatorColor: AppColor.buttonbackgroundcolor,
              indicatorWeight: 3,
              indicatorSize: TabBarIndicatorSize.label,
              labelColor: AppColor.buttonbackgroundcolor,
              unselectedLabelColor: AppColor.textSecondary,
              labelStyle: AppTypography.tabLabelSelected,
              unselectedLabelStyle: AppTypography.tabLabel.copyWith(fontWeight: FontWeight.w500),
              tabs: const [
                Tab(text: 'I Initiated'),
                Tab(text: 'Peer Initiated'),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const PeerMeetingFormScreen()),
          ).then((value) {
            if (value == true) {
              _loadTab(_tabController.index, isRefresh: true);
            }
          });
        },
        backgroundColor: AppColor.buttonbackgroundcolor,
        elevation: 4,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text('Add P2P Meeting', style: AppTypography.button),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMeetingsList(isInitiated: true),
          _buildMeetingsList(isInitiated: false),
        ],
      ),
    );
  }

  Widget _buildMeetingsList({required bool isInitiated}) {
    return BlocBuilder<P2PMeetingBloc, P2PMeetingState>(
      builder: (context, state) {
        final isLoading = isInitiated ? state.isInitiatedLoading : state.isPeerInitiatedLoading;
        final list = isInitiated ? state.initiatedMeetings : state.peerInitiatedMeetings;

        if (isLoading && list.isEmpty) {
          return _buildShimmerLoading();
        }

        if (state.error != null && list.isEmpty) {
          return _buildErrorState(state.error!, () => _loadTab(isInitiated ? 0 : 1));
        }

        final filtered = list.where((meeting) {
          final query = _searchController.text.toLowerCase().trim();
          if (query.isEmpty) return true;
          return meeting.displayName.toLowerCase().contains(query) ||
              meeting.meetingPlace.toLowerCase().contains(query) ||
              meeting.remarks.toLowerCase().contains(query);
        }).toList();

        return Column(
          children: [
            Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search by name or location...',
                  hintStyle: AppTypography.body.withColor(AppColor.textTertiary),
                  prefixIcon: Icon(Icons.search_rounded, color: AppColor.iconSecondary, size: 22),
                  suffixIcon: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _searchController,
                    builder: (context, value, child) {
                      return value.text.isNotEmpty
                          ? IconButton(
                              icon: Icon(Icons.clear, color: AppColor.iconSecondary, size: 20),
                              onPressed: () => setState(() => _searchController.clear()),
                            )
                          : const SizedBox.shrink();
                    },
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            Expanded(
              child: filtered.isEmpty && list.isNotEmpty
                  ? _buildEmptyState(title: 'No meetings found', message: 'Try adjusting your search', icon: Icons.search_off)
                  : filtered.isEmpty
                      ? RefreshIndicator(
                          onRefresh: () async => _loadTab(isInitiated ? 0 : 1, isRefresh: true),
                          child: ListView(
                            children: [
                              SizedBox(
                                height: MediaQuery.of(context).size.height * 0.5,
                                child: _buildEmptyState(
                                  title: isInitiated ? 'No Meetings Initiated Yet' : 'No Peer-Initiated Meetings',
                                  message: isInitiated ? 'Start a new P2P meeting with a peer' : 'Meetings initiated by others will appear here',
                                  icon: isInitiated ? Icons.people_outline : Icons.inbox_outlined,
                                ),
                              )
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () async => _loadTab(isInitiated ? 0 : 1, isRefresh: true),
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) => P2PMeetingCard(meeting: filtered[index], index: index),
                          ),
                        ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildShimmerLoading() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 3,
      itemBuilder: (context, index) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        height: 200,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
        child: ShimmerWidget(child: Container()),
      ),
    );
  }

  Widget _buildErrorState(String message, VoidCallback onRetry) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
          const SizedBox(height: 16),
          Text(message, style: TextStyle(color: AppColor.textSecondary), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.buttonbackgroundcolor,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Retry', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({required String title, required String message, required IconData icon}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(shape: BoxShape.circle, color: AppColor.primaryUltraLight),
            child: Icon(icon, size: 64, color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 24),
          Text(title, style: AppTypography.headingMedium),
          const SizedBox(height: 8),
          Text(message, style: AppTypography.body.withColor(AppColor.textSecondary), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
