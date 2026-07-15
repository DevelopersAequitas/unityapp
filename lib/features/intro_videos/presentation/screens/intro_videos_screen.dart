import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/features/home/presentation/widgets/post_card/optimized_video_player.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class IntroVideosScreen extends StatefulWidget {
  const IntroVideosScreen({super.key});

  @override
  State<IntroVideosScreen> createState() => _IntroVideosScreenState();
}

class _IntroVideosScreenState extends State<IntroVideosScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _allVideos = [];
  List<dynamic> _filteredVideos = [];
  bool _isLoading = true;
  bool _isSearching = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchIntroVideos();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchIntroVideos() async {
    try {
      final response = await _apiService.get(ApiEndpoints.introVideos, requiresAuth: true);
      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        final List<dynamic> dataList = jsonResponse['data'] ?? [];
        
        final filteredList = dataList.where((item) =>
            item['intro_video_url'] != null &&
            item['intro_video_url'].toString().trim().isNotEmpty).toList();

        if (mounted) {
          setState(() {
            _allVideos = filteredList;
            _filteredVideos = filteredList;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _errorMessage = 'Failed to load videos (Status: ${response.statusCode})';
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'An error occurred while loading intro videos.';
          _isLoading = false;
        });
      }
    }
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase().trim();
    if (query.isEmpty) {
      setState(() {
        _filteredVideos = _allVideos;
      });
    } else {
      setState(() {
        _filteredVideos = _allVideos.where((item) {
          final name = (item['display_name'] ?? '').toString().toLowerCase();
          final email = (item['email'] ?? '').toString().toLowerCase();
          return name.contains(query) || email.contains(query);
        }).toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final s = scaleFor;

    return Scaffold(
      backgroundColor: AppColor.postpaidBg,
      appBar: AppBar(
        backgroundColor: AppColor.background,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppColor.textPrimary),
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search peers...',
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: AppColor.textSecondary),
                ),
                style: AppTypography.bodyLarge.copyWith(color: AppColor.textPrimary),
              )
            : Text(
                'Intro Videos',
                style: AppTypography.h3.copyWith(
                  color: AppColor.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchController.clear();
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
              ? Center(
                  child: Text(
                    _errorMessage,
                    style: AppTypography.bodyMedium.copyWith(color: AppColor.textSecondary),
                  ),
                )
              : _filteredVideos.isEmpty
                  ? Center(
                      child: Text(
                        'No intro videos found.',
                        style: AppTypography.bodyMedium.copyWith(color: AppColor.textSecondary),
                      ),
                    )
                  : _buildGridView(s),
    );
  }

  Widget _buildGridView(double Function(double) s) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(top: s(16), left: s(16), right: s(16)),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                const Icon(Icons.video_library_outlined, color: AppColor.primary, size: 22),
                SizedBox(width: s(8)),
                Text(
                  'Featured Peer Videos',
                  style: AppTypography.bodyLarge.copyWith(
                    color: AppColor.textHeading,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.all(s(16)),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: s(10),
              crossAxisSpacing: s(10),
              childAspectRatio: 0.65, // Taller aspect ratio to show designations, cities, and impact counts
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final item = _filteredVideos[index];
                final displayName = (item['display_name'] ?? '').toString();
                final photoUrl = (item['profile_photo_url'] ?? '').toString();
                final videoUrl = (item['intro_video_url'] ?? '').toString();
                final userId = (item['user_id'] ?? '').toString();

                return _PeerVideoTile(
                  displayName: displayName,
                  photoUrl: photoUrl,
                  videoUrl: videoUrl,
                  userId: userId,
                  scaleFor: s,
                  onPlayTap: () => _showVideoDialog(videoUrl, s),
                );
              },
              childCount: _filteredVideos.length,
            ),
          ),
        ),
      ],
    );
  }

  void _showVideoDialog(String videoUrl, double Function(double) s) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.all(s(16)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(s(16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              title: const Text(
                'Intro Video',
                style: TextStyle(color: Colors.white),
              ),
            ),
            Flexible(
              child: Padding(
                padding: EdgeInsets.only(bottom: s(16)),
                child: OptimizedVideoPlayer(
                  videoUrl: videoUrl,
                  autoPlay: true,
                  loop: false,
                  startMuted: false,
                  aspectRatio: 9 / 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeerVideoTile extends StatefulWidget {
  final String displayName;
  final String photoUrl;
  final String videoUrl;
  final String userId;
  final double Function(double) scaleFor;
  final VoidCallback onPlayTap;

  const _PeerVideoTile({
    required this.displayName,
    required this.photoUrl,
    required this.videoUrl,
    required this.userId,
    required this.scaleFor,
    required this.onPlayTap,
  });

  @override
  State<_PeerVideoTile> createState() => _PeerVideoTileState();
}

class _PeerVideoTileState extends State<_PeerVideoTile> {
  final ApiService _apiService = ApiService();
  String _businessName = '';
  String _city = '';
  bool _isLoadingDetails = true;

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    if (widget.userId.isEmpty) return;
    try {
      final response = await _apiService.get('/members/${widget.userId}', requiresAuth: true);
      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        final data = jsonResponse['data'] as Map<String, dynamic>?;
        if (data != null && mounted) {
          setState(() {
            _businessName = (data['company_name'] ?? data['designation'] ?? '').toString();
            final cityData = data['city'];
            _city = cityData is Map
                ? (cityData['name'] ?? '').toString()
                : (cityData ?? '').toString();
            _isLoadingDetails = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingDetails = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.scaleFor;

    return Container(
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: const Color(0xFFF1F5F9),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onPlayTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: s(6), vertical: s(8)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: s(50),
                      height: s(50),
                      decoration: BoxDecoration(
                        color: AppColor.postpaidIconBg,
                        shape: BoxShape.circle,
                        image: widget.photoUrl.isNotEmpty
                            ? DecorationImage(
                                image: NetworkImage(widget.photoUrl),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: widget.photoUrl.isEmpty
                          ? const Icon(Icons.person, color: AppColor.textSecondary, size: 24)
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: AppColor.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow,
                          color: Colors.white,
                          size: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: s(8)),
                Text(
                  widget.displayName,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColor.textHeading,
                    fontWeight: FontWeight.bold,
                    fontSize: s(10),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (!_isLoadingDetails) ...[
                  if (_businessName.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      _businessName,
                      style: AppTypography.caption.copyWith(
                        color: AppColor.textSecondary,
                        fontSize: s(8),
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (_city.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      _city,
                      style: AppTypography.caption.copyWith(
                        color: AppColor.textSecondary,
                        fontSize: s(8),
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ] else ...[
                  const SizedBox(height: 6),
                  SizedBox(
                    width: s(10),
                    height: s(10),
                    child: const CircularProgressIndicator(strokeWidth: 1.5),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
