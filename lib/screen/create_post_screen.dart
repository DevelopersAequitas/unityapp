import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/screen/image_editor_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/services/firebase_analytics_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/utils/link_metadata_retriever.dart';
import 'package:unity/widgets/form_discard_barrier.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _linkController = TextEditingController();
  File? _selectedImage;
  File? _selectedVideo;
  LinkPreview? _linkPreview;
  bool _isLoading = false;
  bool _isUploading = false;
  String? _uploadedFileId;

  // User profile data
  String? _userName;
  String? _profileImageUrl;
  bool _isLoadingProfile = true;
  String? _lastCheckedUrl;
  bool _isFetchingLinkPreview = false;

  final ImagePicker _picker = ImagePicker();
  final ProfileService _profileService = ProfileService();
  final AuthStorage _authStorage = AuthStorage();
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    // Log screen view for analytics
    FirebaseAnalyticsService.logScreenView(screenName: 'CreatePostScreen');
    _loadProfileData();
    _textController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final text = _textController.text;
    final url = LinkMetadataRetriever.extractFirstUrl(text);

    if (url == null) {
      if (_linkPreview != null) {
        setState(() {
          _linkPreview = null;
        });
      }
      _lastCheckedUrl = null;
      return;
    }

    if (url == _lastCheckedUrl) return;
    _lastCheckedUrl = url;

    // Only fetch link preview if no image or video is selected
    if (_selectedImage != null || _selectedVideo != null) return;

    _fetchLinkPreview(url);
  }

  Future<void> _fetchLinkPreview(String url) async {
    if (_isFetchingLinkPreview) return;
    setState(() {
      _isFetchingLinkPreview = true;
    });

    try {
      final preview = await LinkMetadataRetriever.getMetadata(url);
      if (mounted && url == _lastCheckedUrl) {
        setState(() {
          _linkPreview = preview;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() {
          _isFetchingLinkPreview = false;
        });
      }
    }
  }

  Future<void> _loadProfileData() async {
    setState(() {
      _isLoadingProfile = true;
    });

    try {
      final result = await _profileService.getProfile();

      if (mounted) {
        if (result['success'] == true) {
          final data = result['data'];

          // Extract profile data from API response
          Map<String, dynamic> profileData;
          if (data is Map<String, dynamic>) {
            if (data.containsKey('data') && data['data'] is Map) {
              profileData = data['data'] as Map<String, dynamic>;
            } else {
              profileData = data;
            }
          } else {
            profileData = {};
          }

          // Extract display name
          final displayName =
              profileData['display_name']?.toString() ??
              (profileData['first_name'] != null ||
                      profileData['last_name'] != null
                  ? '${profileData['first_name'] ?? ''} ${profileData['last_name'] ?? ''}'
                        .trim()
                  : 'User');

          // Extract profile photo URL
          final profilePhotoUrl = _extractProfilePhotoUrl(profileData);

          setState(() {
            _userName = displayName;
            _profileImageUrl = profilePhotoUrl;
            _isLoadingProfile = false;
          });
        } else {
          // Use default values if API call fails
          setState(() {
            _userName = 'User';
            _profileImageUrl = '';
            _isLoadingProfile = false;
          });
        }
      }
    } catch (e) {
      // On error, use default values
      if (mounted) {
        setState(() {
          _userName = 'User';
          _profileImageUrl = '';
          _isLoadingProfile = false;
        });
      }
    }
  }

  /// Extract profile photo URL from API response
  String _extractProfilePhotoUrl(Map<String, dynamic> profileData) {
    // Try to get URL from nested profile_photo object
    if (profileData['profile_photo'] is Map<String, dynamic>) {
      final profilePhoto = profileData['profile_photo'] as Map<String, dynamic>;
      final url = profilePhoto['url']?.toString();
      if (url != null && url.isNotEmpty && url.startsWith('http')) {
        return url;
      }
    }

    // Try direct URL fields
    final url =
        profileData['profile_photo_url']?.toString() ??
        profileData['avatar_url']?.toString() ??
        profileData['avatar']?.toString();
    if (url != null && url.isNotEmpty && url.startsWith('http')) {
      return url;
    }

    // Default fallback
    return '';
  }

  Widget _buildInitialAvatar(double radius) {
    final initial = (_userName != null && _userName!.isNotEmpty)
        ? _userName![0].toUpperCase()
        : '?';
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        color: AppColor.buttonbackgroundcolor,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            color: Colors.white,
            fontSize: radius * 0.9,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }


  Future<void> _uploadMedia() async {
    File? fileToUpload;
    if (_selectedImage != null) {
      fileToUpload = _selectedImage;
    } else if (_selectedVideo != null) {
      fileToUpload = _selectedVideo;
    } else {
      return; // No media to upload
    }

    try {
      setState(() {
        _isUploading = true;
      });

      // Upload file to /files/upload endpoint
      final uploadResult = await _profileService.uploadFile(fileToUpload!);

      if (mounted) {
        if (uploadResult['success'] == true) {
          final fileId = uploadResult['file_id'] as String?;
          setState(() {
            _uploadedFileId = fileId;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                uploadResult['message'] ?? 'Media Uploaded Successfully',
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        } else {
          final errorMessage =
              uploadResult['message'] ?? 'Failed To Upload Media';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error Uploading Media: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  Future<void> _createPost() async {
    await AccessControlService.refreshFromServerIfPossible();
    if (!mounted) return;
    if (AccessControlService.isFreePeer) {
      showSubscriptionBottomSheet(context);
      return;
    }

    // Get content directly from the text field controller
    // This is the "What's on your mind?" text field value
    final contentText = _textController.text.trim();

    // Debug: Check what we have from the text field
    debugPrint('=== POST CREATION START ===');
    debugPrint('Text field content: "$contentText"');
    debugPrint('Text field content length: ${contentText.length}');
    debugPrint('Has image: ${_selectedImage != null}');
    debugPrint('Has video: ${_selectedVideo != null}');
    debugPrint('Has link: ${_linkPreview != null}');

    // Check if there's any content (text, image, video, or link)
    if (contentText.isEmpty &&
        _selectedImage == null &&
        _selectedVideo == null &&
        _linkPreview == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please add text description, image, video, or link before publishing.',
          ),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    // If there's media selected but not uploaded yet, upload it first
    if ((_selectedImage != null || _selectedVideo != null) &&
        _uploadedFileId == null) {
      await _uploadMedia();

      // If upload failed, don't proceed with post creation
      if (_uploadedFileId == null) {
        return;
      }
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Verify user is authenticated
      final token = await _authStorage.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please Login Again To Continue'),
              backgroundColor: Colors.red,
            ),
          );
        }
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Prepare request body for post creation
      // API format: content_text, media array with id and type
      // Note: content_text is always included (even if empty), and media is added when image/video is attached
      final requestBody = <String, dynamic>{
        'content_text': contentText.isEmpty
            ? '\u200B'
            : contentText, // Send a zero-width space if empty to bypass backend validation
        'visibility': 'public', // Default visibility
      };

      // Build media array if image or video is selected
      // Both content_text and media are sent together when both exist
      if (_selectedImage != null || _selectedVideo != null) {
        if (_uploadedFileId == null) {
          // This shouldn't happen as we upload before creating post, but just in case
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Please Upload The Media First'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }

        // Media should be an array of objects with id and type
        final mediaType = _selectedImage != null ? 'image' : 'video';
        requestBody['media'] = [
          {'id': _uploadedFileId, 'type': mediaType},
        ];
      }

      // Debug: Print what we're sending
      debugPrint('=== POST CREATION DEBUG ===');
      debugPrint('Text field value: "$contentText"');
      debugPrint('Content length: ${contentText.length}');
      debugPrint('Has image: ${_selectedImage != null}');
      debugPrint('Has video: ${_selectedVideo != null}');
      debugPrint('Uploaded file ID: $_uploadedFileId');
      debugPrint('Full request body: $requestBody');

      // Create post via API endpoint
      final response = await _apiService.post(
        '/posts',
        body: requestBody,
        requiresAuth: true,
      );

      // Debug: Print response
      debugPrint('Response status: ${response.statusCode}');
      debugPrint('Response body: ${response.body}');

      if (mounted) {
        // Check for HTML response (authentication error page)
        final isHtml =
            response.body.trim().startsWith('<!DOCTYPE') ||
            response.body.trim().startsWith('<!doctype') ||
            response.body.trim().startsWith('<html') ||
            response.body.trim().startsWith('<HTML');

        // Check for authentication errors
        if (isHtml ||
            response.statusCode == 401 ||
            response.statusCode == 403) {
          setState(() {
            _isLoading = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please Login Again To Continue'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 4),
            ),
          );
          return;
        }

        if (response.statusCode == 200 || response.statusCode == 201) {
          // Post created successfully
          setState(() {
            _isLoading = false;
          });

          // Refresh the posts feed (run on active context before popping)
          context.read<PostFeedBloc>().add(const RefreshPostsEvent());

          Navigator.pop(context, true);

          // Log post creation success event
          FirebaseAnalyticsService.logEvent(
            name: 'create_post_success',
            parameters: {'uploaded_file_id': _uploadedFileId ?? ''},
          );

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _uploadedFileId != null
                    ? 'Post Created Successfully With Media!'
                    : 'Post Created Successfully!',
              ),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          // Handle API error
          try {
            // Check if response is HTML before parsing
            if (isHtml) {
              setState(() {
                _isLoading = false;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please Login Again To Continue'),
                  backgroundColor: Colors.red,
                  duration: Duration(seconds: 4),
                ),
              );
              return;
            }

            final errorData = jsonDecode(response.body);
            final errorMessage =
                errorData['message'] ??
                errorData['error'] ??
                errorData['errors']?.toString() ??
                _apiService.extractErrorMessage(response);

            // Debug: Print detailed error
            debugPrint('Error response: $errorData');

            setState(() {
              _isLoading = false;
            });

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(errorMessage),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 4),
              ),
            );
          } catch (e) {
            // If JSON parsing fails, use ApiService error extraction
            setState(() {
              _isLoading = false;
            });

            final errorMessage = _apiService.extractErrorMessage(response);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(errorMessage),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 4),
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error Creating Post: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleSelectedMedia(XFile media) async {
    final path = media.path.toLowerCase();
    final isVideo = path.endsWith('.mp4') ||
        path.endsWith('.mov') ||
        path.endsWith('.m4v') ||
        path.endsWith('.3gp') ||
        path.endsWith('.avi') ||
        path.endsWith('.mkv') ||
        path.endsWith('.webm') ||
        path.endsWith('.flv');

    final isImage = path.endsWith('.jpg') ||
        path.endsWith('.jpeg') ||
        path.endsWith('.png') ||
        path.endsWith('.webp') ||
        path.endsWith('.heic') ||
        path.endsWith('.heif') ||
        path.endsWith('.gif') ||
        path.endsWith('.bmp');

    if (isVideo) {
      setState(() {
        _selectedVideo = File(media.path);
        _selectedImage = null;
        _linkPreview = null;
        _uploadedFileId = null;
      });
    } else if (isImage) {
      // Route through ImageEditorScreen with post type (4:5 aspect ratio, locked)
      final result = await Navigator.of(context).push<Map<String, dynamic>>(
        MaterialPageRoute(
          builder: (context) => ImageEditorScreen(
            imageFile: File(media.path),
            editType: ImageEditType.post,
            title: 'Crop Post Image',
          ),
        ),
      );

      if (result != null && result['success'] == true) {
        setState(() {
          _selectedImage = result['file'] as File;
          _selectedVideo = null;
          _linkPreview = null;
          _uploadedFileId = null;
        });
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select an image or video file only.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  Future<void> _pickMediaDirect() async {
    try {
      final XFile? media = await _picker.pickMedia(
        imageQuality: 100,
      );
      if (media != null && mounted) {
        await _handleSelectedMedia(media);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error Picking Media: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final isSmallPhone = screenWidth <= 400;
    final isTablet = screenWidth >= 600;

    double scaleFor(double base) {
      if (isSmallPhone) {
        return base * 0.9;
      } else if (isTablet) {
        return base * 1.05;
      }
      return base;
    }

    const double maxContentWidth = 640;

    final double mediaPreviewHeight = isTablet
        ? 420
        : (screenWidth * 0.75).clamp(220, 380);

    return FormDiscardBarrier(
      hasUnsavedChanges: () =>
          _textController.text.trim().isNotEmpty ||
          _selectedImage != null ||
          _selectedVideo != null ||
          _linkPreview != null,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: SharedAppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.close_rounded,
              color: Colors.black87,
              size: scaleFor(24),
            ),
            onPressed: () => Navigator.maybePop(context),
          ),
          title: Text(
            'Create Post',
            style: AppTypography.appBarTitle.bold.withColor(
              const Color(0xFF1A1A1A),
            ),
          ),
          centerTitle: false,
          actions: [
            Container(
              margin: EdgeInsets.only(right: scaleFor(16)),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _isLoading
                      ? null
                      : () {
                          FirebaseAnalyticsService.logButtonPress(
                            buttonId: 'create_post_button',
                            screenName: 'CreatePostScreen',
                          );
                          _createPost();
                        },
                  borderRadius: BorderRadius.circular(scaleFor(24)),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: scaleFor(24),
                      vertical: scaleFor(10),
                    ),
                    decoration: BoxDecoration(
                      gradient: _isLoading
                          ? null
                          : LinearGradient(
                              colors: [
                                AppColor.buttonbackgroundcolor,
                                AppColor.buttonbackgroundcolor.withValues(
                                  alpha: 0.8,
                                ),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                      color: _isLoading ? Colors.grey.shade300 : null,
                      borderRadius: BorderRadius.circular(scaleFor(24)),
                      boxShadow: _isLoading
                          ? null
                          : [
                              BoxShadow(
                                color: AppColor.buttonbackgroundcolor
                                    .withValues(alpha: 0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                    ),
                    child: _isLoading
                        ? SizedBox(
                            width: scaleFor(18),
                            height: scaleFor(18),
                            child: const CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : Text(
                            'Publish',
                            style: AppTypography.button.bold.withColor(
                              Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: _isLoading
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColor.buttonbackgroundcolor,
                      ),
                      strokeWidth: 3,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Publishing your post...',
                      style: AppTypography.body.withColor(Colors.grey.shade600),
                    ),
                  ],
                ),
              )
            : SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.all(scaleFor(16)),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: maxContentWidth,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // User info row
                                Row(
                                  children: [
                                    _isLoadingProfile
                                        ? SizedBox(
                                            width: scaleFor(40),
                                            height: scaleFor(40),
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.5,
                                              valueColor: AlwaysStoppedAnimation<Color>(
                                                AppColor.buttonbackgroundcolor,
                                              ),
                                            ),
                                          )
                                        : ((_profileImageUrl != null &&
                                                _profileImageUrl!.startsWith('http') &&
                                                _profileImageUrl != '' &&
                                                _profileImageUrl != 'assets/images/peersuser.png')
                                            ? CircleAvatar(
                                                radius: scaleFor(20),
                                                backgroundColor: Colors.transparent,
                                                backgroundImage: NetworkImage(_profileImageUrl!),
                                                onBackgroundImageError: (e, s) {
                                                  setState(() {
                                                    _profileImageUrl = '';
                                                  });
                                                },
                                              )
                                            : _buildInitialAvatar(scaleFor(20))),
                                    SizedBox(width: scaleFor(12)),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _isLoadingProfile
                                                ? 'Loading...'
                                                : _userName ?? 'User',
                                            style: AppTypography.titleSmall.bold.withColor(
                                              const Color(0xFF1A1A1A),
                                            ),
                                          ),
                                          SizedBox(height: scaleFor(2)),
                                          Text(
                                            'Posting to public feed',
                                            style: AppTypography.labelMedium.withColor(
                                              const Color(0xFF6B7280),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: scaleFor(20)),

                                // Continuous input field
                                TextField(
                                  controller: _textController,
                                  maxLines: null,
                                  minLines: 4,
                                  keyboardType: TextInputType.multiline,
                                  decoration: InputDecoration(
                                    hintText: "What's on your mind?",
                                    border: InputBorder.none,
                                    hintStyle: AppTypography.inputHint.copyWith(
                                      color: Colors.grey.shade400,
                                      fontSize: scaleFor(16),
                                    ),
                                  ),
                                  style: AppTypography.bodyLarge.copyWith(
                                    color: const Color(0xFF1A1A1A),
                                    fontSize: scaleFor(16),
                                  ),
                                ),
                                SizedBox(height: scaleFor(20)),

                                // Image preview
                                if (_selectedImage != null)
                                  Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(scaleFor(16)),
                                      border: Border.all(color: Colors.grey.shade200),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(scaleFor(16)),
                                      child: Stack(
                                        children: [
                                          AspectRatio(
                                            aspectRatio: 4 / 5,
                                            child: Image.file(
                                              _selectedImage!,
                                              width: double.infinity,
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                          if (_isUploading)
                                            Positioned.fill(
                                              child: Container(
                                                color: Colors.black54,
                                                child: const Center(
                                                  child: CircularProgressIndicator(
                                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          Positioned(
                                            top: scaleFor(8),
                                            right: scaleFor(8),
                                            child: Material(
                                              color: Colors.transparent,
                                              child: InkWell(
                                                onTap: () {
                                                  setState(() {
                                                    _selectedImage = null;
                                                    _uploadedFileId = null;
                                                  });
                                                },
                                                borderRadius: BorderRadius.circular(scaleFor(20)),
                                                child: Container(
                                                  padding: EdgeInsets.all(scaleFor(6)),
                                                  decoration: const BoxDecoration(
                                                    color: Colors.black54,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    Icons.close_rounded,
                                                    color: Colors.white,
                                                    size: 20,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                // Video preview
                                if (_selectedVideo != null)
                                  Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(scaleFor(16)),
                                      border: Border.all(color: Colors.grey.shade200),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(scaleFor(16)),
                                      child: Stack(
                                        children: [
                                          Container(
                                            width: double.infinity,
                                            height: mediaPreviewHeight,
                                            color: Colors.black,
                                            child: const Center(
                                              child: Icon(
                                                Icons.play_circle_filled_rounded,
                                                color: Colors.white,
                                                size: 64,
                                              ),
                                            ),
                                          ),
                                          if (_isUploading)
                                            Positioned.fill(
                                              child: Container(
                                                color: Colors.black54,
                                                child: const Center(
                                                  child: CircularProgressIndicator(
                                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          Positioned(
                                            top: scaleFor(8),
                                            right: scaleFor(8),
                                            child: Material(
                                              color: Colors.transparent,
                                              child: InkWell(
                                                onTap: () {
                                                  setState(() {
                                                    _selectedVideo = null;
                                                    _uploadedFileId = null;
                                                  });
                                                },
                                                borderRadius: BorderRadius.circular(scaleFor(20)),
                                                child: Container(
                                                  padding: EdgeInsets.all(scaleFor(6)),
                                                  decoration: const BoxDecoration(
                                                    color: Colors.black54,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    Icons.close_rounded,
                                                    color: Colors.white,
                                                    size: 20,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                // Link fetching preview
                                if (_isFetchingLinkPreview)
                                  Container(
                                    padding: EdgeInsets.all(scaleFor(12)),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade50,
                                      borderRadius: BorderRadius.circular(scaleFor(12)),
                                    ),
                                    child: Row(
                                      children: [
                                        SizedBox(
                                          width: scaleFor(16),
                                          height: scaleFor(16),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(
                                              AppColor.buttonbackgroundcolor,
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: scaleFor(12)),
                                        Text(
                                          'Fetching link preview...',
                                          style: AppTypography.bodySmall.copyWith(color: Colors.grey.shade600),
                                        ),
                                      ],
                                    ),
                                  ),

                                // Link Preview Card
                                if (_linkPreview != null)
                                  Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(scaleFor(16)),
                                      border: Border.all(color: Colors.grey.shade200),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(scaleFor(16)),
                                      child: Row(
                                        children: [
                                          if (_linkPreview!.imageUrl != null)
                                            Image.network(
                                              _linkPreview!.imageUrl!,
                                              width: scaleFor(80),
                                              height: scaleFor(80),
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error, stackTrace) => Container(
                                                width: scaleFor(80),
                                                height: scaleFor(80),
                                                color: Colors.grey.shade100,
                                                child: const Icon(Icons.link),
                                              ),
                                            ),
                                          Expanded(
                                            child: Padding(
                                              padding: EdgeInsets.all(scaleFor(12)),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    _linkPreview!.title,
                                                    style: AppTypography.bodyMedium.bold,
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                  if (_linkPreview!.description != null) ...[
                                                    SizedBox(height: scaleFor(4)),
                                                    Text(
                                                      _linkPreview!.description!,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: AppTypography.bodySmall.copyWith(color: Colors.grey.shade600),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.close_rounded),
                                            onPressed: () {
                                              setState(() {
                                                _linkPreview = null;
                                                _linkController.clear();
                                              });
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Keyboard accessory bar for attachments
                    Container(
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Colors.grey.shade200),
                        ),
                        color: Colors.white,
                      ),
                      padding: EdgeInsets.symmetric(horizontal: scaleFor(16), vertical: scaleFor(8)),
                      child: Row(
                        children: [
                          IconButton(
                            icon: Icon(Icons.image_outlined, color: AppColor.buttonbackgroundcolor),
                            iconSize: 28,
                            onPressed: _pickMediaDirect,
                            tooltip: 'Add Photo or Video',
                          ),
                          const Spacer(),
                          Text(
                            'Auto-uploads on Publish',
                            style: AppTypography.labelMedium.copyWith(color: Colors.grey.shade500),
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
