import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/introduced_peers/data/datasources/introduced_peers_remote_data_source.dart';
import 'package:unity/features/introduced_peers/domain/entities/introduced_peer_entity.dart';
import 'package:unity/features/introduced_peers/presentation/widgets/introduced_peer_card.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shimmer_widget.dart';

/// Screen displayed when clicking "View All" in Member Profile's Community Builders section.
/// Shows only the invites / introduced peers of that specific member.
class MemberIntroducedPeersScreen extends StatefulWidget {
  final String memberId;
  final String memberName;
  final List<IntroducedPeerEntity>? initialPeers;

  const MemberIntroducedPeersScreen({
    super.key,
    required this.memberId,
    required this.memberName,
    this.initialPeers,
  });

  @override
  State<MemberIntroducedPeersScreen> createState() =>
      _MemberIntroducedPeersScreenState();
}

class _MemberIntroducedPeersScreenState
    extends State<MemberIntroducedPeersScreen> {
  final IntroducedPeersRemoteDataSource _dataSource =
      IntroducedPeersRemoteDataSourceImpl();
  final AuthStorage _authStorage = AuthStorage();
  final TextEditingController _searchController = TextEditingController();

  List<IntroducedPeerEntity> _peers = [];
  String _searchQuery = '';
  bool _isSearching = false;
  bool _isLoading = false;
  String? _errorMessage;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    if (widget.initialPeers != null && widget.initialPeers!.isNotEmpty) {
      _peers = List.from(widget.initialPeers!);
    }
    _loadCurrentUserId();
    _loadPeers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUserId() async {
    final id = await _authStorage.getUserId();
    if (mounted && id != null) {
      setState(() {
        _currentUserId = id.toString();
      });
    }
  }

  Future<void> _loadPeers() async {
    if (widget.memberId.isEmpty) return;
    if (_peers.isEmpty) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final res = await _dataSource.getMemberIntroducedPeers(widget.memberId);
      if (mounted) {
        setState(() {
          _peers = (res['peers'] as List<IntroducedPeerEntity>?) ?? [];
          _isLoading = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (_peers.isEmpty) {
            _errorMessage =
                'Failed to load community builders. Please try again.';
          }
        });
      }
    }
  }

  List<IntroducedPeerEntity> get _filteredPeers {
    if (_searchQuery.trim().isEmpty) {
      return _peers;
    }
    final q = _searchQuery.trim().toLowerCase();
    return _peers.where((p) {
      final nameMatch =
          p.displayName.toLowerCase().contains(q) ||
          p.fullName.toLowerCase().contains(q);
      final companyMatch = p.companyName.toLowerCase().contains(q);
      final designationMatch = p.designation.toLowerCase().contains(q);
      final cityMatch = (p.city ?? '').toLowerCase().contains(q);
      return nameMatch || companyMatch || designationMatch || cityMatch;
    }).toList();
  }

  void _navigateToProfile(String peerId) {
    final id = peerId.trim();
    if (id.isEmpty) return;
    if (_currentUserId != null && id == _currentUserId) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfileScreen()),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => MemberProfileScreen(memberId: id)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayName = widget.memberName.trim().isNotEmpty
        ? widget.memberName.trim()
        : 'Member';
    final filtered = _filteredPeers;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SharedAppBar(
        titleText: _isSearching ? null : 'Community Builders',
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (val) {
                  setState(() {
                    _searchQuery = val;
                  });
                },
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColor.textPrimary,
                  fontSize: 14.5,
                ),
                decoration: InputDecoration(
                  hintText: 'Search community builders...',
                  hintStyle: AppTypography.bodySmall.copyWith(
                    color: AppColor.textTertiary,
                    fontSize: 13.5,
                  ),
                  border: InputBorder.none,
                ),
              )
            : null,
        actions: [
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close : Iconsax.search_normal_1,
              size: 20.0,
              color: AppColor.textPrimary,
            ),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchController.clear();
                  _searchQuery = '';
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
          const SizedBox(width: 4.0),
        ],
      ),
      body: Column(
        children: [
          // Count & Subtitle Bar
          if (_peers.isNotEmpty && !_isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: Row(
                children: [
                  Text(
                    'Invited by $displayName',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColor.textSecondary,
                      fontWeight: FontWeight.w500,
                      fontSize: 11.5,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 2.0,
                    ),
                    decoration: BoxDecoration(
                      color: AppColor.primaryUltraLight,
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    child: Text(
                      '${filtered.length} ${filtered.length == 1 ? 'Peer' : 'Peers'}',
                      style: AppTypography.captionSmall.copyWith(
                        color: AppColor.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Content List
          Expanded(
            child: _isLoading && _peers.isEmpty
                ? const _LoadingView()
                : _errorMessage != null && _peers.isEmpty
                ? _ErrorView(message: _errorMessage!, onRetry: _loadPeers)
                : RefreshIndicator(
                    onRefresh: _loadPeers,
                    child: filtered.isEmpty
                        ? ListView(
                            children: [
                              const SizedBox(height: 70.0),
                              Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24.0),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(14.0),
                                        decoration: BoxDecoration(
                                          color: AppColor.backgroundSecondary
                                              .withValues(alpha: 0.6),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Iconsax.user_search,
                                          size: 32.0,
                                          color: AppColor.textTertiary,
                                        ),
                                      ),
                                      const SizedBox(height: 12.0),
                                      Text(
                                        _searchQuery.isNotEmpty
                                            ? 'No peers found matching "$_searchQuery"'
                                            : 'No community builders found.',
                                        textAlign: TextAlign.center,
                                        style: AppTypography.bodySmall.copyWith(
                                          color: AppColor.textSecondary,
                                          fontWeight: FontWeight.w500,
                                          fontSize: 13.0,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.only(
                              top: 2.0,
                              bottom: 24.0,
                            ),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final peer = filtered[index];
                              return IntroducedPeerCard(
                                peer: peer,
                                onTap: () => _navigateToProfile(peer.id),
                              );
                            },
                          ),
                  ),
          ),
        ],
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
      itemCount: 6,
      itemBuilder: (context, index) => const Padding(
        padding: EdgeInsets.only(bottom: 10.0),
        child: ShimmerContainer(
          width: double.infinity,
          height: 84.0,
          borderRadius: 14.0,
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
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.textSecondary,
              ),
            ),
            const SizedBox(height: 14.0),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
