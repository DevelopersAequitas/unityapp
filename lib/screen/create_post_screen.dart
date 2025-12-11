import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/screen/community_feed_screen.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/api_service.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _linkController = TextEditingController();
  PostType _selectedType = PostType.text;
  File? _selectedImage;
  File? _selectedVideo;
  LinkPreview? _linkPreview;
  bool _isLoading = false;
  bool _isUploading = false;
  String? _uploadedFileId;
  String? _uploadProgressMessage;

  final ImagePicker _picker = ImagePicker();
  final ProfileService _profileService = ProfileService();
  final AuthStorage _authStorage = AuthStorage();
  final ApiService _apiService = ApiService();

  @override
  void dispose() {
    _textController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  Future<void> _showImageSourceDialog() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library, color: AppColor.buttonbackgroundcolor),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: AppColor.buttonbackgroundcolor),
                title: const Text('Take a Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              const SizedBox(height: 8),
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
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
          _selectedType = PostType.image;
          _selectedVideo = null;
          _linkPreview = null;
          _uploadedFileId = null; // Reset uploaded file ID when new media is selected
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: $e')),
        );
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
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.video_library, color: AppColor.buttonbackgroundcolor),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickVideo(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.videocam, color: AppColor.buttonbackgroundcolor),
                title: const Text('Record Video'),
                onTap: () {
                  Navigator.pop(context);
                  _pickVideo(ImageSource.camera);
                },
              ),
              const SizedBox(height: 8),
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
          _selectedType = PostType.video;
          _selectedImage = null;
          _linkPreview = null;
          _uploadedFileId = null; // Reset uploaded file ID when new media is selected
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking video: $e')),
        );
      }
    }
  }

  void _previewLink() {
    final url = _linkController.text.trim();
    if (url.isEmpty) return;

    setState(() {
      _linkPreview = LinkPreview(
        url: url,
        title: 'Link Preview',
        siteName: Uri.parse(url).host.toUpperCase(),
        description: 'Click to view',
      );
      _selectedType = PostType.link;
      _selectedImage = null;
      _selectedVideo = null;
    });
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
            _uploadProgressMessage = 'Upload complete!';
          });
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(uploadResult['message'] ?? 'Media uploaded successfully'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        } else {
          final errorMessage = uploadResult['message'] ?? 'Failed to upload media';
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
            content: Text('Error uploading media: ${e.toString()}'),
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
    // Get content from text field - get raw text first, then trim
    final rawContent = _textController.text;
    final contentText = rawContent.trim();
    
    // Debug: Check what we have
    print('=== POST CREATION START ===');
    print('Raw content: "$rawContent"');
    print('Trimmed content: "$contentText"');
    print('Content length (raw): ${rawContent.length}');
    print('Content length (trimmed): ${contentText.length}');
    
    // Check if there's any content (text, image, video, or link)
    if (contentText.isEmpty &&
        _selectedImage == null &&
        _selectedVideo == null &&
        _linkPreview == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add some content')),
      );
      return;
    }

    // If there's media selected but not uploaded yet, upload it first
    if ((_selectedImage != null || _selectedVideo != null) && _uploadedFileId == null) {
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
              content: Text('Please login again to continue'),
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
      // API requires 'content' field to always be present with the actual text content
      // Ensure content is always sent, even if empty (API might require the field to exist)
      final requestBody = <String, dynamic>{
        'content': contentText.isNotEmpty ? contentText : '', // Always send content field
      };

      // Debug: Print what we're sending
      print('=== POST CREATION DEBUG ===');
      print('Content text: "$contentText"');
      print('Content length: ${contentText.length}');
      print('Content isEmpty: ${contentText.isEmpty}');
      print('Has image: ${_selectedImage != null}');
      print('Has video: ${_selectedVideo != null}');
      print('Uploaded file ID: $_uploadedFileId');
      print('Request body: $requestBody');

      // MUST send media_id if image or video is selected
      if (_selectedImage != null || _selectedVideo != null) {
        if (_uploadedFileId == null) {
          // This shouldn't happen as we upload before creating post, but just in case
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Please upload the media first'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }
        requestBody['media_id'] = _uploadedFileId;
        print('Including media_id: $_uploadedFileId');
      }

      // Debug: Print full request body
      print('Request body: $requestBody');

      // Create post via API endpoint
      final response = await _apiService.post(
        '/posts',
        body: requestBody,
        requiresAuth: true,
      );

      // Debug: Print response
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (mounted) {
        if (response.statusCode == 200 || response.statusCode == 201) {
          // Post created successfully
          setState(() {
            _isLoading = false;
          });

          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _uploadedFileId != null 
                  ? 'Post created successfully with media!' 
                  : 'Post created successfully!'
              ),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          // Handle API error
          try {
            final errorData = jsonDecode(response.body);
            final errorMessage = errorData['message'] ?? 
                               errorData['error'] ?? 
                               errorData['errors']?.toString() ??
                               'Failed to create post';
            
            // Debug: Print detailed error
            print('Error response: $errorData');
            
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
            // If JSON parsing fails, show raw response
            setState(() {
              _isLoading = false;
            });
            
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error: ${response.body}'),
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
            content: Text('Error creating post: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Create Post',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
        ),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _createPost,
            child: Text(
              'Post',
              style: TextStyle(
                color: _isLoading
                    ? Colors.grey
                    : AppColor.buttonbackgroundcolor,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User profile
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundImage: AssetImage('assets/unity.png'),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'You',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Text input
                  TextField(
                    controller: _textController,
                    maxLines: 8,
                    decoration: InputDecoration(
                      hintText: "What's on your mind?",
                      border: InputBorder.none,
                      hintStyle: TextStyle(color: Colors.grey.shade400),
                    ),
                    style: const TextStyle(fontSize: 16),
                  ),

                  // Media preview
                  if (_selectedImage != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              _selectedImage!,
                              width: double.infinity,
                              height: 300,
                              fit: BoxFit.cover,
                            ),
                          ),
                          // Upload status overlay
                          if (_isUploading)
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const CircularProgressIndicator(
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                      const SizedBox(height: 12),
                                      if (_uploadProgressMessage != null)
                                        Text(
                                          _uploadProgressMessage!,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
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
                              top: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.check_circle, color: Colors.white, size: 16),
                                    SizedBox(width: 4),
                                    Text(
                                      'Uploaded',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: IconButton(
                              icon: const Icon(Icons.close, color: Colors.white),
                              onPressed: () {
                                setState(() {
                                  _selectedImage = null;
                                  _selectedType = PostType.text;
                                  _uploadedFileId = null;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                  if (_selectedVideo != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: double.infinity,
                              height: 300,
                              color: Colors.black,
                              child: const Center(
                                child: Icon(
                                  Icons.play_circle_outline,
                                  color: Colors.white,
                                  size: 60,
                                ),
                              ),
                            ),
                          ),
                          // Upload status overlay
                          if (_isUploading)
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.7),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const CircularProgressIndicator(
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                      const SizedBox(height: 12),
                                      if (_uploadProgressMessage != null)
                                        Text(
                                          _uploadProgressMessage!,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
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
                              top: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.check_circle, color: Colors.white, size: 16),
                                    SizedBox(width: 4),
                                    Text(
                                      'Uploaded',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: IconButton(
                              icon: const Icon(Icons.close, color: Colors.white),
                              onPressed: () {
                                setState(() {
                                  _selectedVideo = null;
                                  _selectedType = PostType.text;
                                  _uploadedFileId = null;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                  if (_linkPreview != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(12),
                                bottomLeft: Radius.circular(12),
                              ),
                            ),
                            child: const Icon(Icons.link),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _linkPreview!.siteName ?? '',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _linkPreview!.title,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              setState(() {
                                _linkPreview = null;
                                _linkController.clear();
                                _selectedType = PostType.text;
                              });
                            },
                          ),
                        ],
                      ),
                    ),

                  // Link input
                  if (_selectedType == PostType.link || _linkPreview == null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: TextField(
                        controller: _linkController,
                        decoration: InputDecoration(
                          hintText: 'Paste link here',
                          prefixIcon: const Icon(Icons.link),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.check),
                            onPressed: _previewLink,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        keyboardType: TextInputType.url,
                      ),
                    ),

                  // Action buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildActionButton(
                        icon: Icons.image,
                        label: 'Photo',
                        onTap: _showImageSourceDialog,
                      ),
                      _buildActionButton(
                        icon: Icons.videocam,
                        label: 'Video',
                        onTap: _showVideoSourceDialog,
                      ),
                      _buildActionButton(
                        icon: Icons.link,
                        label: 'Link',
                        onTap: () {
                          setState(() {
                            _selectedType = PostType.link;
                            _selectedImage = null;
                            _selectedVideo = null;
                            _uploadedFileId = null;
                          });
                        },
                      ),
                    ],
                  ),
                  
                  // Upload button for media (if media is selected but not uploaded)
                  if ((_selectedImage != null || _selectedVideo != null) && 
                      _uploadedFileId == null && 
                      !_isUploading)
                    Container(
                      margin: const EdgeInsets.only(top: 16),
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _uploadMedia,
                        icon: const Icon(Icons.cloud_upload, color: Colors.white),
                        label: const Text(
                          'Upload Media',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.buttonbackgroundcolor,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColor.buttonbackgroundcolor),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: AppColor.buttonbackgroundcolor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

