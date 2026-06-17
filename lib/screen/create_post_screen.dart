import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/features/home/presentation/widgets/post_card/optimized_video_player.dart';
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
import 'package:unity/services/members_cache_service.dart';

class CreatePostScreen extends StatefulWidget {
  final PostModel? post;
  const CreatePostScreen({super.key, this.post});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _linkController = TextEditingController();
  final FocusNode _descriptionFocusNode = FocusNode();
  File? _selectedImage;
  File? _selectedVideo;
  LinkPreview? _linkPreview;
  bool _isLoading = false;
  bool _isUploading = false;
  String? _uploadedFileId;
  String? _uploadProgressMessage;
  bool _clearExistingMedia = false;

  // User profile data
  String? _userName;
  String? _profileImageUrl;
  bool _isLoadingProfile = true;
  String? _lastCheckedUrl;
  bool _isFetchingLinkPreview = false;

  // @mention state
  bool _showMentionSuggestions = false;
  String _mentionQuery = '';
  int _mentionStartIndex = -1;
  List<Map<String, dynamic>> _mentionSuggestions = [];
  List<Map<String, dynamic>> _allMembers = [];
  bool _isLoadingMembers = false;
  final LayerLink _mentionLayerLink = LayerLink();
  OverlayEntry? _mentionOverlayEntry;

  final ImagePicker _picker = ImagePicker();
  final ProfileService _profileService = ProfileService();
  final AuthStorage _authStorage = AuthStorage();
  final ApiService _apiService = ApiService();
  final MembersCacheService _membersCache = MembersCacheService.instance;

  @override
  void initState() {
    super.initState();
    // Log screen view for analytics
    FirebaseAnalyticsService.logScreenView(screenName: 'CreatePostScreen');
    if (widget.post != null) {
      _textController.text = widget.post!.content;
    }
    _loadProfileData();
    _textController.addListener(_onTextChanged);
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    if (_isLoadingMembers) return;
    setState(() => _isLoadingMembers = true);
    try {
      final members = await _membersCache.getMembers();
      if (mounted) {
        setState(() {
          _allMembers = members;
          _isLoadingMembers = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingMembers = false);
    }
  }

  @override
  void dispose() {
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    _linkController.dispose();
    _descriptionFocusNode.dispose();
    _removeMentionOverlay();
    super.dispose();
  }

  void _removeMentionOverlay() {
    _mentionOverlayEntry?.remove();
    _mentionOverlayEntry = null;
  }

  void _showMentionOverlay() {
    _removeMentionOverlay();
    _mentionOverlayEntry = OverlayEntry(
      builder: (context) => _MentionSuggestionsOverlay(
        layerLink: _mentionLayerLink,
        suggestions: _mentionSuggestions,
        isLoading: _isLoadingMembers,
        onSelect: _onMemberSelected,
      ),
    );
    Overlay.of(context).insert(_mentionOverlayEntry!);
  }

  void _onMemberSelected(Map<String, dynamic> member) {
    final displayName = _getMemberDisplayName(member);
    final text = _textController.text;
    if (_mentionStartIndex < 0 || _mentionStartIndex >= text.length) return;

    final before = text.substring(0, _mentionStartIndex);
    final afterMentionEnd = text.substring(_mentionStartIndex + 1 + _mentionQuery.length);
    final newText = '$before@$displayName $afterMentionEnd';

    _textController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(
        offset: before.length + 1 + displayName.length + 1,
      ),
    );

    setState(() {
      _showMentionSuggestions = false;
      _mentionQuery = '';
      _mentionStartIndex = -1;
      _mentionSuggestions = [];
    });
    _removeMentionOverlay();
  }

  List<String> _extractMentionedUserIds(String text) {
    if (text.isEmpty || _allMembers.isEmpty) return [];

    final Set<String> mentionedIds = {};
    
    // Sort members by display name length descending to match longer names first
    final sortedMembers = List<Map<String, dynamic>>.from(_allMembers)
      ..sort((a, b) {
        final aName = _getMemberDisplayName(a);
        final bName = _getMemberDisplayName(b);
        return bName.length.compareTo(aName.length);
      });

    // Check for occurrences of "@DisplayName" in the text
    for (final member in sortedMembers) {
      final name = _getMemberDisplayName(member);
      if (name.isEmpty) continue;
      
      final id = member['id']?.toString() ?? '';
      if (id.isEmpty) continue;

      final escapedName = RegExp.escape(name);
      final regex = RegExp('@$escapedName\\b', caseSensitive: false);
      
      if (regex.hasMatch(text)) {
        mentionedIds.add(id);
      }
    }

    return mentionedIds.toList();
  }

  String _getMemberDisplayName(Map<String, dynamic> member) {
    for (final k in ['display_name', 'displayName', 'name', 'full_name', 'fullName']) {
      final v = member[k]?.toString().trim();
      if (v != null && v.isNotEmpty) return v;
    }
    final fn = (member['first_name'] ?? member['firstName'] ?? '').toString().trim();
    final ln = (member['last_name'] ?? member['lastName'] ?? '').toString().trim();
    return '$fn $ln'.trim().isNotEmpty ? '$fn $ln'.trim() : 'Unknown';
  }



  void _onTextChanged() {
    final text = _textController.text;
    final selection = _textController.selection;

    // --- @mention detection ---
    if (selection.isValid && selection.isCollapsed) {
      final cursorPos = selection.baseOffset;
      final textBeforeCursor = text.substring(0, cursorPos);

      // Find the last @ before cursor that starts a mention
      final atIdx = textBeforeCursor.lastIndexOf('@');
      if (atIdx >= 0) {
        final afterAt = textBeforeCursor.substring(atIdx + 1);
        // Valid mention query: no spaces, max 50 chars
        if (!afterAt.contains(' ') && afterAt.length <= 50) {
          final query = afterAt.toLowerCase();
          final filtered = _allMembers.where((m) {
            final name = _getMemberDisplayName(m).toLowerCase();
            return name.contains(query);
          }).take(8).toList();

          if (filtered.isNotEmpty || query.isEmpty) {
            setState(() {
              _showMentionSuggestions = true;
              _mentionQuery = afterAt;
              _mentionStartIndex = atIdx;
              _mentionSuggestions = filtered;
            });
            _showMentionOverlay();
          } else {
            setState(() {
              _showMentionSuggestions = false;
              _mentionSuggestions = [];
            });
            _removeMentionOverlay();
          }
        } else {
          if (_showMentionSuggestions) {
            setState(() => _showMentionSuggestions = false);
            _removeMentionOverlay();
          }
        }
      } else {
        if (_showMentionSuggestions) {
          setState(() => _showMentionSuggestions = false);
          _removeMentionOverlay();
        }
      }
    } else {
      if (_showMentionSuggestions) {
        setState(() => _showMentionSuggestions = false);
        _removeMentionOverlay();
      }
    }
    // --- end @mention detection ---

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
            _profileImageUrl = 'assets/peersuser.png';
            _isLoadingProfile = false;
          });
        }
      }
    } catch (e) {
      // On error, use default values
      if (mounted) {
        setState(() {
          _userName = 'User';
          _profileImageUrl = 'assets/peersuser.png';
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
    return 'assets/peersuser.png';
  }

  Widget _buildInitialAvatar(double radius) {
    final initial = (_userName != null && _userName!.isNotEmpty)
        ? _userName![0].toUpperCase()
        : '?';
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: const BoxDecoration(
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

  Future<void> _showImageSourceDialog() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Text(
                      'Select Photo',
                      style: AppTypography.headingMedium.withColor(
                        Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              _buildBottomSheetOption(
                icon: Icons.photo_library_rounded,
                title: 'Choose from Gallery',
                subtitle: 'Select From Your Photos',
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              _buildBottomSheetOption(
                icon: Icons.camera_alt_rounded,
                title: 'Take a Photo',
                subtitle: 'Capture A New Photo',
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 100, // Forces ImagePicker to apply EXIF orientation
      );
      if (image != null) {
        if (!mounted) return;

        // Route through ImageEditorScreen with post type (1:1 aspect ratio, locked)
        final result = await Navigator.of(context).push<Map<String, dynamic>>(
          MaterialPageRoute(
            builder: (context) => ImageEditorScreen(
              imageFile: File(image.path),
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
            _uploadedFileId =
                null; // Reset uploaded file ID when new media is selected
            _clearExistingMedia = true;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error Picking Image: $e')));
      }
    }
  }

  Future<void> _showVideoSourceDialog() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Text(
                      'Select Video',
                      style: AppTypography.headingMedium.withColor(
                        Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              _buildBottomSheetOption(
                icon: Icons.video_library_rounded,
                title: 'Choose from Gallery',
                subtitle: 'Select from your videos',
                onTap: () {
                  Navigator.pop(context);
                  _pickVideo(ImageSource.gallery);
                },
              ),
              _buildBottomSheetOption(
                icon: Icons.videocam_rounded,
                title: 'Record Video',
                subtitle: 'Capture a new video',
                onTap: () {
                  Navigator.pop(context);
                  _pickVideo(ImageSource.camera);
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomSheetOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade100, width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColor.buttonbackgroundcolor.withValues(alpha: 0.15),
                      AppColor.buttonbackgroundcolor.withValues(alpha: 0.08),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: AppColor.buttonbackgroundcolor,
                  size: 26,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.titleSmall.bold
                          .withColor(const Color(0xFF1A1A1A))
                          .copyWith(letterSpacing: -0.3),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppTypography.labelMedium.withColor(
                        Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.grey.shade400,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickVideo(ImageSource source) async {
    try {
      final XFile? video = await _picker.pickVideo(
        source: source,
        maxDuration: const Duration(minutes: 5),
      );
      if (video != null) {
        setState(() {
          _selectedVideo = File(video.path);
          _selectedImage = null;
          _linkPreview = null;
          _uploadedFileId =
              null; // Reset uploaded file ID when new media is selected
          _clearExistingMedia = true;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error Picking Video: $e')));
      }
    }
  }

  Future<void> _uploadMedia() async {
    File? fileToUpload;
    if (_selectedImage != null) {
      fileToUpload = _selectedImage;
      setState(() {
        _uploadProgressMessage = 'Uploading image...';
      });
    } else if (_selectedVideo != null) {
      fileToUpload = _selectedVideo;
      setState(() {
        _uploadProgressMessage = 'Uploading video...';
      });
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
            _uploadProgressMessage = 'Upload Complete!';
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
          _uploadProgressMessage = null;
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
    // Disabled to allow posting even if the text field is empty/filled or no other content is present
    /*
    if (contentText.isEmpty &&
        _selectedImage == null &&
        _selectedVideo == null &&
        _linkPreview == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please Add Some Content')));
      return;
    }
    */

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

      final mentionedIds = _extractMentionedUserIds(contentText);

      // Prepare request body for post creation
      // API format: content_text, media array with id and type
      // Note: content_text is always included (even if empty), and media is added when image/video is attached
      final requestBody = <String, dynamic>{
        'content_text': contentText.isEmpty
            ? '\u200B'
            : contentText, // Send a zero-width space if empty to bypass backend validation
        'visibility': 'public', // Default visibility
        'is_mention': mentionedIds,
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
      } else if (widget.post != null) {
        if (_clearExistingMedia) {
          requestBody['media'] = [];
        }
      }

      // Debug: Print what we're sending
      debugPrint('=== POST CREATION/EDIT DEBUG ===');
      debugPrint('Text field value: "$contentText"');
      debugPrint('Content length: ${contentText.length}');
      debugPrint('Has image: ${_selectedImage != null}');
      debugPrint('Has video: ${_selectedVideo != null}');
      debugPrint('Uploaded file ID: $_uploadedFileId');
      debugPrint('Full request body: $requestBody');

      // Create/Update post via API endpoint
      final response = widget.post != null
          ? await _apiService.put(
              '/posts/${widget.post!.id}',
              body: requestBody,
              requiresAuth: true,
            )
          : await _apiService.post(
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
          // Post created/updated successfully
          setState(() {
            _isLoading = false;
          });

          Navigator.pop(context, true);

          // Refresh the posts feed
          context.read<PostFeedBloc>().add(const RefreshPostsEvent());

          // Log post creation/update success event
          FirebaseAnalyticsService.logEvent(
            name: widget.post != null ? 'edit_post_success' : 'create_post_success',
            parameters: {
              'uploaded_file_id': _uploadedFileId ?? '',
              if (widget.post != null) 'post_id': widget.post!.id,
            },
          );

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.post != null
                    ? 'Post Updated Successfully!'
                    : (_uploadedFileId != null
                        ? 'Post Created Successfully With Media!'
                        : 'Post Created Successfully!'),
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

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    // Treat more devices as "small" so layouts don't overflow in tight widths
    final isSmallPhone = screenWidth <= 400;
    final isTablet = screenWidth >= 600;

    // Responsive scaling function
    double scaleFor(double base) {
      if (isSmallPhone) {
        return base * 0.9;
      } else if (isTablet) {
        return base * 1.05;
      }
      return base;
    }

    // Constrain content width on large screens/tablets for better readability
    const double maxContentWidth = 640;

    // Responsive media preview height based on screen width
    final double mediaPreviewHeight = isTablet
        ? 420
        : (screenWidth * 0.75).clamp(220, 380);

    return FormDiscardBarrier(
      hasUnsavedChanges: () {
        if (widget.post != null) {
          final textChanged =
              _textController.text.trim() != widget.post!.content.trim();
          final mediaChanged =
              _selectedImage != null || _selectedVideo != null || _clearExistingMedia;
          return textChanged || mediaChanged;
        }
        return _textController.text.trim().isNotEmpty ||
            _selectedImage != null ||
            _selectedVideo != null ||
            _linkPreview != null;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        appBar: SharedAppBar(
          backgroundColor: Colors.white,
          elevation: 0,

          leading: IconButton(
            icon: Icon(
              Icons.close_rounded,
              color: Colors.grey.shade700,
              size: scaleFor(24),
            ),
            onPressed: () => Navigator.maybePop(context),
          ),
          title: Text(
            widget.post != null ? 'Edit Post' : 'Create Post',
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
                            widget.post != null ? 'Save' : 'Publish',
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
                    const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColor.buttonbackgroundcolor,
                      ),
                      strokeWidth: 3,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      widget.post != null
                          ? 'Updating your post...'
                          : 'Publishing your post...',
                      style: AppTypography.body.withColor(Colors.grey.shade600),
                    ),
                  ],
                ),
              )
            : SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.only(
                  bottom: mediaQuery.viewInsets.bottom + scaleFor(16),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: maxContentWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: scaleFor(8)),

                        // User profile card
                        Container(
                          margin: EdgeInsets.symmetric(
                            horizontal: scaleFor(16),
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(scaleFor(20)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 20,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: EdgeInsets.all(scaleFor(20)),
                          child: Row(
                            children: [
                              Container(
                                // decoration: BoxDecoration(
                                //   shape: BoxShape.circle,
                                //   gradient: LinearGradient(
                                //     colors: [
                                //       AppColor.buttonbackgroundcolor.withValues(
                                //         alpha: 0.2,
                                //       ),
                                //       AppColor.buttonbackgroundcolor.withValues(
                                //         alpha: 0.1,
                                //       ),
                                //     ],
                                //   ),
                                //   border: Border.all(
                                //     color: AppColor.buttonbackgroundcolor
                                //         .withValues(alpha: 0.3),
                                //     width: 2.5,
                                //   ),
                                // ),
                                child: _isLoadingProfile
                                    ? Container(
                                        width: scaleFor(56),
                                        height: scaleFor(56),
                                        alignment: Alignment.center,
                                        child: SizedBox(
                                          width: scaleFor(24),
                                          height: scaleFor(24),
                                          child: const CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                  AppColor
                                                      .buttonbackgroundcolor,
                                                ),
                                          ),
                                        ),
                                      )
                                    : ((_profileImageUrl != null &&
                                              _profileImageUrl!.startsWith(
                                                'http',
                                              ) &&
                                              _profileImageUrl !=
                                                  'assets/peersuser.png' &&
                                              _profileImageUrl !=
                                                  'assets/images/peersuser.png')
                                          ? CircleAvatar(
                                              radius: scaleFor(28),
                                              backgroundColor:
                                                  Colors.transparent,
                                              backgroundImage: NetworkImage(
                                                _profileImageUrl!,
                                              ),
                                              onBackgroundImageError:
                                                  (exception, stackTrace) {
                                                    setState(() {
                                                      _profileImageUrl =
                                                          'assets/peersuser.png';
                                                    });
                                                  },
                                            )
                                          : _buildInitialAvatar(scaleFor(28))),
                              ),
                              SizedBox(width: scaleFor(16)),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _isLoadingProfile
                                          ? 'Loading...'
                                          : 'hey ${_userName ?? 'User'} !',
                                      style: AppTypography.title.bold.withColor(
                                        const Color(0xFF1A1A1A),
                                      ),
                                    ),
                                    SizedBox(height: scaleFor(4)),
                                    Text(
                                      'Share your thoughts with the community',
                                      style: AppTypography.body.medium
                                          .withColor(const Color(0xFF6B7280)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: scaleFor(12)),

                        // Text input card
                        CompositedTransformTarget(
                          link: _mentionLayerLink,
                          child: Container(
                          margin: EdgeInsets.symmetric(
                            horizontal: scaleFor(16),
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(scaleFor(20)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 20,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: EdgeInsets.all(scaleFor(20)),
                          child: TextField(
                            controller: _textController,
                            focusNode: _descriptionFocusNode,
                            maxLines: null,
                            minLines: 1,
                            textInputAction: TextInputAction.newline,
                            decoration: InputDecoration(
                              hintText: "What's on your mind? Use @ to mention someone",
                              border: InputBorder.none,
                              hintStyle: AppTypography.inputHint.withColor(
                                Colors.grey.shade400,
                              ),
                            ),
                            style: AppTypography.input.withColor(
                              const Color(0xFF1A1A1A),
                            ),
                          ),
                        ),
                        ),

                        SizedBox(height: scaleFor(12)),

                        // Network Image Preview (if editing and not cleared/overridden)
                        if (_selectedImage == null &&
                            _selectedVideo == null &&
                            widget.post != null &&
                            !_clearExistingMedia &&
                            widget.post!.imageUrl != null)
                          Container(
                            margin: EdgeInsets.symmetric(
                              horizontal: scaleFor(16),
                              vertical: scaleFor(8),
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(scaleFor(24)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 24,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(scaleFor(24)),
                              child: Stack(
                                children: [
                                  Image.network(
                                    widget.post!.imageUrl!,
                                    width: double.infinity,
                                    height: mediaPreviewHeight,
                                    fit: BoxFit.cover,
                                  ),
                                  Positioned(
                                    top: scaleFor(16),
                                    right: scaleFor(16),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: () {
                                          setState(() {
                                            _clearExistingMedia = true;
                                          });
                                        },
                                        borderRadius: BorderRadius.circular(
                                          scaleFor(20),
                                        ),
                                        child: Container(
                                          padding: EdgeInsets.all(scaleFor(10)),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(
                                              alpha: 0.6,
                                            ),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white.withValues(
                                                alpha: 0.3,
                                              ),
                                              width: 1.5,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.close_rounded,
                                            color: Colors.white,
                                            size: scaleFor(20),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // Network Video Preview (if editing and not cleared/overridden)
                        if (_selectedImage == null &&
                            _selectedVideo == null &&
                            widget.post != null &&
                            !_clearExistingMedia &&
                            widget.post!.videoUrl != null)
                          Container(
                            margin: EdgeInsets.symmetric(
                              horizontal: scaleFor(16),
                              vertical: scaleFor(8),
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(scaleFor(24)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 24,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(scaleFor(24)),
                              child: Stack(
                                children: [
                                  SizedBox(
                                    width: double.infinity,
                                    height: mediaPreviewHeight,
                                    child: OptimizedVideoPlayer(
                                      videoUrl: widget.post!.videoUrl!,
                                      aspectRatio: widget.post!.aspectRatio,
                                      autoPlay: false,
                                      loop: true,
                                      startMuted: true,
                                    ),
                                  ),
                                  Positioned(
                                    top: scaleFor(16),
                                    right: scaleFor(16),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: () {
                                          setState(() {
                                            _clearExistingMedia = true;
                                          });
                                        },
                                        borderRadius: BorderRadius.circular(
                                          scaleFor(20),
                                        ),
                                        child: Container(
                                          padding: EdgeInsets.all(scaleFor(10)),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(
                                              alpha: 0.6,
                                            ),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white.withValues(
                                                alpha: 0.3,
                                              ),
                                              width: 1.5,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.close_rounded,
                                            color: Colors.white,
                                            size: scaleFor(20),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // Media preview
                        if (_selectedImage != null)
                          Container(
                            margin: EdgeInsets.symmetric(
                              horizontal: scaleFor(16),
                              vertical: scaleFor(8),
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(scaleFor(24)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 24,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(scaleFor(24)),
                              child: Stack(
                                children: [
                                  Image.file(
                                    _selectedImage!,
                                    width: double.infinity,
                                    height: mediaPreviewHeight,
                                    fit: BoxFit.cover,
                                  ),
                                  // Upload status overlay
                                  if (_isUploading)
                                    Positioned.fill(
                                      child: Container(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Colors.black.withValues(
                                                alpha: 0.7,
                                              ),
                                              Colors.black.withValues(
                                                alpha: 0.8,
                                              ),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            24,
                                          ),
                                        ),
                                        child: Center(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              const CircularProgressIndicator(
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                      Color
                                                    >(Colors.white),
                                                strokeWidth: 3.5,
                                              ),
                                              SizedBox(height: scaleFor(20)),
                                              if (_uploadProgressMessage !=
                                                  null)
                                                Container(
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal: scaleFor(20),
                                                    vertical: scaleFor(10),
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white
                                                        .withValues(alpha: 0.2),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          scaleFor(24),
                                                        ),
                                                    border: Border.all(
                                                      color: Colors.white
                                                          .withValues(
                                                            alpha: 0.3,
                                                          ),
                                                      width: 1,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    _uploadProgressMessage!,
                                                    style: AppTypography.button,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  // Upload success indicator
                                  if (_uploadedFileId != null && !_isUploading)
                                    Positioned(
                                      top: scaleFor(16),
                                      left: scaleFor(16),
                                      child: Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: scaleFor(16),
                                          vertical: scaleFor(10),
                                        ),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFF10B981),
                                              Color(0xFF059669),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            scaleFor(24),
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.green.withValues(
                                                alpha: 0.4,
                                              ),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.check_circle_rounded,
                                              color: Colors.white,
                                              size: scaleFor(20),
                                            ),
                                            SizedBox(width: scaleFor(8)),
                                            Text(
                                              'Uploaded',
                                              style: AppTypography
                                                  .listTitle
                                                  .bold
                                                  .withColor(Colors.white),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  Positioned(
                                    top: scaleFor(16),
                                    right: scaleFor(16),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: () {
                                          setState(() {
                                            _selectedImage = null;
                                            _uploadedFileId = null;
                                          });
                                        },
                                        borderRadius: BorderRadius.circular(
                                          scaleFor(20),
                                        ),
                                        child: Container(
                                          padding: EdgeInsets.all(scaleFor(10)),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(
                                              alpha: 0.6,
                                            ),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white.withValues(
                                                alpha: 0.3,
                                              ),
                                              width: 1.5,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.close_rounded,
                                            color: Colors.white,
                                            size: scaleFor(20),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        if (_selectedVideo != null)
                          Container(
                            margin: EdgeInsets.symmetric(
                              horizontal: scaleFor(16),
                              vertical: scaleFor(8),
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(scaleFor(24)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 24,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(scaleFor(24)),
                              child: Stack(
                                children: [
                                  Container(
                                    width: double.infinity,
                                    height: mediaPreviewHeight,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [Colors.black87, Colors.black],
                                      ),
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.play_circle_filled,
                                        color: Colors.white,
                                        size: 80,
                                      ),
                                    ),
                                  ),
                                  // Upload status overlay
                                  if (_isUploading)
                                    Positioned.fill(
                                      child: Container(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Colors.black.withValues(
                                                alpha: 0.7,
                                              ),
                                              Colors.black.withValues(
                                                alpha: 0.8,
                                              ),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            24,
                                          ),
                                        ),
                                        child: Center(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              const CircularProgressIndicator(
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                      Color
                                                    >(Colors.white),
                                                strokeWidth: 3.5,
                                              ),
                                              SizedBox(height: scaleFor(20)),
                                              if (_uploadProgressMessage !=
                                                  null)
                                                Container(
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal: scaleFor(20),
                                                    vertical: scaleFor(10),
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white
                                                        .withValues(alpha: 0.2),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          scaleFor(24),
                                                        ),
                                                    border: Border.all(
                                                      color: Colors.white
                                                          .withValues(
                                                            alpha: 0.3,
                                                          ),
                                                      width: 1,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    _uploadProgressMessage!,
                                                    style: AppTypography.button,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  // Upload success indicator
                                  if (_uploadedFileId != null && !_isUploading)
                                    Positioned(
                                      top: scaleFor(16),
                                      left: scaleFor(16),
                                      child: Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: scaleFor(16),
                                          vertical: scaleFor(10),
                                        ),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFF10B981),
                                              Color(0xFF059669),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            scaleFor(24),
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.green.withValues(
                                                alpha: 0.4,
                                              ),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.check_circle_rounded,
                                              color: Colors.white,
                                              size: scaleFor(20),
                                            ),
                                            SizedBox(width: scaleFor(8)),
                                            Text(
                                              'Uploaded',
                                              style: AppTypography
                                                  .listTitle
                                                  .bold
                                                  .withColor(Colors.white),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  Positioned(
                                    top: scaleFor(16),
                                    right: scaleFor(16),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: () {
                                          setState(() {
                                            _selectedVideo = null;
                                            _uploadedFileId = null;
                                          });
                                        },
                                        borderRadius: BorderRadius.circular(
                                          scaleFor(20),
                                        ),
                                        child: Container(
                                          padding: EdgeInsets.all(scaleFor(10)),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(
                                              alpha: 0.6,
                                            ),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white.withValues(
                                                alpha: 0.3,
                                              ),
                                              width: 1.5,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.close_rounded,
                                            color: Colors.white,
                                            size: scaleFor(20),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        if (_isFetchingLinkPreview)
                          Container(
                            margin: EdgeInsets.symmetric(
                              horizontal: scaleFor(16),
                              vertical: scaleFor(8),
                            ),
                            padding: EdgeInsets.all(scaleFor(16)),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(scaleFor(24)),
                              border: Border.all(
                                color: Colors.grey.shade100,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: scaleFor(20),
                                  height: scaleFor(20),
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      AppColor.buttonbackgroundcolor,
                                    ),
                                  ),
                                ),
                                SizedBox(width: scaleFor(16)),
                                Text(
                                  'Fetching link preview...',
                                  style: AppTypography.body.withColor(
                                    Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        if (_linkPreview != null)
                          Container(
                            margin: EdgeInsets.symmetric(
                              horizontal: scaleFor(16),
                              vertical: scaleFor(8),
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(scaleFor(12)),
                              border: Border.all(
                                color: Colors.grey.shade100,
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.06),
                                  blurRadius: 20,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: scaleFor(110),
                                  height: scaleFor(110),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppColor.buttonbackgroundcolor
                                            .withValues(alpha: 0.15),
                                        AppColor.buttonbackgroundcolor
                                            .withValues(alpha: 0.08),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.only(
                                      topLeft: Radius.circular(scaleFor(12)),
                                      bottomLeft: Radius.circular(scaleFor(12)),
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.only(
                                      topLeft: Radius.circular(scaleFor(12)),
                                      bottomLeft: Radius.circular(scaleFor(12)),
                                    ),
                                    child: _linkPreview!.imageUrl != null
                                        ? Image.network(
                                            _linkPreview!.imageUrl!,
                                            width: scaleFor(110),
                                            height: scaleFor(110),
                                            fit: BoxFit.cover,
                                            errorBuilder:
                                                (context, error, stackTrace) {
                                                  return Icon(
                                                    Icons.link_rounded,
                                                    color: AppColor
                                                        .buttonbackgroundcolor,
                                                    size: scaleFor(36),
                                                  );
                                                },
                                          )
                                        : Icon(
                                            Icons.link_rounded,
                                            color:
                                                AppColor.buttonbackgroundcolor,
                                            size: scaleFor(36),
                                          ),
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.all(scaleFor(16)),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (_linkPreview!.siteName != null)
                                          Text(
                                            _linkPreview!.siteName!
                                                .toUpperCase(),
                                            style: AppTypography.labelSmall
                                                .withColor(
                                                  Colors.grey.shade600,
                                                ),
                                          ),
                                        SizedBox(height: scaleFor(6)),
                                        Text(
                                          _linkPreview!.title,
                                          style: AppTypography.cardTitle
                                              .withColor(
                                                const Color(0xFF1A1A1A),
                                              ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (_linkPreview!.description !=
                                            null) ...[
                                          SizedBox(height: scaleFor(4)),
                                          Text(
                                            _linkPreview!.description!,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.bodySmall
                                                .copyWith(
                                                  color: Colors.grey.shade500,
                                                  fontSize: scaleFor(12),
                                                ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                                Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: () {
                                      setState(() {
                                        _linkPreview = null;
                                        _linkController.clear();
                                      });
                                    },
                                    borderRadius: BorderRadius.circular(
                                      scaleFor(20),
                                    ),
                                    child: Padding(
                                      padding: EdgeInsets.all(scaleFor(12)),
                                      child: Icon(
                                        Icons.close_rounded,
                                        color: Colors.grey.shade600,
                                        size: scaleFor(22),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        SizedBox(height: scaleFor(12)),

                        // Action buttons
                        Container(
                          margin: EdgeInsets.symmetric(
                            horizontal: scaleFor(16),
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(scaleFor(24)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.06),
                                blurRadius: 20,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: EdgeInsets.symmetric(
                            vertical: scaleFor(16),
                            horizontal: scaleFor(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              Expanded(
                                child: _buildActionButton(
                                  icon: Icons.image_outlined,
                                  label: 'Photo',
                                  onTap: _showImageSourceDialog,
                                  isSmallPhone: isSmallPhone,
                                  scaleFor: scaleFor,
                                ),
                              ),
                              SizedBox(width: scaleFor(8)),
                              Expanded(
                                child: _buildActionButton(
                                  icon: Icons.videocam_outlined,
                                  label: 'Video',
                                  onTap: _showVideoSourceDialog,
                                  isSmallPhone: isSmallPhone,
                                  scaleFor: scaleFor,
                                ),
                              ),
                              SizedBox(width: scaleFor(8)),
                              // Expanded(
                              //   child: _buildActionButton(
                              //     icon: Icons.link_rounded,
                              //     label: 'Link',
                              //     onTap: () {
                              //       setState(() {
                              //         _selectedImage = null;
                              //         _selectedVideo = null;
                              //         _uploadedFileId = null;
                              //       });
                              //     },
                              //     isSmallPhone: isSmallPhone,
                              //     scaleFor: scaleFor,
                              //   ),
                              // ),
                            ],
                          ),
                        ),

                        // Upload button for media (if media is selected but not uploaded)
                        if ((_selectedImage != null ||
                                _selectedVideo != null) &&
                            _uploadedFileId == null &&
                            !_isUploading)
                          Container(
                            margin: EdgeInsets.all(scaleFor(16)),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _uploadMedia,
                                borderRadius: BorderRadius.circular(24),
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    vertical: scaleFor(16),
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppColor.buttonbackgroundcolor,
                                        AppColor.buttonbackgroundcolor
                                            .withValues(alpha: 0.8),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(24),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColor.buttonbackgroundcolor
                                            .withValues(alpha: 0.4),
                                        blurRadius: 16,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.cloud_upload_rounded,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                      SizedBox(width: scaleFor(12)),
                                      Text(
                                        'Upload Media',
                                        style: AppTypography.button.bold
                                            .withColor(Colors.white),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),

                        SizedBox(height: scaleFor(8)),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required bool isSmallPhone,
    required double Function(double) scaleFor,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isSmallPhone ? 8 : scaleFor(12),
            vertical: scaleFor(14),
          ),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade100, width: 1.5),
          ),
          child: isSmallPhone
              // On small phones, stack icon above text to avoid truncation
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: EdgeInsets.all(scaleFor(6)),
                      decoration: BoxDecoration(
                        color: AppColor.buttonbackgroundcolor.withValues(
                          alpha: 0.1,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        icon,
                        color: AppColor.buttonbackgroundcolor,
                        size: scaleFor(18),
                      ),
                    ),
                    SizedBox(height: scaleFor(6)),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTypography.label.withColor(
                        AppColor.buttonbackgroundcolor,
                      ),
                    ),
                  ],
                )
              // On regular screens, keep icon + text in a row
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: EdgeInsets.all(scaleFor(6)),
                      decoration: BoxDecoration(
                        color: AppColor.buttonbackgroundcolor.withValues(
                          alpha: 0.1,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        icon,
                        color: AppColor.buttonbackgroundcolor,
                        size: scaleFor(20),
                      ),
                    ),
                    SizedBox(width: scaleFor(8)),
                    Flexible(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.cardTitle.withColor(
                          AppColor.buttonbackgroundcolor,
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

// ---------------------------------------------------------------------------
// @Mention Suggestions Overlay Widget
// ---------------------------------------------------------------------------
class _MentionSuggestionsOverlay extends StatefulWidget {
  final LayerLink layerLink;
  final List<Map<String, dynamic>> suggestions;
  final bool isLoading;
  final void Function(Map<String, dynamic> member) onSelect;

  const _MentionSuggestionsOverlay({
    required this.layerLink,
    required this.suggestions,
    required this.isLoading,
    required this.onSelect,
  });

  @override
  State<_MentionSuggestionsOverlay> createState() =>
      _MentionSuggestionsOverlayState();
}

class _MentionSuggestionsOverlayState
    extends State<_MentionSuggestionsOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, -0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  String _getDisplayName(Map<String, dynamic> member) {
    for (final k in ['display_name', 'displayName', 'name', 'full_name', 'fullName']) {
      final v = member[k]?.toString().trim();
      if (v != null && v.isNotEmpty) return v;
    }
    final fn = (member['first_name'] ?? member['firstName'] ?? '').toString().trim();
    final ln = (member['last_name'] ?? member['lastName'] ?? '').toString().trim();
    return '$fn $ln'.trim().isNotEmpty ? '$fn $ln'.trim() : 'Unknown';
  }

  String? _getAvatar(Map<String, dynamic> member) {
    final direct = member['avatar']?.toString() ??
        member['profile_pic']?.toString() ??
        member['image_url']?.toString() ??
        member['profile_photo_url']?.toString();
    if (direct != null && direct.startsWith('http')) return direct;
    final photo = member['profile_photo'];
    if (photo is Map) {
      final url = photo['url']?.toString();
      if (url != null && url.startsWith('http')) return url;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      width: 300,
      child: CompositedTransformFollower(
        link: widget.layerLink,
        showWhenUnlinked: false,
        offset: const Offset(16, 8),
        targetAnchor: Alignment.bottomLeft,
        followerAnchor: Alignment.topLeft,
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: _slideAnim,
            child: Material(
              color: Colors.transparent,
              child: Container(
                constraints: const BoxConstraints(maxHeight: 280),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 2),
                    ),
                  ],
                  border: Border.all(
                    color: Colors.grey.shade100,
                    width: 1.5,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColor.buttonbackgroundcolor.withValues(alpha: 0.06),
                              AppColor.buttonbackgroundcolor.withValues(alpha: 0.02),
                            ],
                          ),
                          border: Border(
                            bottom: BorderSide(
                              color: Colors.grey.shade100,
                              width: 1,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: AppColor.buttonbackgroundcolor
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.alternate_email_rounded,
                                color: AppColor.buttonbackgroundcolor,
                                size: 14,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Mention a member',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColor.buttonbackgroundcolor,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Content
                      if (widget.isLoading && widget.suggestions.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    AppColor.buttonbackgroundcolor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Loading members...',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (widget.suggestions.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'No members found',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade400,
                            ),
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            itemCount: widget.suggestions.length,
                            separatorBuilder: (_, _) => Divider(
                              height: 1,
                              thickness: 1,
                              color: Colors.grey.shade50,
                              indent: 56,
                              endIndent: 16,
                            ),
                            itemBuilder: (context, index) {
                              final member = widget.suggestions[index];
                              final name = _getDisplayName(member);
                              final avatarUrl = _getAvatar(member);
                              final initial =
                                  name.isNotEmpty ? name[0].toUpperCase() : '?';

                              return InkWell(
                                onTap: () => widget.onSelect(member),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    children: [
                                      // Avatar
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: avatarUrl == null
                                              ? LinearGradient(
                                                  colors: [
                                                    AppColor.buttonbackgroundcolor,
                                                    AppColor.buttonbackgroundcolor
                                                        .withValues(alpha: 0.7),
                                                  ],
                                                )
                                              : null,
                                          image: avatarUrl != null
                                              ? DecorationImage(
                                                  image: NetworkImage(avatarUrl),
                                                  fit: BoxFit.cover,
                                                  onError: (_, _) {},
                                                )
                                              : null,
                                        ),
                                        child: avatarUrl == null
                                            ? Center(
                                                child: Text(
                                                  initial,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              )
                                            : null,
                                      ),
                                      const SizedBox(width: 10),
                                      // Name + @handle
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              name,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF1A1A1A),
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            Text(
                                              '@${name.replaceAll(' ', '').toLowerCase()}',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: AppColor.buttonbackgroundcolor
                                                    .withValues(alpha: 0.7),
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Tap hint
                                      Icon(
                                        Icons.add_circle_outline_rounded,
                                        size: 16,
                                        color: Colors.grey.shade300,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
