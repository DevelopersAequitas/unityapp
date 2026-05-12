import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/features/home/presentation/screens/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/features/highlights/presentation/screens/highlights_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:convert';

import 'package:unity/shared_widgets/shared_app_bar.dart';

class TestimonialFormScreen extends StatefulWidget {
  const TestimonialFormScreen({super.key});

  @override
  State<TestimonialFormScreen> createState() => _TestimonialFormScreenState();
}

class _TestimonialFormScreenState extends State<TestimonialFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _testimonialController = TextEditingController();
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();

  String? _selectedToUserId;
  String? _selectedMemberName;
  bool _isSubmitting = false;
  bool _isLoadingMembers = false;
  File? _selectedMedia;
  String? _uploadedMediaId; // Store the uploaded file ID
  bool _isUploadingImage = false;
  bool _showSearchResults = false;
  String? _currentUserId;
  final ImagePicker _imagePicker = ImagePicker();
  final ProfileService _profileService = ProfileService();

  // Members list - will be populated from API
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _filteredMembers = [];

  @override
  void initState() {
    super.initState();
    _filteredMembers = _members;
    _searchController.addListener(_filterMembers);
    _searchFocusNode.addListener(() {
      if (!_searchFocusNode.hasFocus) {
        // Delay hiding results to allow tap on list item
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) {
            setState(() {
              _showSearchResults = false;
            });
          }
        });
      } else {
        setState(() {
          _showSearchResults = true;
        });
      }
    });
    _loadMembers();
  }

  @override
  void dispose() {
    _testimonialController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _filterMembers() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      if (query.isEmpty) {
        _filteredMembers = _members;
      } else {
        _filteredMembers = _members.where((member) {
          final displayName =
              member['display_name']?.toString().toLowerCase() ?? '';
          final companyName =
              member['company_name']?.toString().toLowerCase() ?? '';
          return displayName.contains(query) || companyName.contains(query);
        }).toList();
      }
      if (_searchFocusNode.hasFocus) {
        _showSearchResults = true;
      }
    });
  }

  /// Get current user ID
  Future<String?> _getCurrentUserId() async {
    try {
      final apiService = ApiService();
      final response = await apiService.get('/auth/me', requiresAuth: true);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final userData = data['data'] ?? data;
        return userData['id']?.toString();
      }
    } catch (e) {
      // If fails, return null
    }
    return null;
  }

  /// Fetches members list from API
  /// Endpoint: GET https://peersunity.com/api/v1/members/names
  /// Filters out current user from the list
  Future<void> _loadMembers() async {
    setState(() {
      _isLoadingMembers = true;
    });

    try {
      // Verify user is authenticated
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          setState(() {
            _isLoadingMembers = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please Login Again To Continue'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Get current user ID to filter it out
      _currentUserId = await _getCurrentUserId();

      final apiService = ApiService();
      final response = await apiService.get('/members', requiresAuth: true);

      if (response.statusCode == 200 || response.statusCode == 201) {
        try {
          if (response.body.isEmpty) {
            throw Exception('Response body is empty');
          }

          final data = jsonDecode(response.body);

          // Extract items from response structure
          List<Map<String, dynamic>> members = [];

          if (data is Map<String, dynamic>) {
            // Handle structure: data.data.items (nested)
            if (data.containsKey('data') && data['data'] is Map) {
              final dataMap = data['data'] as Map<String, dynamic>;
              if (dataMap.containsKey('items') && dataMap['items'] is List) {
                members = List<Map<String, dynamic>>.from(dataMap['items']);
              }
            }
            // Fallback: direct items array
            else if (data.containsKey('items') && data['items'] is List) {
              members = List<Map<String, dynamic>>.from(data['items']);
            }
            // Fallback: direct data array
            else if (data.containsKey('data') && data['data'] is List) {
              members = List<Map<String, dynamic>>.from(data['data']);
            }
          } else if (data is List) {
            // Direct array response
            members = List<Map<String, dynamic>>.from(data);
          }

          if (mounted) {
            // Filter out current user
            final validMembers = members.where((member) {
              final memberId = member['id']?.toString() ?? '';
              return _currentUserId == null || memberId != _currentUserId;
            }).toList();

            setState(() {
              _members = validMembers;
              _filteredMembers = validMembers;
              _isLoadingMembers = false;
            });

            if (validMembers.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('No Members Found'),
                  backgroundColor: Colors.orange,
                ),
              );
            }
          }
        } catch (parseError) {
          if (mounted) {
            setState(() {
              _isLoadingMembers = false;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Error Parsing Response: ${parseError.toString()}',
                ),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } else {
        String errorMessage = 'Failed to load members';
        try {
          if (response.body.isNotEmpty) {
            final errorData = jsonDecode(response.body);
            errorMessage =
                errorData['message'] ??
                errorData['error'] ??
                'Failed to load members (Status: ${response.statusCode})';
          }
        } catch (e) {
          errorMessage =
              'Failed to load members (Status: ${response.statusCode})';
        }

        if (mounted) {
          setState(() {
            _isLoadingMembers = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingMembers = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error Loading Members: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _pickMedia() async {
    final mediaQuery = MediaQuery.of(context);
    final isSmallScreen = mediaQuery.size.width < 360;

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
                leading: Icon(
                  Icons.photo_library,
                  color: AppColor.buttonbackgroundcolor,
                  size: isSmallScreen ? 22.0 : 24.0,
                ),
                title: Text('Choose from Gallery', style: AppTypography.body),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: isSmallScreen ? 16.0 : 24.0,
                  vertical: isSmallScreen ? 8.0 : 12.0,
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.camera_alt,
                  color: AppColor.buttonbackgroundcolor,
                  size: isSmallScreen ? 22.0 : 24.0,
                ),
                title: Text('Take a Photo', style: AppTypography.body),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: isSmallScreen ? 16.0 : 24.0,
                  vertical: isSmallScreen ? 8.0 : 12.0,
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              SizedBox(height: isSmallScreen ? 4.0 : 8.0),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (image != null) {
        final file = File(image.path);
        final fileSize = await file.length();
        if (fileSize > 10 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('File Size Exceeds 10MB Limit'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }
        setState(() {
          _selectedMedia = file;
          _uploadedMediaId =
              null; // Reset uploaded ID when new image is selected
        });

        // Upload image immediately after selection
        await _uploadImage(file);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error Picking Image: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _uploadImage(File file) async {
    setState(() {
      _isUploadingImage = true;
    });

    try {
      final uploadResult = await _profileService.uploadFile(file);

      if (mounted) {
        if (uploadResult['success'] == true) {
          final fileId = uploadResult['file_id']?.toString();
          setState(() {
            _uploadedMediaId = fileId;
            _isUploadingImage = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Image Uploaded Successfully'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          setState(() {
            _isUploadingImage = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                uploadResult['message'] ?? 'Failed To Upload Image',
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploadingImage = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error uploading image: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedToUserId == null || _selectedToUserId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a member for Thank You To'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // Verify user is authenticated
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please Login Again To Continue'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Check if image is still uploading
      if (_selectedMedia != null && _isUploadingImage) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please wait for image upload to complete'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        setState(() {
          _isSubmitting = false;
        });
        return;
      }

      // Prepare request body for testimonials endpoint
      // The testimonial is automatically associated with the current user via token
      final body = {
        'to_user_id': _selectedToUserId,
        'content': _testimonialController.text.trim(),
        if (_uploadedMediaId != null && _uploadedMediaId!.isNotEmpty)
          'media_id': _uploadedMediaId,
      };

      // Call API - testimonial activity
      final apiService = ApiService();
      final response = await apiService.post(
        '/activities/testimonials',
        body: body,
        requiresAuth: true,
      );

      if (mounted) {
        if (response.statusCode == 200 || response.statusCode == 201) {
          // Clear the form fields (if any additional state needs reset, add here)
          _testimonialController.clear();
          setState(() {
            _selectedToUserId = null;
            _selectedMemberName = null;
            _uploadedMediaId = null;
            _selectedMedia = null;
          });

          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Testimonial submitted successfully!'),
              backgroundColor: Colors.green,
            ),
          );

          // Get root navigator context before closing (for triggering coin refresh)
          final rootNavigator = Navigator.of(context, rootNavigator: true);
          final rootContext = rootNavigator.context;

          // Close the form
          Navigator.pop(context, true);

          // After closing, refresh coins (BlocListener will show the appropriate coin popup)
          WidgetsBinding.instance.addPostFrameCallback((_) {
            try {
              if (rootContext.mounted) {
                rootContext.read<CoinBloc>().add(const RefreshCoinsEvent());
              }
            } catch (e) {
              // Ignore errors
            }
          });
        } else {
          String errorMessage = 'Failed to submit testimonial';
          try {
            if (response.body.isNotEmpty) {
              final errorData = jsonDecode(response.body);
              errorMessage =
                  errorData['message'] ??
                  errorData['error'] ??
                  'Failed to submit testimonial (Status: ${response.statusCode})';
            }
          } catch (e) {
            errorMessage =
                'Failed to submit testimonial (Status: ${response.statusCode})';
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error submitting testimonial: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;
    final isTablet = width > 600;
    final isSmallScreen = width < 360;
    final isVerySmallScreen = width < 340;
    final horizontalPadding = isTablet
        ? 24.0
        : (isVerySmallScreen ? 8.0 : (isSmallScreen ? 12.0 : 16.0));
    final verticalPadding = isSmallScreen ? 12.0 : 20.0;
    final headerFontSize = isSmallScreen ? 16.0 : (isTablet ? 20.0 : 18.0);
    final bodyFontSize = isSmallScreen ? 12.0 : (isTablet ? 14.0 : 13.0);

    return Scaffold(
      backgroundColor: AppColor.background,
      appBar: SharedAppBar(
        title: Text('Write a Testimonial'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColor.borderLight),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: verticalPadding,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isTablet ? 600 : double.infinity,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Thank You To Section
                  _buildSectionHeader(
                    'Thank You To',
                    Icons.person_outline,
                    isSmallScreen,
                    isTablet,
                  ),
                  SizedBox(height: isSmallScreen ? 8.0 : 12.0),
                  _buildThankYouToDropdown(isSmallScreen, isTablet),
                  SizedBox(height: isSmallScreen ? 16.0 : 24.0),

                  // Testimonial Text Area
                  _buildSectionHeader(
                    'Your Testimonial',
                    Icons.edit_note,
                    isSmallScreen,
                    isTablet,
                  ),
                  SizedBox(height: isSmallScreen ? 8.0 : 12.0),
                  _buildTextArea(
                    controller: _testimonialController,
                    hint: 'Example: "Amitabh helped me close 2 big deals by…"',
                    isSmallScreen: isSmallScreen,
                    isTablet: isTablet,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter testimonial';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: isSmallScreen ? 16.0 : 24.0),

                  // Media Section
                  _buildSectionHeader(
                    'Add Media (Optional)',
                    Icons.image_outlined,
                    isSmallScreen,
                    isTablet,
                  ),
                  SizedBox(height: isSmallScreen ? 8.0 : 12.0),
                  _buildMediaUploadArea(isSmallScreen, isTablet),
                  if (_isUploadingImage)
                    Container(
                      margin: EdgeInsets.only(top: isSmallScreen ? 8.0 : 12.0),
                      padding: EdgeInsets.all(isSmallScreen ? 10.0 : 12.0),
                      decoration: BoxDecoration(
                        color: AppColor.primaryUltraLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColor.buttonbackgroundcolor.withValues(
                            alpha: 0.3,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: isSmallScreen ? 14.0 : 16.0,
                            height: isSmallScreen ? 14.0 : 16.0,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColor.buttonbackgroundcolor,
                              ),
                            ),
                          ),
                          SizedBox(width: isSmallScreen ? 8.0 : 12.0),
                          Flexible(
                            child: Text(
                              'Uploading image...',
                              style: AppTypography.caption.medium.withColor(
                                AppColor.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_uploadedMediaId != null && !_isUploadingImage)
                    Container(
                      margin: EdgeInsets.only(top: isSmallScreen ? 8.0 : 12.0),
                      padding: EdgeInsets.all(isSmallScreen ? 10.0 : 12.0),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.green.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.green.shade700,
                            size: isSmallScreen ? 18.0 : 20.0,
                          ),
                          SizedBox(width: isSmallScreen ? 8.0 : 12.0),
                          Flexible(
                            child: Text(
                              'Image uploaded successfully',
                              style: AppTypography.caption.semiBold.withColor(
                                Colors.green.shade700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  SizedBox(height: isSmallScreen ? 24.0 : 32.0),

                  // Submit Button
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        isSmallScreen ? 12.0 : 16.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColor.buttonbackgroundcolor.withValues(
                            alpha: 0.25,
                          ),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.buttonbackgroundcolor,
                          padding: EdgeInsets.symmetric(
                            vertical: isSmallScreen ? 14.0 : 16.0,
                            horizontal: isSmallScreen ? 12.0 : 16.0,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              isSmallScreen ? 12.0 : 16.0,
                            ),
                          ),
                          elevation: 0,
                        ),
                        onPressed: (_isSubmitting || _isUploadingImage)
                            ? null
                            : _handleSubmit,
                        child: _isSubmitting
                            ? SizedBox(
                                height: isSmallScreen ? 20.0 : 22.0,
                                width: isSmallScreen ? 20.0 : 22.0,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.send,
                                    color: Colors.white,
                                    size: isSmallScreen ? 18.0 : 20.0,
                                  ),
                                  SizedBox(width: isSmallScreen ? 6.0 : 8.0),
                                  Text(
                                    'Submit Testimonial',
                                    style: AppTypography.button,
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      // bottomNavigationBar: BottomNavBar(
      //   currentIndex: 3,
      //   onTap: (index) {
      //     switch (index) {
      //       case 0:
      //         Navigator.pushReplacement(
      //           context,
      //           MaterialPageRoute(builder: (context) => const HomeScreen()),
      //         );
      //         break;
      //       case 1:
      //         Navigator.pushReplacement(
      //           context,
      //           MaterialPageRoute(builder: (context) => const MyConnectionsScreen()),
      //         );
      //         break;
      //       case 2:
      //         Navigator.push(
      //           context,
      //           MaterialPageRoute(builder: (context) => const CreatePostScreen()),
      //         );
      //         break;
      //       case 3:
      //         Navigator.pushReplacement(
      //           context,
      //           MaterialPageRoute(builder: (context) => const MyActivityScreen()),
      //         );
      //         break;
      //       case 4:
      //         Navigator.pushReplacement(
      //           context,
      //           MaterialPageRoute(
      //             builder: (context) => const HighlightsScreen(),
      //           ),
      //         );
      //         break;
      //     }
      //   },
      // ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    IconData icon,
    bool isSmallScreen,
    bool isTablet,
  ) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(isSmallScreen ? 6.0 : 8.0),
          decoration: BoxDecoration(
            color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: isSmallScreen ? 18.0 : (isTablet ? 22.0 : 20.0),
            color: AppColor.buttonbackgroundcolor,
          ),
        ),
        SizedBox(width: isSmallScreen ? 8.0 : 12.0),
        Flexible(
          child: Text(
            title,
            style: AppTypography.titleSmall.bold,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildThankYouToDropdown(bool isSmallScreen, bool isTablet) {
    final isVerySmallScreen = MediaQuery.of(context).size.width < 340;
    final fontSize = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 15.0);
    final borderRadius = isSmallScreen ? 12.0 : 16.0;
    final padding = isVerySmallScreen
        ? 10.0
        : (isSmallScreen ? 12.0 : (isTablet ? 20.0 : 18.0));
    final iconSize = isVerySmallScreen ? 18.0 : (isSmallScreen ? 20.0 : 24.0);

    if (_isLoadingMembers) {
      return Container(
        padding: EdgeInsets.all(isSmallScreen ? 14.0 : 18.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: AppColor.borderLight),
        ),
        child: Row(
          children: [
            SizedBox(
              width: isSmallScreen ? 18.0 : 20.0,
              height: isSmallScreen ? 18.0 : 20.0,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColor.buttonbackgroundcolor,
                ),
              ),
            ),
            SizedBox(width: isSmallScreen ? 8.0 : 12.0),
            Flexible(
              child: Text(
                'Loading Members...',
                style: AppTypography.body.withColor(AppColor.textSecondary),
              ),
            ),
          ],
        ),
      );
    }

    if (_members.isEmpty) {
      return Container(
        padding: EdgeInsets.all(isSmallScreen ? 16.0 : 20.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: AppColor.borderLight),
        ),
        child: Column(
          children: [
            Icon(
              Icons.people_outline,
              size: isSmallScreen ? 40.0 : 48.0,
              color: AppColor.iconSecondary,
            ),
            SizedBox(height: isSmallScreen ? 8.0 : 12.0),
            Text(
              'No members found',
              style: AppTypography.body.medium.withColor(
                AppColor.textSecondary,
              ),
            ),
            SizedBox(height: isSmallScreen ? 8.0 : 12.0),
            TextButton.icon(
              onPressed: _loadMembers,
              icon: Icon(Icons.refresh, size: isSmallScreen ? 16.0 : 18.0),
              label: Text('Retry', style: AppTypography.body),
              style: TextButton.styleFrom(
                foregroundColor: AppColor.buttonbackgroundcolor,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _searchController,
          focusNode: _searchFocusNode,
          style: AppTypography.input.withColor(AppColor.textPrimary),
          decoration: InputDecoration(
            hintText: _selectedMemberName ?? 'Search member to thank',
            hintStyle: AppTypography.inputHint.withColor(AppColor.textTertiary),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(borderRadius),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(borderRadius),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(borderRadius),
              borderSide: const BorderSide(
                color: AppColor.buttonbackgroundcolor,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(borderRadius),
              borderSide: const BorderSide(color: AppColor.error),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(borderRadius),
              borderSide: const BorderSide(color: AppColor.error, width: 2),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: EdgeInsets.symmetric(
              horizontal: padding,
              vertical: padding,
            ),
            prefixIcon: Icon(
              Icons.search,
              color: AppColor.iconSecondary,
              size: iconSize,
            ),
            suffixIcon: _selectedMemberName != null
                ? IconButton(
                    icon: Icon(
                      Icons.clear,
                      color: AppColor.iconSecondary,
                      size: iconSize,
                    ),
                    onPressed: () {
                      setState(() {
                        _searchController.clear();
                        _selectedToUserId = null;
                        _selectedMemberName = null;
                        _filteredMembers = _members;
                        _showSearchResults = false;
                      });
                    },
                  )
                : Icon(
                    Icons.person,
                    color: AppColor.iconSecondary,
                    size: iconSize,
                  ),
          ),
          validator: (value) {
            if (_selectedToUserId == null || _selectedToUserId!.isEmpty) {
              return 'Please select a member';
            }
            return null;
          },
          onTap: () {
            setState(() {
              if (_selectedMemberName != null &&
                  _searchController.text == _selectedMemberName) {
                // Clear the field when tapping to search for a different member
                _searchController.clear();
                _filteredMembers = _members;
              } else if (_searchController.text.isEmpty) {
                _filteredMembers = _members;
              }
              _showSearchResults = true;
            });
          },
        ),
        if (_showSearchResults && _filteredMembers.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            constraints: const BoxConstraints(maxHeight: 200),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: AppColor.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _filteredMembers.length,
              itemBuilder: (context, index) {
                final member = _filteredMembers[index];
                final displayName =
                    member['display_name']?.toString() ?? 'Unknown';
                final userId = member['id']?.toString() ?? '';

                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedToUserId = userId;
                      _selectedMemberName = displayName;
                      _searchController.text = displayName;
                      _showSearchResults = false;
                      _searchFocusNode.unfocus();
                    });
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: padding,
                      vertical: isSmallScreen ? 12.0 : 14.0,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: AppColor.borderLight.withValues(alpha: 0.5),
                          width: index < _filteredMembers.length - 1 ? 1 : 0,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        // Profile Picture
                        Container(
                          width: isSmallScreen ? 40.0 : 48.0,
                          height: isSmallScreen ? 40.0 : 48.0,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColor.borderLight,
                          ),
                          child:
                              member['profile_photo_url'] != null &&
                                  member['profile_photo_url']
                                      .toString()
                                      .isNotEmpty
                              ? ClipOval(
                                  child: Image.network(
                                    member['profile_photo_url'].toString(),
                                    width: isSmallScreen ? 40.0 : 48.0,
                                    height: isSmallScreen ? 40.0 : 48.0,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Icon(
                                        Icons.person,
                                        size: isSmallScreen ? 24.0 : 28.0,
                                        color: AppColor.iconSecondary,
                                      );
                                    },
                                  ),
                                )
                              : Icon(
                                  Icons.person,
                                  size: isSmallScreen ? 24.0 : 28.0,
                                  color: AppColor.iconSecondary,
                                ),
                        ),
                        SizedBox(width: isSmallScreen ? 12.0 : 16.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                displayName,
                                style: AppTypography.body.semiBold.withColor(
                                  AppColor.textPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (member['company_name'] != null &&
                                  member['company_name'].toString().isNotEmpty)
                                Padding(
                                  padding: EdgeInsets.only(
                                    top: isSmallScreen ? 2.0 : 4.0,
                                  ),
                                  child: Text(
                                    member['company_name'].toString(),
                                    style: AppTypography.caption.withColor(
                                      AppColor.textSecondary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        if (_showSearchResults &&
            _filteredMembers.isEmpty &&
            _searchController.text.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: EdgeInsets.all(padding),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: AppColor.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              'No members found',
              style: AppTypography.body.withColor(AppColor.textSecondary),
            ),
          ),
      ],
    );
  }

  Widget _buildTextArea({
    required TextEditingController controller,
    required String hint,
    required bool isSmallScreen,
    required bool isTablet,
    String? Function(String?)? validator,
  }) {
    final borderRadius = isSmallScreen ? 12.0 : 16.0;
    final padding = isSmallScreen ? 14.0 : (isTablet ? 20.0 : 18.0);
    final maxLines = isSmallScreen ? 6 : (isTablet ? 10 : 8);

    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: AppTypography.input.withColor(AppColor.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTypography.inputHint.withColor(AppColor.textTertiary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(color: AppColor.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(color: AppColor.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: const BorderSide(
            color: AppColor.buttonbackgroundcolor,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: const BorderSide(color: AppColor.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: const BorderSide(color: AppColor.error, width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: EdgeInsets.all(padding),
      ),
      validator: validator,
    );
  }

  Widget _buildMediaUploadArea(bool isSmallScreen, bool isTablet) {
    final borderRadius = isSmallScreen ? 12.0 : 16.0;
    final height = isSmallScreen ? 140.0 : (isTablet ? 220.0 : 180.0);
    final iconSize = isSmallScreen ? 32.0 : (isTablet ? 48.0 : 40.0);
    final iconPadding = isSmallScreen ? 12.0 : (isTablet ? 20.0 : 16.0);
    final titleFontSize = isSmallScreen ? 13.0 : (isTablet ? 16.0 : 15.0);
    final subtitleFontSize = isSmallScreen ? 11.0 : 12.0;
    final closeButtonSize = isSmallScreen ? 18.0 : 20.0;
    final closeButtonPadding = isSmallScreen ? 6.0 : 10.0;

    return InkWell(
      onTap: _pickMedia,
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(
            color: AppColor.borderLight,
            width: 2,
            style: BorderStyle.solid,
          ),
        ),
        child: _selectedMedia != null
            ? Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(borderRadius - 2),
                    child: Image.file(
                      _selectedMedia!,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: closeButtonPadding,
                    right: closeButtonPadding,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: Icon(
                          Icons.close,
                          color: Colors.white,
                          size: closeButtonSize,
                        ),
                        padding: EdgeInsets.all(closeButtonPadding),
                        constraints: BoxConstraints(),
                        onPressed: () {
                          setState(() {
                            _selectedMedia = null;
                            _uploadedMediaId = null;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.all(iconPadding),
                    decoration: BoxDecoration(
                      color: AppColor.primaryUltraLight,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.add_photo_alternate,
                      size: iconSize,
                      color: AppColor.buttonbackgroundcolor,
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 8.0 : 12.0),
                  Text(
                    'Tap to add media',
                    style: AppTypography.body.medium.withColor(
                      AppColor.textSecondary,
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 2.0 : 4.0),
                  Text(
                    'Photo or image',
                    style: AppTypography.caption.withColor(
                      AppColor.textTertiary,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
