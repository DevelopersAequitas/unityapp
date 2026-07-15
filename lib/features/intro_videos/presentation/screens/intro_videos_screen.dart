import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/features/home/presentation/widgets/post_card/optimized_video_player.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:video_player/video_player.dart';

class IntroVideosScreen extends StatefulWidget {
  const IntroVideosScreen({super.key});

  @override
  State<IntroVideosScreen> createState() => _IntroVideosScreenState();
}

class _IntroVideosScreenState extends State<IntroVideosScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> _allVideos = [];
  List<dynamic> _filteredVideos = [];
  List<String> _watchedVideos = [];
  bool _isLoading = true;
  bool _isUploadingVideo = false;
  String _errorMessage = '';
  String _selectedFilter = 'All Intros';

  @override
  void initState() {
    super.initState();
    _loadWatchedVideos();
    _fetchIntroVideos();
  }

  Future<void> _loadWatchedVideos() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _watchedVideos = prefs.getStringList('watched_intro_videos') ?? [];
    });
  }

  Future<void> _markVideoAsWatched(String videoId) async {
    if (!_watchedVideos.contains(videoId)) {
      final prefs = await SharedPreferences.getInstance();
      _watchedVideos.add(videoId);
      await prefs.setStringList('watched_intro_videos', _watchedVideos);
      setState(() {});
    }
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

  void _applyFilter(String filter) async {
    final currentUserId = await AuthStorage().getUserId();
    setState(() {
      _selectedFilter = filter;
      if (filter == 'All Intros') {
        _filteredVideos = _allVideos;
      } else if (filter == 'My Intro') {
        _filteredVideos = _allVideos.where((item) => item['user_id'].toString() == currentUserId).toList();
      } else if (filter == 'Watched Only') {
        _filteredVideos = _allVideos.where((item) => _watchedVideos.contains(item['id'].toString())).toList();
      } else if (filter == 'Unwatched Only') {
        _filteredVideos = _allVideos.where((item) => !_watchedVideos.contains(item['id'].toString())).toList();
      } else {
        _filteredVideos = _allVideos; 
      }
    });
  }

  Future<void> _uploadIntroVideo() async {
    final picker = ImagePicker();
    final XFile? file = await picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(seconds: 30),
    );

    if (file != null) {
      final File videoFile = File(file.path);
      final int sizeInBytes = await videoFile.length();
      final double sizeInMb = sizeInBytes / (1024 * 1024);
      if (sizeInMb > 50) {
        if (mounted) {
          AppSnackBar.showError(context, 'Video size must be less than 50MB');
        }
        return;
      }

      setState(() {
        _isUploadingVideo = true;
      });

      try {
        final profileService = ProfileService();
        final uploadResult = await profileService.uploadFile(videoFile);

        if (uploadResult['success'] == true && uploadResult['file_id'] != null) {
          final fileId = uploadResult['file_id'];
          final apiService = ApiService();
          final updateResponse = await apiService.patch(
            '/profile',
            body: {'intro_video_id': fileId},
            requiresAuth: true,
          );

          if (updateResponse.statusCode == 200 || updateResponse.statusCode == 201) {
            if (mounted) {
              AppSnackBar.showSuccess(context, 'Intro video updated successfully');
            }
            _fetchIntroVideos(); // Refresh list to show the new video
          } else {
            if (mounted) {
              AppSnackBar.showError(context, 'Failed to save intro video to profile');
            }
          }
        } else {
          if (mounted) {
            AppSnackBar.showError(context, uploadResult['message'] ?? 'Failed to upload video');
          }
        }
      } catch (e) {
        if (mounted) {
          AppSnackBar.showError(context, 'An error occurred during upload');
        }
      } finally {
        if (mounted) {
          setState(() {
            _isUploadingVideo = false;
          });
        }
      }
    }
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Select Filter',
                      style: AppTypography.h3.copyWith(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              _buildFilterOption('All Intros'),
              _buildFilterOption('My Intro'),
              _buildFilterOption('Watched Only'),
              _buildFilterOption('Unwatched Only'),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterOption(String title) {
    return ListTile(
      title: Text(
        title,
        style: AppTypography.bodyLarge.copyWith(
          fontWeight: _selectedFilter == title ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      onTap: () {
        _applyFilter(title);
        Navigator.pop(context);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final s = scaleFor;

    return Scaffold(
      backgroundColor: const Color(0xFFF3EDF7), // Similar to screenshot background
      appBar: AppBar(
        backgroundColor: const Color(0xFFF3EDF7),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: Text(
          'Video Intros',
          style: AppTypography.h3.copyWith(
            color: Colors.black,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: s(16), vertical: s(8)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _selectedFilter,
                  style: AppTypography.h3.copyWith(
                    color: Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: s(18),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _showFilterBottomSheet,
                  icon: const Icon(Icons.tune, size: 18),
                  label: const Text('Filter'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColor.primary,
                    side: const BorderSide(color: AppColor.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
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
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(s(16)),
          child: ElevatedButton.icon(
            onPressed: _isUploadingVideo ? null : _uploadIntroVideo,
            icon: _isUploadingVideo 
                ? const SizedBox(
                    width: 20, 
                    height: 20, 
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                  )
                : const Icon(Icons.video_camera_front, color: Colors.white),
            label: Text(
              _isUploadingVideo ? 'Uploading Video...' : 'Add Your Video Introduction',
              style: AppTypography.bodyLarge.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2C3278), // Dark blue from screenshot
              padding: EdgeInsets.symmetric(vertical: s(16)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGridView(double Function(double) s) {
    return GridView.builder(
      padding: EdgeInsets.symmetric(horizontal: s(16), vertical: s(8)),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: s(12),
        crossAxisSpacing: s(12),
        childAspectRatio: 0.75,
      ),
      itemCount: _filteredVideos.length,
      itemBuilder: (context, index) {
        final item = _filteredVideos[index];
        final displayName = (item['display_name'] ?? '').toString();
        final photoUrl = (item['profile_photo_url'] ?? '').toString();
        final videoUrl = (item['intro_video_url'] ?? '').toString();
        
        // Use thumbnail url if available from API
        String thumbnailUrl = (item['thumbnail_url'] ?? item['intro_video_thumbnail_url'] ?? '').toString();


        final userId = (item['user_id'] ?? '').toString();

        return _PeerVideoTile(
          displayName: displayName,
          photoUrl: photoUrl,
          thumbnailUrl: thumbnailUrl,
          videoUrl: videoUrl,
          userId: userId,
          scaleFor: s,
          onPlayTap: () {
            _markVideoAsWatched(item['id'].toString());
            _showVideoDialog(videoUrl, s);
          },
        );
      },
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

class _PeerVideoTile extends StatelessWidget {
  final String displayName;
  final String photoUrl;
  final String thumbnailUrl;
  final String videoUrl;
  final String userId;
  final double Function(double) scaleFor;
  final VoidCallback onPlayTap;

  const _PeerVideoTile({
    required this.displayName,
    required this.photoUrl,
    required this.thumbnailUrl,
    required this.videoUrl,
    required this.userId,
    required this.scaleFor,
    required this.onPlayTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = scaleFor;

    return GestureDetector(
      onTap: onPlayTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(12),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
          children: [
            if (thumbnailUrl.isNotEmpty)
              Image.network(
                thumbnailUrl,
                fit: BoxFit.cover,
              )
            else if (videoUrl.isNotEmpty)
              _VideoFrameThumbnail(videoUrl: videoUrl)
            else
              Container(color: Colors.black),
            
            // Dark gradient overlay at the bottom for text readability
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: s(60),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.7),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: s(8),
              bottom: s(8),
              right: s(8),
              child: Row(
                children: [
                  Container(
                    width: s(28),
                    height: s(28),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                      image: photoUrl.isNotEmpty
                          ? DecorationImage(
                              image: NetworkImage(photoUrl),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: photoUrl.isEmpty
                        ? Icon(Icons.person, color: Colors.grey[600], size: s(16))
                        : null,
                  ),
                  SizedBox(width: s(8)),
                  Expanded(
                    child: Text(
                      displayName.toUpperCase(),
                      style: AppTypography.bodySmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: s(11),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _VideoFrameThumbnail extends StatefulWidget {
  final String videoUrl;

  const _VideoFrameThumbnail({required this.videoUrl});

  @override
  State<_VideoFrameThumbnail> createState() => _VideoFrameThumbnailState();
}

class _VideoFrameThumbnailState extends State<_VideoFrameThumbnail> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
      ..initialize().then((_) async {
        // Seek to 1 second to capture a meaningful frame
        await _controller.seekTo(const Duration(seconds: 1));
        if (mounted) {
          setState(() {
            _isInitialized = true;
          });
        }
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white54),
      );
    }
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _controller.value.size.width,
          height: _controller.value.size.height,
          child: VideoPlayer(_controller),
        ),
      ),
    );
  }
}
