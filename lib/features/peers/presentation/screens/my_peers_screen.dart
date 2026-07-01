import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/peers/presentation/screens/peers_list_screen.dart';
import 'package:unity/features/peers/presentation/widgets/peers_app_bar.dart';
import 'package:unity/features/peers/presentation/widgets/peers_header_widgets.dart';
import 'package:unity/features/peers/presentation/widgets/peers_list_widgets.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shimmer/peer_list_shimmer.dart';

enum PeersViewType { discover, connections, requests }

/// Root screen for the "My Peers" tab.
///
/// This widget acts as a thin coordinator:
///   - Owns scroll / search / navigation state
///   - Delegates UI rendering to extracted widget files:
///       [PeersAppBar]        → app_bar + search-in-bar
///       [PeersStatsRow]      → Near Me / Connections / Matches / Requests
///       [PeersSectionHeader] → "SUGGESTED FOR YOU" header
///       [PeersListBody]      → sliver list of [PeerListTile]
class MyPeersScreen extends StatefulWidget {
  final bool isNestedTab;
  final bool openRequests;
  final bool openConnections;

  /// Injected by [MainLayoutScreen]. When it fires `true`, the Connections
  /// list opens automatically.
  final ValueNotifier<bool>? openConnectionsNotifier;

  const MyPeersScreen({
    super.key,
    this.isNestedTab = false,
    this.openRequests = false,
    this.openConnections = false,
    this.openConnectionsNotifier,
  });

  @override
  State<MyPeersScreen> createState() => _MyPeersScreenState();
}

class _MyPeersScreenState extends State<MyPeersScreen> {
  // ── controllers
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // ── search state
  bool _isSearching = false;
  bool _isSearchingUI = false;
  String _lastSearchQuery = '';
  Timer? _searchDebounce;

  // ── navigation guards (prevent double-push)
  bool _isShowingConnections = false;
  bool _isShowingRequests = false;
  bool _hasOpenedInitialConnections = false;
  bool _hasOpenedInitialRequests = false;

  // ─────────────────────────────────────────
  // Lifecycle
  // ─────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    widget.openConnectionsNotifier?.addListener(_onOpenConnectionsNotifier);

    // Auto-load peers data if state is initial or error state (e.g. from app launch)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final peersBloc = context.read<PeersBloc>();
        if (peersBloc.state is PeersInitial || peersBloc.state is PeersError) {
          peersBloc.add(const LoadPeersData(forceRefresh: true));
        }
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    widget.openConnectionsNotifier?.removeListener(_onOpenConnectionsNotifier);
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────
  // Listeners
  // ─────────────────────────────────────────

  void _onOpenConnectionsNotifier() {
    if (widget.openConnectionsNotifier?.value == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final state = context.read<PeersBloc>().state;
        if (state is PeersLoaded) _navigateToConnections(context, state);
      });
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final max = _scrollController.position.maxScrollExtent;
    if (_scrollController.offset >= max - 50) {
      context.read<PeersBloc>().add(LoadMoreDiscoverPeers());
    }
  }

  // ─────────────────────────────────────────
  // Search handlers (called by PeersAppBar)
  // ─────────────────────────────────────────

  void _onSearchOpen() {
    setState(() => _isSearching = true);
  }

  void _onSearchClose() {
    setState(() {
      _isSearching = false;
      _isSearchingUI = false;
      _lastSearchQuery = '';
      _searchController.clear();
    });
    context.read<PeersBloc>().add(const SearchPeers(''));
  }

  void _onSearchChanged(String value) {
    final query = value.trim();
    if (query == _lastSearchQuery) return;

    _searchDebounce?.cancel();

    if (query.isEmpty) {
      _lastSearchQuery = '';
      setState(() => _isSearchingUI = false);
      context.read<PeersBloc>().add(const SearchPeers(''));
      return;
    }

    if (!_isSearchingUI) setState(() => _isSearchingUI = true);

    _searchDebounce = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      _lastSearchQuery = query;
      context.read<PeersBloc>().add(SearchPeers(query));
      setState(() => _isSearchingUI = false);
    });
  }

  // ─────────────────────────────────────────
  // Navigation helpers
  // ─────────────────────────────────────────

  Future<void> _navigateToRequests(
    BuildContext context,
    PeersLoaded state,
  ) async {
    if (_isShowingRequests) return;
    _isShowingRequests = true;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => BlocProvider.value(
          value: context.read<PeersBloc>(),
          child: PeersListScreen(
            title: 'Incoming Requests',
            items: state.incomingRequests,
          ),
        ),
      ),
    );
    _isShowingRequests = false;
  }

  Future<void> _navigateToConnections(
    BuildContext context,
    PeersLoaded state,
  ) async {
    if (_isShowingConnections) return;
    _isShowingConnections = true;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => BlocProvider.value(
          value: context.read<PeersBloc>(),
          child: PeersListScreen(
            title: 'My Connections',
            items: state.connections,
          ),
        ),
      ),
    );
    _isShowingConnections = false;
  }

  // ─────────────────────────────────────────
  // Resolve currentUserId safely
  // ─────────────────────────────────────────

  String? _currentUserId(PeersLoaded state) {
    if (state.currentUserId != null && state.currentUserId!.isNotEmpty) {
      return state.currentUserId;
    }
    final ps = context.read<ProfileBloc>().state;
    if (ps is ProfileSuccess) return ps.profile.id;
    return null;
  }

  // ─────────────────────────────────────────
  // Build
  // ─────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSearching,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isSearching) _onSearchClose();
      },
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFDDE4FF), Color(0xFFFFF1F1)],
          ),
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: PeersAppBar(
            isSearching: _isSearching,
            searchController: _searchController,
            onSearchOpen: _onSearchOpen,
            onSearchClose: _onSearchClose,
            onSearchChanged: _onSearchChanged,
          ),
          body: SafeArea(
            top: false,
            child: BlocConsumer<PeersBloc, PeersState>(
              listener: _blocListener,
              builder: _blocBuilder,
            ),
          ),
        ),
      ),
    );
  }

  void _blocListener(BuildContext context, PeersState state) {
    if (state is PeersLoaded) {
      if (widget.openRequests && !_hasOpenedInitialRequests) {
        _hasOpenedInitialRequests = true;
        _navigateToRequests(context, state);
      } else if (widget.openConnections && !_hasOpenedInitialConnections) {
        _hasOpenedInitialConnections = true;
        _navigateToConnections(context, state);
      }
    }
  }

  Widget _blocBuilder(BuildContext context, PeersState state) {
    if (state is PeersLoading) {
      return const SingleChildScrollView(
        child: Column(
          children: [SizedBox(height: 16), PeerListShimmer(itemCount: 6)],
        ),
      );
    }
    if (state is PeersError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 64, color: AppColor.textSecondary),
              const SizedBox(height: 16),
              Text(
                'Failed to load peers: ${state.message}',
                style: AppTypography.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  context.read<PeersBloc>().add(const LoadPeersData(forceRefresh: true));
                },
                icon: const Icon(Icons.refresh, color: Colors.white),
                label: const Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (state is PeersLoaded) {
      return _buildLoaded(context, state);
    }
    return const SizedBox.shrink();
  }

  Widget _buildLoaded(BuildContext context, PeersLoaded state) {
    final query = _searchController.text.trim();

    return RefreshIndicator(
      color: AppColor.primary,
      onRefresh: () async {
        context.read<PeersBloc>().add(const LoadPeersData(forceRefresh: true));
      },
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          // Stats row: Near Me / Connections / Matches / Requests
          SliverToBoxAdapter(child: PeersStatsRow(state: state)),

          // Section header: "SUGGESTED FOR YOU"
          const SliverToBoxAdapter(child: PeersSectionHeader()),

          // Peer list (discover or search results)
          PeersListBody(
            state: state,
            searchQuery: query,
            isSearchingUI: _isSearchingUI,
            currentUserId: _currentUserId(state),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }
}
