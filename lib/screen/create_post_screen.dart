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
import 'package:unity/widgets/upload_progress_overlay.dart';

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
  final UploadProgressNotifier _uploadProgressNotifier = UploadProgressNotifier();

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
    _uploadProgressNotifier.dispose();
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    setState(() {});
    final text = _textController.text;
    final url = LinkMetadataRetriever.extractFirstUrl(text);

    if (url == null) {
      if (_linkPreview != null) {
        _linkPreview = null;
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
    final isVideo = _selectedVideo != null;
    if (_selectedImage != null) {
      fileToUpload = _selectedImage;
    } else if (_selectedVideo != null) {
      fileToUpload = _selectedVideo;
    } else {
      return; // No media to upload
    }

    bool dialogShown = false;
    try {
      setState(() {
        _isUploading = true;
      });
      _uploadProgressNotifier.start(
        statusText: isVideo ? 'Uploading video...' : 'Uploading image...',
      );

      if (mounted) {
        dialogShown = true;
        UploadProgressDialog.show(
          context,
          progressNotifier: _uploadProgressNotifier,
          title: isVideo ? 'Uploading Video' : 'Uploading Media',
        );
      }

      // Upload file to /files/upload endpoint with live progress updates
      final uploadResult = await _profileService.uploadFile(
        fileToUpload!,
        onProgress: (sent, total) {
          _uploadProgressNotifier.updateProgress(
            sent,
            total,
            statusText: isVideo ? 'Uploading video...' : 'Uploading image...',
          );
        },
      );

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
      if (dialogShown && mounted) {
        UploadProgressDialog.hide(context);
      }
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
      _uploadProgressNotifier.finish();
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
    final isVideo =
        path.endsWith('.mp4') ||
        path.endsWith('.mov') ||
        path.endsWith('.m4v') ||
        path.endsWith('.3gp') ||
        path.endsWith('.avi') ||
        path.endsWith('.mkv') ||
        path.endsWith('.webm') ||
        path.endsWith('.flv');

    final isImage =
        path.endsWith('.jpg') ||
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
      final XFile? media = await _picker.pickMedia(imageQuality: 100);
      if (media != null && mounted) {
        await _handleSelectedMedia(media);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error Picking Media: $e')));
      }
    }
  }

  Future<void> _pickFromCamera() async {
    try {
      final XFile? media = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 100,
      );
      if (media != null && mounted) {
        await _handleSelectedMedia(media);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error Launching Camera: $e')));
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

    final isPostEmpty =
        _textController.text.trim().isEmpty &&
        _selectedImage == null &&
        _selectedVideo == null &&
        _linkPreview == null;

    String getDomainName(String urlString) {
      try {
        final uri = Uri.parse(urlString);
        return uri.host.replaceFirst('www.', '');
      } catch (_) {
        return '';
      }
    }

    return FormDiscardBarrier(
      hasUnsavedChanges: () =>
          _textController.text.trim().isNotEmpty ||
          _selectedImage != null ||
          _selectedVideo != null ||
          _linkPreview != null,
      child: Container(
        decoration: BoxDecoration(gradient: AppColor.screenGradient),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: SharedAppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.close_rounded,
                color: AppColor.textPrimary,
                size: scaleFor(24),
              ),
              onPressed: () => Navigator.maybePop(context),
            ),
            title: Text(
              'Create Post',
              style: AppTypography.appBarTitle.bold.copyWith(
                color: AppColor.textPrimary,
              ),
            ),
            centerTitle: false,
            actions: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: EdgeInsets.only(right: scaleFor(16), top: 8, bottom: 8),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: (isPostEmpty || _isLoading)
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
                        horizontal: scaleFor(20),
                        vertical: scaleFor(8),
                      ),
                      decoration: BoxDecoration(
                        gradient: (isPostEmpty || _isLoading)
                            ? null
                            : LinearGradient(
                                colors: [
                                  AppColor.primary,
                                  AppColor.primaryDark,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                        color: (isPostEmpty || _isLoading)
                            ? Colors.grey.shade200
                            : null,
                        borderRadius: BorderRadius.circular(scaleFor(24)),
                        boxShadow: (isPostEmpty || _isLoading)
                            ? null
                            : [
                                BoxShadow(
                                  color: AppColor.primary.withValues(
                                    alpha: 0.25,
                                  ),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                      ),
                      child: Center(
                        child: _isLoading
                            ? SizedBox(
                                width: scaleFor(16),
                                height: scaleFor(16),
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : Text(
                                'Publish',
                                style: AppTypography.button.bold.copyWith(
                                  color: (isPostEmpty || _isLoading)
                                      ? Colors.grey.shade400
                                      : Colors.white,
                                  fontSize: scaleFor(14),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: (_isLoading || _isUploading)
              ? Center(
                  child: ValueListenableBuilder<UploadProgress?>(
                    valueListenable: _uploadProgressNotifier,
                    builder: (context, uploadProgress, _) {
                      if (uploadProgress != null) {
                        return Container(
                          margin: EdgeInsets.symmetric(horizontal: scaleFor(28)),
                          child: UploadProgressPreviewCard(progress: uploadProgress),
                        );
                      }
                      return Container(
                        padding: EdgeInsets.all(scaleFor(24)),
                        margin: EdgeInsets.symmetric(horizontal: scaleFor(32)),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColor.primary,
                              ),
                              strokeWidth: 3,
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Publishing your post...',
                              style: AppTypography.bodyMedium.bold.copyWith(
                                color: AppColor.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'This will take just a moment',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColor.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                )
              : SafeArea(
                  bottom: false,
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
                                      Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: AppColor.primary.withValues(
                                              alpha: 0.2,
                                            ),
                                            width: 1.5,
                                          ),
                                        ),
                                        child: _isLoadingProfile
                                            ? SizedBox(
                                                width: scaleFor(36),
                                                height: scaleFor(36),
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                        Color
                                                      >(AppColor.primary),
                                                ),
                                              )
                                            : ((_profileImageUrl != null &&
                                                      _profileImageUrl!
                                                          .startsWith('http') &&
                                                      _profileImageUrl != '' &&
                                                      _profileImageUrl !=
                                                          'assets/images/peersuser.png')
                                                  ? CircleAvatar(
                                                      radius: scaleFor(18),
                                                      backgroundColor:
                                                          Colors.transparent,
                                                      backgroundImage:
                                                          NetworkImage(
                                                            _profileImageUrl!,
                                                          ),
                                                      onBackgroundImageError:
                                                          (e, s) {
                                                            setState(() {
                                                              _profileImageUrl =
                                                                  '';
                                                            });
                                                          },
                                                    )
                                                  : _buildInitialAvatar(
                                                      scaleFor(18),
                                                    )),
                                      ),
                                      SizedBox(width: scaleFor(12)),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _isLoadingProfile
                                                  ? 'Loading...'
                                                  : _userName ?? 'User',
                                              style: AppTypography
                                                  .titleSmall
                                                  .bold
                                                  .copyWith(
                                                    color: AppColor.textPrimary,
                                                    fontSize: scaleFor(15),
                                                  ),
                                            ),
                                            const SizedBox(height: 4),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                              // decoration: BoxDecoration(
                                              //   color:
                                              //       AppColor.primaryUltraLight,
                                              //   borderRadius:
                                              //       BorderRadius.circular(30),
                                              //   border: Border.all(
                                              //     color: AppColor.primary
                                              //         .withOpacity(0.2),
                                              //     width: 1,
                                              //   ),
                                              // ),
                                              // child: Row(
                                              //   mainAxisSize: MainAxisSize.min,
                                              //   children: [
                                              // Icon(
                                              //   Icons.public_rounded,
                                              //   size: scaleFor(12),
                                              //   color: AppColor.primary,
                                              // ),
                                              // const SizedBox(width: 4),
                                              // Text(
                                              //   'Posting to public feed',
                                              //   style: AppTypography.labelMedium.copyWith(
                                              //     color: AppColor.primary,
                                              //     fontWeight: FontWeight.w600,
                                              //     fontSize: scaleFor(11),
                                              //   ),
                                              // ),
                                              //   ],
                                              // ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: scaleFor(16)),

                                  // Main Editor Card
                                  Container(
                                    padding: EdgeInsets.all(scaleFor(16)),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(
                                        scaleFor(24),
                                      ),
                                      border: Border.all(
                                        color: AppColor.cardBorder,
                                        width: 1,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.015,
                                          ),
                                          blurRadius: 16,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // Continuous input field
                                        TextField(
                                          controller: _textController,
                                          maxLines: null,
                                          minLines: 4,
                                          keyboardType: TextInputType.multiline,
                                          decoration: InputDecoration(
                                            hintText:
                                                "Share your thoughts, achievements, or updates...",
                                            border: InputBorder.none,
                                            hintStyle: AppTypography.inputHint
                                                .copyWith(
                                                  color: Colors.grey.shade400,
                                                  fontSize: scaleFor(15),
                                                ),
                                          ),
                                          style: AppTypography.bodyLarge
                                              .copyWith(
                                                color: AppColor.textPrimary,
                                                fontSize: scaleFor(15),
                                              ),
                                        ),
                                        SizedBox(height: scaleFor(16)),

                                        // Image preview
                                        if (_selectedImage != null)
                                          Container(
                                            margin: const EdgeInsets.only(
                                              top: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    scaleFor(16),
                                                  ),
                                              border: Border.all(
                                                color: AppColor.cardBorder,
                                              ),
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    scaleFor(16),
                                                  ),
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
                                                  ValueListenableBuilder<UploadProgress?>(
                                                    valueListenable: _uploadProgressNotifier,
                                                    builder: (context, progress, _) {
                                                      if (progress == null && !_isUploading) {
                                                        return const SizedBox.shrink();
                                                      }
                                                      return Positioned.fill(
                                                        child: UploadProgressPreviewCard(
                                                          progress: progress ??
                                                              const UploadProgress(
                                                                statusText: 'Uploading image...',
                                                              ),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                  Positioned(
                                                    top: scaleFor(10),
                                                    right: scaleFor(10),
                                                    child: GestureDetector(
                                                      onTap: () {
                                                        setState(() {
                                                          _selectedImage = null;
                                                          _uploadedFileId =
                                                              null;
                                                        });
                                                      },
                                                      child: Container(
                                                        padding: EdgeInsets.all(
                                                          scaleFor(8),
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                              color: Colors
                                                                  .black
                                                                  .withValues(
                                                                    alpha: 0.5,
                                                                  ),
                                                              shape: BoxShape
                                                                  .circle,
                                                            ),
                                                        child: const Icon(
                                                          Icons.close_rounded,
                                                          color: Colors.white,
                                                          size: 18,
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
                                            margin: const EdgeInsets.only(
                                              top: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    scaleFor(16),
                                                  ),
                                              border: Border.all(
                                                color: AppColor.cardBorder,
                                              ),
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    scaleFor(16),
                                                  ),
                                              child: Stack(
                                                children: [
                                                  Container(
                                                    width: double.infinity,
                                                    height: mediaPreviewHeight,
                                                    color: Colors.black,
                                                    child: Center(
                                                      child: Container(
                                                        padding: EdgeInsets.all(
                                                          scaleFor(16),
                                                        ),
                                                        decoration: BoxDecoration(
                                                          color: AppColor
                                                              .primary
                                                              .withValues(
                                                                alpha: 0.9,
                                                              ),
                                                          shape:
                                                              BoxShape.circle,
                                                          boxShadow: [
                                                            BoxShadow(
                                                              color: AppColor
                                                                  .primary
                                                                  .withValues(
                                                                    alpha: 0.3,
                                                                  ),
                                                              blurRadius: 16,
                                                              offset:
                                                                  const Offset(
                                                                    0,
                                                                    4,
                                                                  ),
                                                            ),
                                                          ],
                                                        ),
                                                        child: const Icon(
                                                          Icons
                                                              .play_arrow_rounded,
                                                          color: Colors.white,
                                                          size: 32,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  ValueListenableBuilder<UploadProgress?>(
                                                    valueListenable: _uploadProgressNotifier,
                                                    builder: (context, progress, _) {
                                                      if (progress == null && !_isUploading) {
                                                        return const SizedBox.shrink();
                                                      }
                                                      return Positioned.fill(
                                                        child: UploadProgressPreviewCard(
                                                          progress: progress ??
                                                              const UploadProgress(
                                                                statusText: 'Uploading video...',
                                                              ),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                  Positioned(
                                                    top: scaleFor(10),
                                                    right: scaleFor(10),
                                                    child: GestureDetector(
                                                      onTap: () {
                                                        setState(() {
                                                          _selectedVideo = null;
                                                          _uploadedFileId =
                                                              null;
                                                        });
                                                      },
                                                      child: Container(
                                                        padding: EdgeInsets.all(
                                                          scaleFor(8),
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                              color: Colors
                                                                  .black
                                                                  .withValues(
                                                                    alpha: 0.5,
                                                                  ),
                                                              shape: BoxShape
                                                                  .circle,
                                                            ),
                                                        child: const Icon(
                                                          Icons.close_rounded,
                                                          color: Colors.white,
                                                          size: 18,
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
                                            margin: const EdgeInsets.only(
                                              top: 8,
                                            ),
                                            padding: EdgeInsets.all(
                                              scaleFor(12),
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColor.backgroundLight,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    scaleFor(12),
                                                  ),
                                            ),
                                            child: Row(
                                              children: [
                                                SizedBox(
                                                  width: scaleFor(16),
                                                  height: scaleFor(16),
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    valueColor:
                                                        AlwaysStoppedAnimation<
                                                          Color
                                                        >(AppColor.primary),
                                                  ),
                                                ),
                                                SizedBox(width: scaleFor(12)),
                                                Text(
                                                  'Fetching link preview...',
                                                  style: AppTypography.bodySmall
                                                      .copyWith(
                                                        color: AppColor
                                                            .textSecondary,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),

                                        // Link Preview Card
                                        if (_linkPreview != null)
                                          Container(
                                            margin: const EdgeInsets.only(
                                              top: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColor.backgroundLight,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    scaleFor(16),
                                                  ),
                                              border: Border.all(
                                                color: AppColor.cardBorder,
                                              ),
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    scaleFor(16),
                                                  ),
                                              child: Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.center,
                                                children: [
                                                  if (_linkPreview!.imageUrl !=
                                                      null)
                                                    Image.network(
                                                      _linkPreview!.imageUrl!,
                                                      width: scaleFor(80),
                                                      height: scaleFor(80),
                                                      fit: BoxFit.cover,
                                                      errorBuilder:
                                                          (
                                                            context,
                                                            error,
                                                            stackTrace,
                                                          ) => Container(
                                                            width: scaleFor(80),
                                                            height: scaleFor(
                                                              80,
                                                            ),
                                                            color: Colors
                                                                .grey
                                                                .shade100,
                                                            child: Icon(
                                                              Icons.link,
                                                              color: AppColor
                                                                  .textSecondary,
                                                            ),
                                                          ),
                                                    )
                                                  else
                                                    Container(
                                                      width: scaleFor(80),
                                                      height: scaleFor(80),
                                                      color:
                                                          Colors.grey.shade100,
                                                      child: Icon(
                                                        Icons.link,
                                                        color: AppColor
                                                            .textSecondary,
                                                      ),
                                                    ),
                                                  Expanded(
                                                    child: Padding(
                                                      padding:
                                                          EdgeInsets.symmetric(
                                                            horizontal:
                                                                scaleFor(12),
                                                            vertical: scaleFor(
                                                              8,
                                                            ),
                                                          ),
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            _linkPreview!
                                                                    .siteName ??
                                                                getDomainName(
                                                                  _linkPreview!
                                                                      .url,
                                                                ),
                                                            style: AppTypography
                                                                .labelSmall
                                                                .copyWith(
                                                                  color: AppColor
                                                                      .primary,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                ),
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                          const SizedBox(
                                                            height: 2,
                                                          ),
                                                          Text(
                                                            _linkPreview!.title,
                                                            style: AppTypography
                                                                .bodyMedium
                                                                .bold
                                                                .copyWith(
                                                                  color: AppColor
                                                                      .textPrimary,
                                                                ),
                                                            maxLines: 2,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                          if (_linkPreview!
                                                                      .description !=
                                                                  null &&
                                                              _linkPreview!
                                                                  .description!
                                                                  .isNotEmpty) ...[
                                                            const SizedBox(
                                                              height: 2,
                                                            ),
                                                            Text(
                                                              _linkPreview!
                                                                  .description!,
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                              style: AppTypography
                                                                  .bodySmall
                                                                  .copyWith(
                                                                    color: AppColor
                                                                        .textSecondary,
                                                                  ),
                                                            ),
                                                          ],
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                  IconButton(
                                                    icon: Icon(
                                                      Icons.close_rounded,
                                                      color: AppColor
                                                          .textSecondary,
                                                    ),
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
                            top: BorderSide(color: AppColor.cardBorder.withValues(alpha: 0.5)),
                          ),
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.01),
                              blurRadius: 10,
                              offset: const Offset(0, -4),
                            ),
                          ],
                        ),
                        padding: EdgeInsets.only(
                          left: scaleFor(16),
                          right: scaleFor(16),
                          top: scaleFor(10),
                          bottom: scaleFor(10) +
                              (MediaQuery.of(context).viewInsets.bottom > 0
                                  ? 0
                                  : MediaQuery.of(context).padding.bottom),
                        ),
                        child: Row(
                          children: [
                            // Gallery button
                            GestureDetector(
                              onTap: _pickMediaDirect,
                              child: Container(
                                padding: EdgeInsets.all(scaleFor(10)),
                                decoration: BoxDecoration(
                                  color: AppColor.primaryUltraLight,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.image_outlined,
                                  color: AppColor.primary,
                                  size: scaleFor(20),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Camera button
                            GestureDetector(
                              onTap: _pickFromCamera,
                              child: Container(
                                padding: EdgeInsets.all(scaleFor(10)),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFEFF6FF), // soft blue
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.camera_alt_outlined,
                                  color: Color(0xFF2563EB), // solid blue
                                  size: 20,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'Auto-uploads on Publish',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColor.textSecondary.withValues(alpha: 0.5),
                                fontSize: scaleFor(11),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
