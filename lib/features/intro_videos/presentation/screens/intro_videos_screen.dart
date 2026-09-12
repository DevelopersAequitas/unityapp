import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/video_cache_service.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/features/home/presentation/widgets/post_card/optimized_video_player.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:video_player/video_player.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/widgets/upload_progress_overlay.dart';

class IntroVideosScreen extends StatefulWidget {
  const IntroVideosScreen({super.key});

  @override
  State<IntroVideosScreen> createState() => _IntroVideosScreenState();
}

class _IntroVideosScreenState extends State<IntroVideosScreen> {
  final ApiService _apiService = ApiService();
  static List<dynamic>? _memoryCachedVideos;
  static DateTime? _lastFetchTime;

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
    _initAndLoadCachedVideos();
  }

  Future<void> _initAndLoadCachedVideos() async {
    // 1. If in-memory cache exists, render IMMEDIATELY (0ms load time)
    if (_memoryCachedVideos != null && _memoryCachedVideos!.isNotEmpty) {
      if (mounted) {
        setState(() {
          _allVideos = List<dynamic>.from(_memoryCachedVideos!);
          _isLoading = false;
          _errorMessage = '';
        });
        _applyFilter(_selectedFilter);
      }

      // Check if cache is older than 5 minutes; if so, refresh in background
      final isStale =
          _lastFetchTime == null ||
          DateTime.now().difference(_lastFetchTime!) >
              const Duration(minutes: 5);
      if (isStale) {
        _fetchIntroVideos(isBackgroundRefresh: true);
      }
      return;
    }

    // 2. Check persistent disk cache from SharedPreferences
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJsonStr = prefs.getString('cached_intro_videos_list_v1');
      if (cachedJsonStr != null && cachedJsonStr.isNotEmpty) {
        final List<dynamic> decoded = json.decode(cachedJsonStr);
        if (decoded.isNotEmpty) {
          _memoryCachedVideos = decoded;
          if (mounted) {
            setState(() {
              _allVideos = List<dynamic>.from(decoded);
              _isLoading = false;
              _errorMessage = '';
            });
            _applyFilter(_selectedFilter);
          }
          // Refresh in background
          _fetchIntroVideos(isBackgroundRefresh: true);
          return;
        }
      }
    } catch (_) {}

    // 3. No cache available at all -> fetch with loading spinner
    _fetchIntroVideos(isBackgroundRefresh: false);
  }

  Future<void> _loadWatchedVideos() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _watchedVideos = prefs.getStringList('watched_intro_videos') ?? [];
      });
    }
  }

  Future<void> _markVideoAsWatched(String videoId) async {
    if (!_watchedVideos.contains(videoId)) {
      final prefs = await SharedPreferences.getInstance();
      _watchedVideos.add(videoId);
      await prefs.setStringList('watched_intro_videos', _watchedVideos);
      if (mounted) setState(() {});
    }
  }

  String _extractVideoUrl(dynamic item) {
    if (item is! Map) return '';

    // Check if local file exists on disk first (e.g. freshly uploaded on this device)
    if (item['local_file_path'] != null &&
        File(item['local_file_path'].toString()).existsSync()) {
      return item['local_file_path'].toString();
    }
    if (item['local_path'] != null &&
        File(item['local_path'].toString()).existsSync()) {
      return item['local_path'].toString();
    }

    dynamic url;

    if (item['intro_video'] is Map) {
      url = item['intro_video']['url'] ??
          item['intro_video']['path'] ??
          item['intro_video']['id'];
    } else if (item['intro_video'] is String) {
      url = item['intro_video'];
    }

    url ??= item['intro_video_url'] ??
        item['profile_video_url'] ??
        item['video_url'] ??
        item['url'] ??
        item['media_url'] ??
        item['intro_video_id'] ??
        item['profile_video_id'];

    if (url == null && item['user'] is Map) {
      final user = item['user'];
      if (user['intro_video'] is Map) {
        url = user['intro_video']['url'] ??
            user['intro_video']['path'] ??
            user['intro_video']['id'];
      } else if (user['intro_video'] is String) {
        url = user['intro_video'];
      }
      url ??= user['intro_video_url'] ??
          user['profile_video_url'] ??
          user['video_url'] ??
          user['intro_video_id'] ??
          user['profile_video_id'];
    }

    if (url == null && item['media'] is List) {
      for (final m in item['media']) {
        if (m is Map) {
          final type =
              (m['type'] ?? m['media_type'] ?? '').toString().toLowerCase();
          final mUrl = (m['url'] ?? m['path'] ?? m['id'] ?? '').toString();
          if (type.contains('video') ||
              mUrl.endsWith('.mp4') ||
              mUrl.endsWith('.mov')) {
            url = mUrl;
            break;
          }
        }
      }
    }

    final rawStr = (url ?? '').toString().trim();
    if (rawStr.isEmpty) return '';
    return MediaUrlUtils.resolveMediaUrl(rawStr);
  }

  String _extractUserId(dynamic item) {
    if (item is! Map) return '';
    final userId =
        item['user_id'] ??
        item['userId'] ??
        item['id'] ??
        (item['user'] is Map
            ? item['user']['id'] ?? item['user']['user_id']
            : null);
    return (userId ?? '').toString().trim();
  }

  String _extractDisplayName(dynamic item) {
    if (item is! Map) return '';
    final name =
        item['display_name'] ??
        item['name'] ??
        item['full_name'] ??
        item['username'] ??
        (item['user'] is Map
            ? item['user']['display_name'] ?? item['user']['name']
            : null);
    return (name ?? '').toString().trim();
  }

  String _extractPhotoUrl(dynamic item) {
    if (item is! Map) return '';
    final photo =
        item['profile_photo_url'] ??
        item['avatar_url'] ??
        item['avatar'] ??
        item['photo_url'] ??
        (item['user'] is Map
            ? item['user']['profile_photo_url'] ?? item['user']['avatar_url']
            : null);
    final rawStr = (photo ?? '').toString().trim();
    if (rawStr.isEmpty) return '';
    return MediaUrlUtils.resolveMediaUrl(rawStr);
  }

  Future<void> _fetchIntroVideos({bool isBackgroundRefresh = false}) async {
    if (!isBackgroundRefresh && _allVideos.isEmpty) {
      if (mounted) setState(() => _isLoading = true);
    }

    try {
      List<dynamic> combinedVideos = [];
      final currentUserId = ((await AuthStorage().getUserId()) ?? '').trim();

      // 1. Fetch community intro videos from /intro-videos endpoint
      try {
        final response = await _apiService.get(
          ApiEndpoints.introVideos,
          requiresAuth: true,
        );
        debugPrint('DEBUG [/intro-videos] RAW RESPONSE: ${response.body}');
        if (response.statusCode == 200) {
          final Map<String, dynamic> jsonResponse = json.decode(response.body);
          final dynamic rawData =
              jsonResponse['data'] ??
              jsonResponse['items'] ??
              jsonResponse['videos'];
          final List<dynamic> dataList = rawData is List
              ? rawData
              : (jsonResponse['data'] is List ? jsonResponse['data'] : []);
          combinedVideos = dataList
              .where((item) => _extractVideoUrl(item).isNotEmpty)
              .toList();
        }
      } catch (e) {
        debugPrint('Error fetching /intro-videos: $e');
      }

      // 2. Fetch current user profile to ensure own intro video is present
      try {
        final profileRes = await _apiService.get(
          '/profile',
          requiresAuth: true,
        );
        if (profileRes.statusCode == 200) {
          final Map<String, dynamic> profileMap = json.decode(profileRes.body);
          final profileData = (profileMap['data'] is Map)
              ? profileMap['data'] as Map<String, dynamic>
              : profileMap;

          final videoUrl = _extractVideoUrl(profileData);
          if (videoUrl.isNotEmpty) {
            final uid = _extractUserId(profileData).isNotEmpty
                ? _extractUserId(profileData)
                : currentUserId;
            if (uid.isNotEmpty) {
              combinedVideos.removeWhere((item) => _extractUserId(item) == uid);
              combinedVideos.insert(0, profileData);
            }
          }
        }
      } catch (e) {
        debugPrint('Error fetching /profile in _fetchIntroVideos: $e');
      }

      // 3. SharedPreferences override: Latest newly recorded/uploaded video ALWAYS replaces old video!
      try {
        final prefs = await SharedPreferences.getInstance();
        final localVideoId = prefs.getString('my_saved_intro_video_id');
        final localVideoUrl = prefs.getString('my_saved_intro_video_url');
        final localFilePath = prefs.getString('my_saved_intro_video_local_path');

        String effectiveUrl = localVideoUrl ?? '';
        if (localFilePath != null &&
            localFilePath.isNotEmpty &&
            File(localFilePath).existsSync()) {
          effectiveUrl = localFilePath;
        }

        if (effectiveUrl.isNotEmpty && currentUserId.isNotEmpty) {
          final userItemIndex = combinedVideos.indexWhere(
            (item) => _extractUserId(item) == currentUserId,
          );

          final existingItem = userItemIndex != -1
              ? combinedVideos[userItemIndex]
              : null;
          final displayName = existingItem != null
              ? _extractDisplayName(existingItem)
              : 'My Intro';
          final photoUrl = existingItem != null
              ? _extractPhotoUrl(existingItem)
              : '';

          final newMyVideoItem = {
            'id': localVideoId ?? 'my_intro',
            'user_id': currentUserId,
            'intro_video_url': effectiveUrl,
            if (localFilePath != null && File(localFilePath).existsSync())
              'local_file_path': localFilePath,
            'display_name': displayName.isNotEmpty ? displayName : 'My Intro',
            'profile_photo_url': photoUrl,
          };

          if (userItemIndex != -1) {
            combinedVideos[userItemIndex] = newMyVideoItem;
          } else {
            combinedVideos.insert(0, newMyVideoItem);
          }
        }
      } catch (_) {}

      // Cache videos to in-memory and persistent disk
      if (combinedVideos.isNotEmpty) {
        _memoryCachedVideos = combinedVideos;
        _lastFetchTime = DateTime.now();
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(
            'cached_intro_videos_list_v1',
            json.encode(combinedVideos),
          );
        } catch (_) {}
      }

      if (mounted) {
        setState(() {
          _allVideos = combinedVideos;
          _isLoading = false;
          _errorMessage = '';
        });
        _applyFilter(_selectedFilter);
      }
    } catch (e) {
      if (mounted && _allVideos.isEmpty) {
        setState(() {
          _errorMessage = 'An error occurred while loading intro videos.';
          _isLoading = false;
        });
      }
    }
  }

  void _applyFilter(String filter) async {
    final currentUserId = await AuthStorage().getUserId();
    if (!mounted) return;
    setState(() {
      _selectedFilter = filter;
      if (filter == 'My Intro') {
        _filteredVideos = _allVideos
            .where(
              (item) => _extractUserId(item) == (currentUserId ?? '').trim(),
            )
            .toList();
      } else {
        _filteredVideos = _allVideos;
      }
    });
  }

  Future<void> _uploadIntroVideo() async {
    if (mounted) {
      AppSnackBar.showInfo(
        context,
        'Opening camera for 30-second max intro video',
      );
    }
    _pickVideo(ImageSource.camera);
  }

  void _showVideoSourceSheet() {
    _pickVideo(ImageSource.camera);
  }

  Future<void> _pickVideo(ImageSource source) async {
    final picker = ImagePicker();
    final XFile? file = await picker.pickVideo(
      source: source,
      maxDuration: const Duration(seconds: 30),
    );

    if (file != null) {
      final File videoFile = File(file.path);
      final int sizeInBytes = await videoFile.length();
      final double sizeInMb = sizeInBytes / (1024 * 1024);

      if (mounted) {
        _showPreUploadPreviewDialog(videoFile, sizeInMb);
      }
    }
  }

  void _showPreUploadPreviewDialog(File videoFile, double sizeInMb) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Preview Intro Video',
                        style: AppTypography.h3.copyWith(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${sizeInMb.toStringAsFixed(1)} MB • Max 30s',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 380),
                  child: _LocalVideoPreviewPlayer(videoFile: videoFile),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          _showVideoSourceSheet();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('Retake'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          _executeUploadVideo(videoFile);
                        },
                        icon: const Icon(
                          Icons.cloud_upload_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        label: const Text(
                          'Upload Video',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2C3278),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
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

  Future<void> _executeUploadVideo(File videoFile) async {
    setState(() {
      _isUploadingVideo = true;
    });

    final progressNotifier = UploadProgressNotifier();
    progressNotifier.start(statusText: 'Uploading intro video...');

    bool dialogShown = false;
    if (mounted) {
      dialogShown = true;
      UploadProgressDialog.show(
        context,
        progressNotifier: progressNotifier,
        title: 'Uploading Intro Video',
      );
    }

    try {
      final profileService = ProfileService();
      final uploadResult = await profileService.uploadFile(
        videoFile,
        onProgress: (sent, total) {
          progressNotifier.updateProgress(
            sent,
            total,
            statusText: 'Uploading intro video...',
          );
        },
      );

      if (uploadResult['success'] == true && uploadResult['file_id'] != null) {
        final fileId = uploadResult['file_id'];
        final fileUrl = uploadResult['file_url'];

        final resolvedVideoUrl = MediaUrlUtils.resolveMediaUrl(
          (fileUrl ?? fileId).toString(),
        );

        // Store video reference locally in SharedPreferences so video is never lost
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('my_saved_intro_video_id', fileId.toString());
          await prefs.setString('my_saved_intro_video_local_path', videoFile.path);
          if (resolvedVideoUrl.isNotEmpty) {
            await prefs.setString('my_saved_intro_video_url', resolvedVideoUrl);
          }
        } catch (_) {}

        // Cache the local video file in VideoCacheService under resolvedVideoUrl immediately
        if (resolvedVideoUrl.isNotEmpty && await videoFile.exists()) {
          try {
            await VideoCacheService.instance.cacheLocalFile(resolvedVideoUrl, videoFile);
          } catch (_) {}
        }

        final updatePayload = <String, dynamic>{
          'intro_video_id': fileId,
          if (resolvedVideoUrl.startsWith('http'))
            'intro_video_url': resolvedVideoUrl,
        };

        final apiService = ApiService();
        var updateResponse = await apiService.patch(
          '/profile',
          body: updatePayload,
          requiresAuth: true,
        );

        if (updateResponse.statusCode != 200 &&
            updateResponse.statusCode != 201) {
          updateResponse = await apiService.put(
            '/profile',
            body: updatePayload,
            requiresAuth: true,
          );
        }

        if (updateResponse.statusCode == 200 ||
            updateResponse.statusCode == 201) {
          if (mounted) {
            AppSnackBar.showSuccess(
              context,
              'Intro video updated successfully',
            );
          }
          await _fetchIntroVideos();
        } else {
          String errorMsg = 'Failed to save intro video to profile';
          try {
            final errorData = json.decode(updateResponse.body);
            if (errorData is Map) {
              errorMsg =
                  errorData['message'] ??
                  errorData['error'] ??
                  errorData['errors']?.toString() ??
                  errorMsg;
            }
          } catch (_) {}

          if (mounted) {
            AppSnackBar.showError(context, errorMsg);
          }
          await _fetchIntroVideos();
        }
      } else {
        if (mounted) {
          AppSnackBar.showError(
            context,
            uploadResult['message'] ?? 'Failed to upload video',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Error uploading video: $e');
      }
    } finally {
      if (dialogShown && mounted) {
        UploadProgressDialog.hide(context);
      }
      if (mounted) {
        setState(() {
          _isUploadingVideo = false;
        });
      }
      progressNotifier.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final s = scaleFor;

    return Container(
      decoration: BoxDecoration(gradient: AppColor.screenGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: SharedAppBar(
          titleText: 'Intro Videos',
          canShowBack: true,
          isTransparent: true,
          useRoundedCorners: false,
        ),
        body: Column(
          children: [
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage.isNotEmpty
                  ? Center(
                      child: Text(
                        _errorMessage,
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColor.textSecondary,
                        ),
                      ),
                    )
                  : _filteredVideos.isEmpty
                  ? Center(
                      child: Text(
                        'No intro videos found.',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColor.textSecondary,
                        ),
                      ),
                    )
                  : _buildGridView(s),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(s(16)),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isUploadingVideo ? null : _uploadIntroVideo,
                icon: _isUploadingVideo
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.videocam_rounded, color: Colors.white),
                label: Text(
                  _isUploadingVideo
                      ? 'Uploading Video...'
                      : 'Record 30-Sec Intro Video',
                  style: AppTypography.bodyLarge.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.buttonbackgroundcolor,
                  padding: EdgeInsets.symmetric(vertical: s(14)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGridView(double Function(double) s) {
    return RefreshIndicator(
      onRefresh: () => _fetchIntroVideos(isBackgroundRefresh: false),
      color: AppColor.buttonbackgroundcolor,
      child: GridView.builder(
        padding: EdgeInsets.symmetric(horizontal: s(16), vertical: s(8)),
        physics: const AlwaysScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: s(12),
          crossAxisSpacing: s(12),
          childAspectRatio: 0.75,
        ),
        itemCount: _filteredVideos.length,
        itemBuilder: (context, index) {
          final item = _filteredVideos[index];
          final displayName = _extractDisplayName(item);
          final photoUrl = _extractPhotoUrl(item);
          final videoUrl = _extractVideoUrl(item);

          // Use thumbnail url if available from API
          String thumbnailUrl =
              (item['thumbnail_url'] ??
                      item['intro_video_thumbnail_url'] ??
                      item['cover_url'] ??
                      '')
                  .toString();
          final userId = _extractUserId(item);

          return _PeerVideoTile(
            displayName: displayName,
            photoUrl: photoUrl,
            thumbnailUrl: thumbnailUrl,
            videoUrl: videoUrl,
            userId: userId,
            scaleFor: s,
            onPlayTap: () {
              _markVideoAsWatched(
                (item['id'] ?? item['_id'] ?? userId).toString(),
              );
              _showVideoDialog(videoUrl, userId, displayName, photoUrl, s);
            },
          );
        },
      ),
    );
  }

  void _showVideoDialog(
    String videoUrl,
    String userId,
    String displayName,
    String photoUrl,
    double Function(double) s,
  ) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.all(s(16)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(s(16)),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.82,
            maxWidth: 400,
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
                title: GestureDetector(
                  onTap: userId.isNotEmpty
                      ? () {
                          Navigator.pop(context); // Close the dialog
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  MemberProfileScreen(memberId: userId),
                            ),
                          );
                        }
                      : null,
                  child: Row(
                    children: [
                      Container(
                        width: s(28),
                        height: s(28),
                        decoration: BoxDecoration(
                          color: photoUrl.isEmpty
                              ? AppColor.secondary
                              : Colors.grey[300],
                          shape: BoxShape.circle,
                          image: photoUrl.isNotEmpty
                              ? DecorationImage(
                                  image: NetworkImage(photoUrl),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: photoUrl.isEmpty
                            ? Center(
                                child: Text(
                                  _getInitials(displayName),
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: s(10),
                                  ),
                                ),
                              )
                            : null,
                      ),
                      SizedBox(width: s(8)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              displayName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'View Profile',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Flexible(
                child: Padding(
                  padding: EdgeInsets.only(bottom: s(16)),
                  child: OptimizedVideoPlayer(
                    videoUrl: MediaUrlUtils.resolveMediaUrl(videoUrl).isNotEmpty
                        ? MediaUrlUtils.resolveMediaUrl(videoUrl)
                        : videoUrl,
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
                (thumbnailUrl.startsWith('http://') ||
                        thumbnailUrl.startsWith('https://'))
                    ? Image.network(
                        thumbnailUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            _VideoFrameThumbnail(videoUrl: videoUrl),
                      )
                    : Image.file(
                        File(thumbnailUrl.replaceFirst('file://', '')),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            _VideoFrameThumbnail(videoUrl: videoUrl),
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
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(12),
                    ),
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
                        color: photoUrl.isEmpty
                            ? AppColor.secondary
                            : Colors.grey[300],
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
                          ? Center(
                              child: Text(
                                _getInitials(displayName),
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: s(10),
                                ),
                              ),
                            )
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
  static final Map<String, VideoPlayerController> _cachedControllers = {};
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initThumbnailController();
  }

  Future<void> _initThumbnailController() async {
    final rawUrl = widget.videoUrl.trim();
    if (rawUrl.isEmpty) {
      if (mounted) setState(() => _hasError = true);
      return;
    }

    final resolvedUrl = MediaUrlUtils.resolveMediaUrl(rawUrl);
    final url = resolvedUrl.isNotEmpty ? resolvedUrl : rawUrl;

    if (_cachedControllers.containsKey(url) &&
        _cachedControllers[url]!.value.isInitialized) {
      _controller = _cachedControllers[url];
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
      return;
    }

    try {
      final cleanPath = url.replaceFirst('file://', '');
      final isFile =
          url.startsWith('file://') ||
          url.startsWith('/data/') ||
          url.startsWith('/storage/') ||
          url.startsWith('/var/') ||
          RegExp(r'^[a-zA-Z]:[/\\]').hasMatch(cleanPath) ||
          File(cleanPath).existsSync();

      VideoPlayerController controller;
      if (isFile) {
        controller = VideoPlayerController.file(File(cleanPath));
      } else {
        final cached = await VideoCacheService.instance.getCachedFile(url);
        if (cached != null && await cached.exists()) {
          controller = VideoPlayerController.file(cached);
        } else {
          final token = await AuthStorage().getToken();
          final Map<String, String> headers = {
            'Accept': '*/*',
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          };
          controller = VideoPlayerController.networkUrl(
            Uri.parse(url),
            httpHeaders: headers,
          );
        }
      }

      await controller.initialize();
      try {
        final duration = controller.value.duration;
        if (duration > Duration.zero) {
          final seekTime = duration > const Duration(seconds: 1)
              ? const Duration(seconds: 1)
              : Duration(milliseconds: (duration.inMilliseconds * 0.2).toInt());
          await controller.seekTo(seekTime);
        }
      } catch (_) {}
      await controller.setVolume(0.0);

      _cachedControllers[url] = controller;
      _controller = controller;

      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (err) {
      // Fallback: Retry streaming without custom headers if server rejected bearer token
      try {
        final isNetwork =
            url.startsWith('http://') || url.startsWith('https://');
        if (isNetwork) {
          final fallbackController = VideoPlayerController.networkUrl(
            Uri.parse(url),
          );
          await fallbackController.initialize();
          try {
            await fallbackController.seekTo(const Duration(seconds: 1));
          } catch (_) {}
          await fallbackController.setVolume(0.0);
          _cachedControllers[url] = fallbackController;
          _controller = fallbackController;
          if (mounted) {
            setState(() {
              _isInitialized = true;
            });
          }
          return;
        }
      } catch (_) {}

      debugPrint('Thumbnail init error for $url: $err');
      if (mounted) {
        setState(() {
          _hasError = true;
        });
      }
    }
  }

  @override
  void dispose() {
    // Keep cached controller active in memory for instant reuse on page refresh
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError || _controller == null) {
      return Container(
        color: const Color(0xFF1E1E2C),
        child: const Center(
          child: Icon(
            Icons.play_circle_fill_rounded,
            color: Colors.white38,
            size: 40,
          ),
        ),
      );
    }
    if (!_isInitialized) {
      return Container(
        color: const Color(0xFF1E1E2C),
        child: const Center(
          child: Icon(
            Icons.play_circle_fill_rounded,
            color: Colors.white24,
            size: 40,
          ),
        ),
      );
    }
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _controller!.value.size.width,
          height: _controller!.value.size.height,
          child: VideoPlayer(_controller!),
        ),
      ),
    );
  }
}

class _LocalVideoPreviewPlayer extends StatefulWidget {
  final File videoFile;

  const _LocalVideoPreviewPlayer({required this.videoFile});

  @override
  State<_LocalVideoPreviewPlayer> createState() =>
      _LocalVideoPreviewPlayerState();
}

class _LocalVideoPreviewPlayerState extends State<_LocalVideoPreviewPlayer> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  Future<void> _initController() async {
    try {
      _controller = VideoPlayerController.file(widget.videoFile);
      await _controller.initialize();
      if (mounted) {
        setState(() {
          _isInitialized = true;
          _hasError = false;
        });
        await _controller.setLooping(true);
        await _controller.setVolume(1.0);
        await _controller.play();
      }
    } catch (e) {
      debugPrint('Error initializing local video: $e');
      if (mounted) {
        setState(() {
          _hasError = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return AspectRatio(
        aspectRatio: 9 / 16,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.white70, size: 40),
              const SizedBox(height: 8),
              const Text(
                'Could not load preview',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _initController,
                child: const Text('Retry', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }
    if (!_isInitialized) {
      return const AspectRatio(
        aspectRatio: 9 / 16,
        child: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }
    return AspectRatio(
      aspectRatio: _controller.value.aspectRatio > 0
          ? _controller.value.aspectRatio
          : 9 / 16,
      child: GestureDetector(
        onTap: () {
          setState(() {
            _controller.value.isPlaying
                ? _controller.pause()
                : _controller.play();
          });
        },
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoPlayer(_controller),
            if (!_controller.value.isPlaying)
              Container(
                decoration: const BoxDecoration(
                  color: Colors.black45,
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(12),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 36,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _getInitials(String name) {
  if (name.trim().isEmpty) return '?';
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.length > 1 &&
      parts[0].isNotEmpty &&
      parts[parts.length - 1].isNotEmpty) {
    return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
  } else if (parts.isNotEmpty && parts[0].isNotEmpty) {
    return parts[0][0].toUpperCase();
  }
  return '?';
}
