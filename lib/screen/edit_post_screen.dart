import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/post_service.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import 'package:unity/screen/image_editor_screen.dart';
import 'package:unity/widgets/upload_progress_overlay.dart';

class EditPostScreen extends StatefulWidget {
  final PostModel post;

  const EditPostScreen({super.key, required this.post});

  @override
  State<EditPostScreen> createState() => _EditPostScreenState();
}

class _EditPostScreenState extends State<EditPostScreen> {
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _tagsController = TextEditingController();
  
  // Visibility and Circle state
  String _selectedVisibility = 'public';
  String? _selectedCircleId;
  List<CircleModel> _userCircles = [];
  bool _isLoadingCircles = false;

  // Media state
  File? _newSelectedImage;
  File? _newSelectedVideo;
  bool _mediaDeleted = false;
  bool _isUploading = false;
  String? _uploadedFileId;
  final UploadProgressNotifier _uploadProgressNotifier = UploadProgressNotifier();

  bool _isLoading = false;

  final ImagePicker _picker = ImagePicker();
  final PostService _postService = PostService();
  final ProfileService _profileService = ProfileService();
  final CircleService _circleService = CircleService();

  final List<String> _visibilityOptions = [
    'public',
    'connections',
    'members',
    'circle',
    'private'
  ];

  @override
  void initState() {
    super.initState();
    _textController.text = widget.post.content;
    _tagsController.text = widget.post.tags.join(', ');
    
    // Set initial visibility
    if (widget.post.visibility != null &&
        _visibilityOptions.contains(widget.post.visibility)) {
      _selectedVisibility = widget.post.visibility!;
    } else if (widget.post.circleId != null && widget.post.circleId!.isNotEmpty) {
      _selectedVisibility = 'circle';
    }

    _selectedCircleId = widget.post.circleId;

    if (_selectedVisibility == 'circle') {
      _loadUserCircles();
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _loadUserCircles() async {
    setState(() {
      _isLoadingCircles = true;
    });
    try {
      final circles = await _circleService.fetchMyCircles();
      setState(() {
        _userCircles = circles;
        // Verify selected circle is in the loaded list
        if (_selectedCircleId != null && 
            !_userCircles.any((c) => c.id == _selectedCircleId)) {
          _selectedCircleId = _userCircles.isNotEmpty ? _userCircles.first.id : null;
        }
      });
    } catch (e) {
      debugPrint('Error loading user circles: $e');
    } finally {
      setState(() {
        _isLoadingCircles = false;
      });
    }
  }

  Future<void> _uploadMedia() async {
    File? fileToUpload;
    final isVideo = _newSelectedVideo != null;
    if (_newSelectedImage != null) {
      fileToUpload = _newSelectedImage;
    } else if (_newSelectedVideo != null) {
      fileToUpload = _newSelectedVideo;
    } else {
      return;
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
          setState(() {
            _uploadedFileId = uploadResult['file_id'] as String?;
          });
        } else {
          final errorMessage = uploadResult['message'] ?? 'Failed to upload media';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error uploading media: ${e.toString()}'),
            backgroundColor: Colors.red,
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

  Future<void> _savePost() async {
    final updatedText = _textController.text.trim();
    
    // Basic validation
    if (updatedText.isEmpty && 
        _newSelectedImage == null && 
        _newSelectedVideo == null && 
        (widget.post.imageUrl == null || _mediaDeleted) &&
        (widget.post.videoUrl == null || _mediaDeleted)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Post content cannot be empty.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_selectedVisibility == 'circle' && _selectedCircleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a circle.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      // 1. Upload new media if any chosen
      if ((_newSelectedImage != null || _newSelectedVideo != null) &&
          _uploadedFileId == null) {
        await _uploadMedia();
        if (_uploadedFileId == null) {
          return; // Upload failed
        }
      }

      setState(() {
        _isLoading = true;
      });

      // 2. Prepare request fields
      final tagsList = _tagsController.text
          .split(',')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList();

      List<Map<String, dynamic>>? mediaPayload;
      if (_uploadedFileId != null) {
        final mediaType = _newSelectedImage != null ? 'image' : 'video';
        mediaPayload = [
          {'id': _uploadedFileId, 'type': mediaType}
        ];
      } else if (_mediaDeleted) {
        // If media was deleted and no new media was uploaded, pass empty list to clear
        mediaPayload = [];
      }

      // 3. Make API call
      final result = await _postService.editPost(
        widget.post.id,
        contentText: updatedText,
        visibility: _selectedVisibility,
        tags: tagsList,
        circleId: _selectedVisibility == 'circle' ? _selectedCircleId : null,
        media: mediaPayload,
      );

      if (mounted) {
        if (result['success'] == true) {
          // Trigger refresh of feeds
          context.read<PostFeedBloc>().add(const RefreshPostsEvent());

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Post updated successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        } else {
          final msg = result['message'] ?? 'Failed to update post';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(msg),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating post: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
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
        _newSelectedVideo = File(media.path);
        _newSelectedImage = null;
        _mediaDeleted = true;
        _uploadedFileId = null;
      });
    } else if (isImage) {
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
          _newSelectedImage = result['file'] as File;
          _newSelectedVideo = null;
          _mediaDeleted = true;
          _uploadedFileId = null;
        });
      }
    }
  }

  Future<void> _pickMedia() async {
    try {
      final XFile? media = await _picker.pickMedia(imageQuality: 100);
      if (media != null && mounted) {
        await _handleSelectedMedia(media);
      }
    } catch (e) {
      debugPrint('Error picking media: $e');
    }
  }

  bool _hasUnsavedChanges() {
    final textChanged = _textController.text != widget.post.content;
    final tagsChanged = _tagsController.text != widget.post.tags.join(', ');
    final visChanged = _selectedVisibility != (widget.post.visibility ?? 'public');
    final circleChanged = _selectedCircleId != widget.post.circleId;
    return textChanged || tagsChanged || visChanged || circleChanged || _mediaDeleted || _newSelectedImage != null || _newSelectedVideo != null;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth >= 600;
    final double previewHeight = isTablet ? 400 : (screenWidth * 0.75).clamp(220, 360);

    return FormDiscardBarrier(
      hasUnsavedChanges: _hasUnsavedChanges,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: SharedAppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.black87),
            onPressed: () => Navigator.maybePop(context),
          ),
          title: Text(
            'Edit Post',
            style: AppTypography.appBarTitle.bold.withColor(const Color(0xFF1A1A1A)),
          ),
          centerTitle: false,
          actions: [
            Container(
              margin: const EdgeInsets.only(right: 16),
              alignment: Alignment.center,
              child: InkWell(
                onTap: _isLoading ? null : _savePost,
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: _isLoading
                        ? null
                        : LinearGradient(
                            colors: [
                              AppColor.buttonbackgroundcolor,
                              AppColor.buttonbackgroundcolor.withValues(alpha: 0.8),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                    color: _isLoading ? Colors.grey.shade300 : null,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: _isLoading
                        ? null
                        : [
                            BoxShadow(
                              color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Text(
                          'Save',
                          style: AppTypography.button.bold.withColor(Colors.white),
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
                        margin: const EdgeInsets.symmetric(horizontal: 24),
                        child: UploadProgressPreviewCard(progress: uploadProgress),
                      );
                    }
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(AppColor.buttonbackgroundcolor),
                          strokeWidth: 3,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Saving changes...',
                          style: AppTypography.body.withColor(Colors.grey.shade600),
                        ),
                      ],
                    );
                  },
                ),
              )
            : SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Visibility Dropdown Selector
                            Row(
                              children: [
                                Text(
                                  'Visibility: ',
                                  style: AppTypography.titleSmall.bold.withColor(const Color(0xFF1A1A1A)),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey.shade300),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        value: _selectedVisibility,
                                        isExpanded: true,
                                        items: _visibilityOptions.map((opt) {
                                          return DropdownMenuItem<String>(
                                            value: opt,
                                            child: Text(
                                              opt.substring(0, 1).toUpperCase() + opt.substring(1),
                                              style: AppTypography.bodyMedium,
                                            ),
                                          );
                                        }).toList(),
                                        onChanged: (val) {
                                          if (val != null) {
                                            setState(() {
                                              _selectedVisibility = val;
                                              if (val == 'circle' && _userCircles.isEmpty) {
                                                _loadUserCircles();
                                              }
                                            });
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Circle Selector (Conditional)
                            if (_selectedVisibility == 'circle') ...[
                              if (_isLoadingCircles)
                                const Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 8),
                                    child: CircularProgressIndicator(),
                                  ),
                                )
                              else if (_userCircles.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  child: Text(
                                    'You have not joined any circles.',
                                    style: AppTypography.bodySmall.withColor(Colors.red),
                                  ),
                                )
                              else
                                Row(
                                  children: [
                                    Text(
                                      'Post to Circle: ',
                                      style: AppTypography.titleSmall.bold.withColor(const Color(0xFF1A1A1A)),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        decoration: BoxDecoration(
                                          border: Border.all(color: Colors.grey.shade300),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            value: _selectedCircleId,
                                            isExpanded: true,
                                            hint: const Text('Select a Circle'),
                                            items: _userCircles.map((circle) {
                                              return DropdownMenuItem<String>(
                                                value: circle.id,
                                                child: Text(
                                                  circle.name,
                                                  style: AppTypography.bodyMedium,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              );
                                            }).toList(),
                                            onChanged: (val) {
                                              setState(() {
                                                _selectedCircleId = val;
                                              });
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              const SizedBox(height: 16),
                            ],

                            // Content Input
                            TextField(
                              controller: _textController,
                              maxLines: null,
                              minLines: 4,
                              keyboardType: TextInputType.multiline,
                              maxLength: 5000,
                              decoration: InputDecoration(
                                hintText: "What's on your mind?",
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                                contentPadding: const EdgeInsets.all(12),
                              ),
                              style: AppTypography.bodyLarge.copyWith(
                                color: const Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Tags Input
                            TextField(
                              controller: _tagsController,
                              decoration: InputDecoration(
                                labelText: "Tags (comma separated)",
                                hintText: "e.g. updated, news, announcement",
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                                contentPadding: const EdgeInsets.all(12),
                              ),
                              style: AppTypography.bodyMedium,
                            ),
                            const SizedBox(height: 20),

                            // Media Previews
                            Text(
                              'Media Attachment',
                              style: AppTypography.titleSmall.bold.withColor(const Color(0xFF1A1A1A)),
                            ),
                            const SizedBox(height: 8),

                            // Case 1: Local New Image picked
                            if (_newSelectedImage != null)
                              _buildMediaPreviewContainer(
                                child: AspectRatio(
                                  aspectRatio: 4 / 5,
                                  child: Image.file(
                                    _newSelectedImage!,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                onRemove: () {
                                  setState(() {
                                    _newSelectedImage = null;
                                  });
                                },
                              )
                            // Case 2: Local New Video picked
                            else if (_newSelectedVideo != null)
                              _buildMediaPreviewContainer(
                                child: Container(
                                  width: double.infinity,
                                  height: previewHeight,
                                  color: Colors.black,
                                  child: const Center(
                                    child: Icon(
                                      Icons.play_circle_filled_rounded,
                                      color: Colors.white,
                                      size: 64,
                                    ),
                                  ),
                                ),
                                onRemove: () {
                                  setState(() {
                                    _newSelectedVideo = null;
                                  });
                                },
                              )
                            // Case 3: Existing image (not deleted)
                            else if (widget.post.imageUrl != null && !_mediaDeleted)
                              _buildMediaPreviewContainer(
                                child: Image.network(
                                  widget.post.imageUrl!,
                                  width: double.infinity,
                                  height: previewHeight,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    height: previewHeight,
                                    color: Colors.grey.shade100,
                                    child: const Center(child: Icon(Icons.broken_image)),
                                  ),
                                ),
                                onRemove: () {
                                  setState(() {
                                    _mediaDeleted = true;
                                  });
                                },
                              )
                            // Case 4: Existing video (not deleted)
                            else if (widget.post.videoUrl != null && !_mediaDeleted)
                              _buildMediaPreviewContainer(
                                child: Container(
                                  width: double.infinity,
                                  height: previewHeight,
                                  color: Colors.black,
                                  child: const Center(
                                    child: Icon(
                                      Icons.video_library_rounded,
                                      color: Colors.white,
                                      size: 64,
                                    ),
                                  ),
                                ),
                                onRemove: () {
                                  setState(() {
                                    _mediaDeleted = true;
                                  });
                                },
                              )
                            else
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(vertical: 24),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.shade200),
                                ),
                                child: Column(
                                  children: [
                                    Icon(Icons.photo_library_outlined, color: Colors.grey.shade400, size: 40),
                                    const SizedBox(height: 8),
                                    Text(
                                      'No media attached',
                                      style: AppTypography.bodySmall.withColor(Colors.grey.shade500),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    // Media upload/change bar
                    Container(
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: Colors.grey.shade200)),
                        color: Colors.white,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        children: [
                          IconButton(
                            icon: Icon(Icons.image_outlined, color: AppColor.buttonbackgroundcolor),
                            iconSize: 28,
                            onPressed: _pickMedia,
                            tooltip: 'Replace / Add Media',
                          ),
                          const Spacer(),
                          Text(
                            'Replace current media if desired',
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

  Widget _buildMediaPreviewContainer({required Widget child, required VoidCallback onRemove}) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            child,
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
                          statusText: 'Uploading media...',
                        ),
                  ),
                );
              },
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _isUploading ? null : onRemove,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(6),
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
    );
  }
}
