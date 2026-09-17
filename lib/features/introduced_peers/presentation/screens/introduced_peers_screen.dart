import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/introduced_peers/presentation/bloc/introduced_peers_bloc.dart';
import 'package:unity/features/introduced_peers/presentation/bloc/introduced_peers_event.dart';
import 'package:unity/features/introduced_peers/presentation/bloc/introduced_peers_state.dart';
import 'package:unity/features/introduced_peers/presentation/widgets/introduced_peer_card.dart';
import 'package:unity/features/introduced_peers/presentation/widgets/top_introducer_card.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/screen/my_network_screen.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shimmer_widget.dart';

class IntroducedPeersScreen extends StatefulWidget {
  final int initialIndex;

  const IntroducedPeersScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<IntroducedPeersScreen> createState() => _IntroducedPeersScreenState();
}

class _IntroducedPeersScreenState extends State<IntroducedPeersScreen> {
  String? _currentUserId;
  final AuthStorage _authStorage = AuthStorage();

  @override
  void initState() {
    super.initState();
    _loadCurrentUserId();
  }

  Future<void> _loadCurrentUserId() async {
    final id = await _authStorage.getUserId();
    if (mounted && id != null) {
      setState(() {
        _currentUserId = id.toString();
      });
    }
  }

  void _navigateToProfile(String memberId) {
    final id = memberId.trim();
    if (id.isEmpty) return;
    if (_currentUserId != null && id == _currentUserId) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfileScreen()),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MemberProfileScreen(memberId: id),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialIndex,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: SharedAppBar(
          title: Text(
            'Introduced Peers',
            style: AppTypography.headingMedium.copyWith(
              color: AppColor.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          bottom: TabBar(
            labelColor: AppColor.primary,
            unselectedLabelColor: AppColor.textSecondary,
            indicatorColor: AppColor.primary,
            labelStyle: AppTypography.tabLabelSelected,
            unselectedLabelStyle: AppTypography.tabLabel,
          tabs: const [
            Tab(text: 'Top Community Builders'),
            Tab(text: 'My Invites'),
          ],
        ),
      ),
      body: BlocConsumer<IntroducedPeersBloc, IntroducedPeersState>(
        listener: (context, state) {
          if (state.submissionStatus == SubmissionStatus.success &&
              state.submissionSuccessMessage != null) {
            AppSnackBar.showSuccess(
              context,
              state.submissionSuccessMessage!,
            );
            context
                .read<IntroducedPeersBloc>()
                .add(const ResetSubmissionStateEvent());
          } else if (state.submissionStatus == SubmissionStatus.failure &&
              state.submissionError != null) {
            AppSnackBar.showError(
              context,
              state.submissionError!,
            );
            context
                .read<IntroducedPeersBloc>()
                .add(const ResetSubmissionStateEvent());
          }
        },
        builder: (context, state) {
          if (state.status == IntroducedPeersStatus.loading &&
              state.introducedPeers.isEmpty) {
            return const _LoadingView();
          }

          if (state.status == IntroducedPeersStatus.failure &&
              state.introducedPeers.isEmpty) {
            return _ErrorView(
              message: state.errorMessage ?? 'Failed to load data',
              onRetry: () => context.read<IntroducedPeersBloc>().add(
                    const FetchIntroducedPeersData(forceRefresh: true),
                  ),
            );
          }

          return TabBarView(
            children: [
              _TopLeaderboardTab(
                state: state,
                onMemberTap: _navigateToProfile,
              ),
              _MyIntroducedTab(
                state: state,
                onMemberTap: _navigateToProfile,
              ),
            ],
          );
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MyNetworkScreen()),
        ),
        backgroundColor: AppColor.primary,
        icon: const Icon(Icons.person_add_rounded, color: Colors.white),
        label: Text(
          'Invite More',
          style: AppTypography.button.copyWith(color: Colors.white),
        ),
      ),
      ),
    );
  }
}

class _MyIntroducedTab extends StatelessWidget {
  final IntroducedPeersState state;
  final ValueChanged<String> onMemberTap;

  const _MyIntroducedTab({
    required this.state,
    required this.onMemberTap,
  });

  @override
  Widget build(BuildContext context) {
    final list = state.filteredIntroducedPeers;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 8.0),
          child: TextField(
            onChanged: (val) {
              context.read<IntroducedPeersBloc>().add(
                    SearchIntroducedPeersEvent(query: val),
                  );
            },
            decoration: InputDecoration(
              hintText: 'Search introduced peers...',
              prefixIcon: const Icon(Icons.search, size: 20.0),
              filled: true,
              fillColor: AppColor.backgroundLight,
              contentPadding: const EdgeInsets.symmetric(vertical: 10.0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.0),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              context.read<IntroducedPeersBloc>().add(
                    const FetchIntroducedPeersData(forceRefresh: true),
                  );
            },
            child: list.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 60.0),
                      Center(
                        child: Text(
                          state.searchQuery.isNotEmpty
                              ? 'No peers found matching "${state.searchQuery}"'
                              : 'You have not introduced any peers yet.',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColor.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80.0),
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      final item = list[index];
                      return IntroducedPeerCard(
                        peer: item,
                        onTap: () => onMemberTap(item.id),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _TopLeaderboardTab extends StatelessWidget {
  final IntroducedPeersState state;
  final ValueChanged<String> onMemberTap;

  const _TopLeaderboardTab({
    required this.state,
    required this.onMemberTap,
  });

  @override
  Widget build(BuildContext context) {
    final list = state.topIntroducers;

    return RefreshIndicator(
      onRefresh: () async {
        context.read<IntroducedPeersBloc>().add(
              const FetchIntroducedPeersData(forceRefresh: true),
            );
      },
      child: list.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 60.0),
                Center(
                  child: Text(
                    'No top influencers available.',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColor.textSecondary,
                    ),
                  ),
                ),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.only(top: 8.0, bottom: 80.0),
              itemCount: list.length,
              itemBuilder: (context, index) {
                final item = list[index];
                return TopIntroducerCard(
                  item: item,
                  onTap: () => onMemberTap(item.id),
                );
              },
            ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: 5,
      itemBuilder: (context, index) => const Padding(
        padding: EdgeInsets.only(bottom: 12.0),
        child: ShimmerContainer(
          width: double.infinity,
          height: 80.0,
          borderRadius: 12.0,
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColor.textSecondary,
              ),
            ),
            const SizedBox(height: 16.0),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
