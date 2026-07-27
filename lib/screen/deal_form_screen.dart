import 'dart:async';

import 'package:unity/core/constants/api_endpoints.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/services/firebase_analytics_service.dart';
import 'package:unity/widgets/business_deal_creative_card.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:unity/widgets/form_discard_barrier.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';

class DealFormScreen extends StatefulWidget {
  const DealFormScreen({super.key});

  @override
  State<DealFormScreen> createState() => _DealFormScreenState();
}

class _DealFormScreenState extends State<DealFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dealAmountController = TextEditingController();
  final _commentController = TextEditingController();
  final _searchController = TextEditingController();

  final GlobalKey _cardKey = GlobalKey();
  bool _isUploadingCreative = false;
  Map<String, dynamic>? _currentUserProfile;

  DateTime? _selectedDate;
  String? _selectedToUserId;
  String? _selectedBusinessType;
  bool _isSubmitting = false;
  bool _isLoadingMembers = false;

  // Members list - initialized instantly from the shared in-memory/fallback cache
  List<Map<String, dynamic>> _members =
      MembersCacheService.instance.cachedMembers;

  // Business type options
  final List<String> _businessTypes = ['new', 'repeat'];

  @override
  void initState() {
    super.initState();
    _loadMembers();
    _loadCurrentUserProfile();
    _dealAmountController.addListener(_onAmountChanged);
    FirebaseAnalyticsService.logScreenView(screenName: 'DealFormScreen');
  }

  void _onAmountChanged() {
    setState(() {});
  }

  Future<void> _loadCurrentUserProfile() async {
    try {
      final profile = await MembersCacheService.instance
          .getCurrentUserProfile();
      if (mounted) {
        setState(() {
          _currentUserProfile = profile;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _dealAmountController.removeListener(_onAmountChanged);
    _dealAmountController.dispose();
    _commentController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Fetches members list from API
  Future<void> _loadMembers() async {
    setState(() {
      _isLoadingMembers = true;
    });

    try {
      final validMembers = await MembersCacheService.instance.getMembers();

      if (mounted) {
        setState(() {
          _members = validMembers;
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

  Future<void> _selectDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(2000),
      lastDate:
          now, // Only allow current date and previous dates (no future dates)
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColor.buttonbackgroundcolor,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _uploadActivityCreative({
    required String activityId,
    required String postId,
    required File creativeImage,
  }) async {
    final authStorage = AuthStorage();
    final token = await authStorage.getToken();
    if (token == null || token.isEmpty) return;

    // Use the correct endpoint for activity creatives
    final uri = Uri.parse('${ApiEndpoints.baseUrl}/activity-creatives');
    try {
      final request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';

      request.fields['activity_type'] = 'BusinessDeal';
      request.fields['activity_id'] = activityId;
      request.fields['post_id'] = postId;
      request.fields['title'] = 'Business Deal Creative';
      request.fields['description'] = 'Creative generated from Flutter';
      request.fields['meta[template]'] = 'requirement_creative';
      request.fields['meta[source]'] = 'flutter';
      request.fields['media_type'] = 'image';

      final fileBytes = await creativeImage.readAsBytes();
      final fileName = creativeImage.path.split('/').last;
      request.files.add(
        http.MultipartFile.fromBytes(
          'creative_image',
          fileBytes,
          filename: fileName,
          contentType: http.MediaType('image', 'png'),
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      if (response.statusCode == 200 || response.statusCode == 201) {
        // Upload succeeded – nothing else to do here
        return;
      } else {
        // Show an error to the user for debugging
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Creative upload failed: ${response.statusCode}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Creative upload error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _captureAndSubmitDeal() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please Select Deal Date'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedToUserId == null || _selectedToUserId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please Select A Member For Thank You To'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedBusinessType == null || _selectedBusinessType!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please Select Business Type'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final dealAmount = double.tryParse(_dealAmountController.text.trim());
    if (dealAmount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid deal amount'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (AccessControlService.isFreePeer) {
      Navigator.pop(context, true);
      Navigator.push(context, SubscriptionScreen.route());
      return;
    }

    setState(() {
      _isSubmitting = true;
      _isUploadingCreative = true;
    });

    File? capturedImageFile;
    String? mediaFileId;

    try {
      final RenderRepaintBoundary? boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;

      if (boundary != null) {
        await Future.delayed(const Duration(milliseconds: 100));
        final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

        if (byteData != null) {
          final buffer = byteData.buffer.asUint8List();
          final directory = await getTemporaryDirectory();
          final String fileName =
              'Business_Deal_Card_${DateTime.now().millisecondsSinceEpoch}.png';
          final imagePath = '${directory.path}/$fileName';
          final imageFile = File(imagePath);
          await imageFile.writeAsBytes(buffer);
          capturedImageFile = imageFile;

          final profileService = ProfileService();
          final uploadResult = await profileService.uploadFile(imageFile);
          if (uploadResult['success'] == true) {
            mediaFileId = uploadResult['file_id']?.toString();
          }
        }
      }
    } catch (_) {}

    try {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();
      if (token == null || token.isEmpty) {
        setState(() {
          _isSubmitting = false;
          _isUploadingCreative = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please Login Again To Continue'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      final formattedDate = DateFormat('yyyy-MM-dd').format(_selectedDate!);
      final body = {
        'to_user_id': _selectedToUserId,
        'deal_date': formattedDate,
        'deal_amount': dealAmount,
        'business_type': _selectedBusinessType,
        'comment': _commentController.text.trim(),
      };

      if (mediaFileId != null) {
        body['media'] = [
          {'file_id': mediaFileId},
        ];
        body['media_file_ids'] = [mediaFileId];
        body['media_file_id'] = mediaFileId;
        body['media_type'] = 'image';
      }

      final apiService = ApiService();
      final response = await apiService.post(
        '/activities/business-deals',
        body: body,
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        final payload = responseData['data'] ?? responseData;
        final activityId =
            payload['id']?.toString() ??
            payload['activity_id']?.toString() ??
            '';
        final postId = payload['post_id']?.toString() ?? '';

        if (capturedImageFile != null &&
            activityId.isNotEmpty &&
            postId.isNotEmpty) {
          await _uploadActivityCreative(
            activityId: activityId,
            postId: postId,
            creativeImage: capturedImageFile,
          );
        }

        if (mounted) {
          FirebaseAnalyticsService.logEvent(
            name: 'submit_deal_success',
            parameters: {
              'deal_with_user_id': _selectedToUserId ?? '',
              'deal_amount': dealAmount,
              'business_type': _selectedBusinessType ?? '',
            },
          );

          _dealAmountController.clear();
          _commentController.clear();
          _searchController.clear();
          setState(() {
            _selectedDate = null;
            _selectedToUserId = null;
            _selectedBusinessType = null;
          });

          if (AccessControlService.isFreePeer) {
            Navigator.pop(context, true);
            Navigator.push(context, SubscriptionScreen.route());
          } else {
            Navigator.pop(context, true);
          }

          WidgetsBinding.instance.addPostFrameCallback((_) {
            try {
              final rootNavigator = Navigator.of(context, rootNavigator: true);
              final rootContext = rootNavigator.context;
              if (rootContext.mounted) {
                rootContext.read<CoinBloc>().add(const RefreshCoinsEvent());
                rootContext.read<ProfileBloc>().add(
                  const LoadProfileEvent(isOwnProfile: true),
                );
              }
            } catch (_) {}
          });
        }
      } else {
        String errorMessage = 'Failed to submit deal';
        try {
          if (response.body.isNotEmpty) {
            final errorData = jsonDecode(response.body);
            errorMessage =
                errorData['message'] ??
                errorData['error'] ??
                'Failed to submit deal (Status: ${response.statusCode})';
          }
        } catch (_) {}
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error submitting deal: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _isUploadingCreative = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormDiscardBarrier(
      hasUnsavedChanges: () =>
          _dealAmountController.text.trim().isNotEmpty ||
          _commentController.text.trim().isNotEmpty ||
          _selectedDate != null ||
          _selectedToUserId != null ||
          _selectedBusinessType != null,
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: SharedAppBar(elevation: 0, titleText: 'Add Business Deal'),

        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Thank You To Dropdown
                _buildSectionHeader('Thank You To'),
                const SizedBox(height: 8),
                _buildThankYouToDropdown(),
                const SizedBox(height: 16),

                // Deal Date
                _buildSectionHeader('Deal Date'),
                const SizedBox(height: 8),
                _buildDateField(),
                const SizedBox(height: 16),

                // Deal Amount
                _buildSectionHeader('Deal Amount'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _dealAmountController,
                  hint: 'Enter deal amount (e.g., 250000.00)',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter deal amount';
                    }
                    final amount = double.tryParse(value);
                    if (amount == null || amount <= 0) {
                      return 'Please enter a valid amount';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Business Type Dropdown
                _buildSectionHeader('Business Type'),
                const SizedBox(height: 8),
                _buildBusinessTypeDropdown(),
                const SizedBox(height: 16),

                // Comment
                _buildSectionHeader('Comment'),
                const SizedBox(height: 8),
                _buildTextArea(
                  controller: _commentController,
                  hint:
                      'Enter comment about the deal (e.g., Closed CRM implementation project from the earlier referral.)',
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter comment';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Completed Business Deal Card Preview
                _buildSectionHeader('Completed Business Deal Card Preview'),
                const SizedBox(height: 8),
                _buildCreativeCardPreview(),
                const SizedBox(height: 24),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.buttonbackgroundcolor,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: (_isSubmitting || _isUploadingCreative)
                        ? null
                        : _captureAndSubmitDeal,
                    icon: (_isSubmitting || _isUploadingCreative)
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Icon(Icons.add_business, color: Colors.white),
                    label: Text(
                      (_isSubmitting || _isUploadingCreative)
                          ? 'Submitting...'
                          : 'Add Business Deal',
                      style: AppTypography.button.withColor(Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text
        .split(' ')
        .map((word) {
          word = word.trim();
          if (word.isEmpty) return word;
          return word[0].toUpperCase() +
              (word.length > 1 ? word.substring(1).toLowerCase() : '');
        })
        .join(' ');
  }

  Widget _buildSectionHeader(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        _toTitleCase(title),
        textAlign: TextAlign.left,
        style: AppTypography.inputLabel.withColor(Colors.black87),
      ),
    );
  }

  String? _getMemberProp(Map<String, dynamic> member, String prop) {
    final user = (member['user'] is Map)
        ? member['user'] as Map<String, dynamic>
        : null;
    if (prop == 'displayName') {
      return user?['name'] ??
          user?['display_name'] ??
          user?['full_name'] ??
          member['name'] ??
          member['display_name'] ??
          member['full_name']?.toString();
    }
    if (prop == 'profilePhotoUrl') {
      return user?['profile_photo_url'] ??
          user?['avatar'] ??
          member['profile_photo_url'] ??
          member['avatar']?.toString();
    }
    if (prop == 'companyName') {
      return user?['company_name'] ??
          user?['company'] ??
          member['company_name'] ??
          member['company']?.toString();
    }
    if (prop == 'designation') {
      return user?['designation'] ??
          user?['position'] ??
          member['designation'] ??
          member['position'] ??
          member['business_type']?.toString();
    }
    if (prop == 'cityName') {
      final cityVal =
          user?['city'] ??
          member['city'] ??
          user?['city_name'] ??
          member['city_name'];
      if (cityVal is Map) {
        return cityVal['name']?.toString() ?? cityVal['city_name']?.toString();
      }
      return cityVal?.toString();
    }
    if (prop == 'category') {
      final cats = user?['categories'] ?? member['categories'];
      if (cats is List && cats.isNotEmpty) {
        final List<String> segments = [];
        final cat = cats.first;
        if (cat is Map) {
          if (cat['level1_category']?['name'] != null) {
            segments.add(cat['level1_category']['name'].toString());
          }
          if (cat['level2_category']?['name'] != null) {
            segments.add(cat['level2_category']['name'].toString());
          }
        }
        if (segments.isNotEmpty) return segments.join(' > ');
      }
      return user?['category'] ?? member['category']?.toString();
    }
    return null;
  }

  String? _getCurrentUserProp(String prop) {
    if (_currentUserProfile == null) return null;
    return _getMemberProp(_currentUserProfile!, prop);
  }

  Widget _buildCreativeCardPreview() {
    if (_selectedToUserId == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        alignment: Alignment.center,
        child: Text(
          'Select a member above to generate your Completed Business Deal card.',
          textAlign: TextAlign.center,
          style: AppTypography.bodySmall.copyWith(
            color: Colors.grey.shade500,
            fontStyle: FontStyle.italic,
          ),
        ),
      );
    }

    final selectedMember = _members.firstWhere(
      (m) => m['id']?.toString() == _selectedToUserId,
      orElse: () => {},
    );

    final peerName = _getMemberProp(selectedMember, 'displayName') ?? 'Peer';
    final peerAvatarUrl = _getMemberProp(selectedMember, 'profilePhotoUrl');
    final peerDesignation = _getMemberProp(selectedMember, 'designation');
    final peerCompanyName = _getMemberProp(selectedMember, 'companyName');
    final peerCategory = _getMemberProp(selectedMember, 'category');

    final myName = _getCurrentUserProp('displayName') ?? 'Entrepreneur';
    final myAvatarUrl = _getCurrentUserProp('profilePhotoUrl');
    final myDesignation = _getCurrentUserProp('designation');
    final myCompanyName = _getCurrentUserProp('companyName');
    final myCategory = _getCurrentUserProp('category');

    final dealAmount =
        double.tryParse(_dealAmountController.text.trim()) ?? 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RepaintBoundary(
          key: _cardKey,
          child: BusinessDealCreativeCard(
            myName: myName,
            myAvatarUrl: myAvatarUrl,
            myDesignation: myDesignation,
            myCompanyName: myCompanyName,
            myCategory: myCategory ?? '',
            peerName: peerName,
            peerAvatarUrl: peerAvatarUrl,
            peerCompanyName: peerCompanyName,
            peerDesignation: peerDesignation,
            peerCategory: peerCategory ?? '',
            dealAmount: dealAmount,
            showLogo: true,
          ),
        ),
        if (_isUploadingCreative)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
                Text(
                  'Generating & uploading business deal card...',
                  style: AppTypography.caption.copyWith(
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  void _showMemberSelectionBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return _MemberSelectionBottomSheet(
          members: _members,
          initialQuery: _searchController.text,
          onSelect: (selectedMember) {
            setState(() {
              _selectedToUserId = selectedMember['id']?.toString();
              _searchController.text =
                  _getMemberProp(selectedMember, 'displayName') ?? '';
            });
          },
        );
      },
    );
  }

  Widget _buildThankYouToDropdown() {
    if (_isLoadingMembers) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text('Loading Members...'),
          ],
        ),
      );
    }

    if (_members.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          children: [
            const Text(
              'No members found',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _loadMembers,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Retry'),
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
          readOnly: true,
          onTap: _showMemberSelectionBottomSheet,
          style: const TextStyle(color: Colors.black87),
          decoration: InputDecoration(
            hintText: 'Select A Member...',
            hintStyle: const TextStyle(color: Colors.black87),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColor.buttonbackgroundcolor,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            prefixIcon: const Icon(Icons.search, color: Colors.grey),
            suffixIcon: _selectedToUserId != null
                ? IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () {
                      setState(() {
                        _selectedToUserId = null;
                        _searchController.clear();
                      });
                    },
                  )
                : _isLoadingMembers
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : null,
          ),
          validator: (value) {
            if (_selectedToUserId == null || _selectedToUserId!.isEmpty) {
              return 'Please select a member';
            }
            return null;
          },
        ),
        if (_selectedToUserId != null)
          Builder(
            builder: (context) {
              final selectedMember = _members.firstWhere(
                (m) => m['id']?.toString() == _selectedToUserId,
                orElse: () => {},
              );
              final displayName =
                  _getMemberProp(selectedMember, 'displayName') ?? 'Unknown';
              final profilePhotoUrl = _getMemberProp(
                selectedMember,
                'profilePhotoUrl',
              );
              final companyName = _getMemberProp(selectedMember, 'companyName');

              return Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(12),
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
                    AppAvatarSizes.createWithFallback(
                      imageUrl: profilePhotoUrl,
                      userName: displayName,
                      size: AppAvatarSizes.medium,
                      backgroundColor: AppColor.primary,
                      initialsTextColor: Colors.white,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName.toUpperCase(),
                            style: TextStyle(
                              color: AppColor.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (companyName != null && companyName.isNotEmpty)
                            Text(
                              companyName,
                              style: TextStyle(
                                color: AppColor.textSecondary,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.check_circle,
                      color: AppColor.buttonbackgroundcolor,
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildBusinessTypeDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedBusinessType,
      style: const TextStyle(color: Colors.black87),
      decoration: InputDecoration(
        hintText: 'Select business type',
        hintStyle: const TextStyle(color: Colors.black87),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColor.buttonbackgroundcolor),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        prefixIcon: const Icon(Icons.business, color: Colors.grey),
        suffixIcon: Icon(
          Icons.keyboard_arrow_down,
          color: AppColor.iconTertiary,
        ),
      ),
      items: _businessTypes.map((type) {
        // Display with proper capitalization
        final displayText = type == 'new' ? 'New' : 'Repeat';
        return DropdownMenuItem<String>(
          value: type,
          child: Text(
            displayText,
            style: const TextStyle(color: Colors.black87),
          ),
        );
      }).toList(),
      onChanged: (String? newValue) {
        setState(() {
          _selectedBusinessType = newValue;
        });
      },
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please select business type';
        }
        return null;
      },
    );
  }

  Widget _buildDateField() {
    return InkWell(
      onTap: _selectDate,
      child: InputDecorator(
        decoration: InputDecoration(
          hintText: 'Select deal date',
          hintStyle: const TextStyle(color: Colors.black87),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppColor.buttonbackgroundcolor),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          prefixIcon: const Icon(Icons.calendar_today, color: Colors.grey),
          suffixIcon: Icon(Icons.arrow_drop_down, color: AppColor.iconTertiary),
        ),
        child: Text(
          _selectedDate == null
              ? 'Select deal date'
              : DateFormat('yyyy-MM-dd').format(_selectedDate!),
          style: _selectedDate == null
              ? AppTypography.inputHint
              : AppTypography.input.withColor(Colors.black87),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColor.buttonbackgroundcolor),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      validator: validator,
    );
  }

  Widget _buildTextArea({
    required TextEditingController controller,
    required String hint,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: 5,
      decoration: InputDecoration(
        hintText: hint,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColor.buttonbackgroundcolor),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.all(16),
      ),
      validator: validator,
    );
  }
}

class _MemberSelectionBottomSheet extends StatefulWidget {
  final List<Map<String, dynamic>> members;
  final String initialQuery;
  final Function(Map<String, dynamic>) onSelect;

  const _MemberSelectionBottomSheet({
    required this.members,
    required this.initialQuery,
    required this.onSelect,
  });

  @override
  State<_MemberSelectionBottomSheet> createState() =>
      _MemberSelectionBottomSheetState();
}

class _MemberSelectionBottomSheetState
    extends State<_MemberSelectionBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _loadedMembers = [];
  int _currentPage = 1;
  bool _isFetchingMore = false;
  bool _hasMore = true;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    if (widget.members.isEmpty) {
      _fetchPage(refresh: true);
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged() {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _loadedMembers = [];
        _currentPage = 1;
        _hasMore = true;
      });
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      _fetchPage(refresh: true);
    });
  }

  List<Map<String, dynamic>> _extractMembersList(dynamic data) {
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is Map) {
        final dataMap = data['data'] as Map<String, dynamic>;
        if (dataMap.containsKey('items') && dataMap['items'] is List) {
          return List<Map<String, dynamic>>.from(dataMap['items']);
        }
      } else if (data.containsKey('items') && data['items'] is List) {
        return List<Map<String, dynamic>>.from(data['items']);
      } else if (data.containsKey('data') && data['data'] is List) {
        return List<Map<String, dynamic>>.from(data['data']);
      }
    } else if (data is List) {
      return List<Map<String, dynamic>>.from(data);
    }
    return [];
  }

  Future<void> _fetchPage({bool refresh = false}) async {
    if (_isFetchingMore) return;
    if (!refresh && !_hasMore) return;

    if (refresh) {
      setState(() {
        _currentPage = 1;
        _hasMore = true;
        _loadedMembers = [];
      });
    }

    setState(() {
      _isFetchingMore = true;
    });

    try {
      final query = _searchController.text.trim();
      final apiService = ApiService();
      final response = await apiService.get(
        '/members/limited?page=$_currentPage&per_page=20&search=${Uri.encodeComponent(query)}',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final rawItems = _extractMembersList(data);

        if (mounted) {
          setState(() {
            _loadedMembers.addAll(rawItems);
            _currentPage++;
            if (rawItems.length < 20) {
              _hasMore = false;
            }
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _hasMore = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _hasMore = false;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isFetchingMore = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> get _displayList {
    if (_searchController.text.trim().isEmpty) {
      return widget.members.isNotEmpty ? widget.members : _loadedMembers;
    }
    return _loadedMembers;
  }

  String? _getMemberProp(Map<String, dynamic> member, String prop) {
    final user = (member['user'] is Map)
        ? member['user'] as Map<String, dynamic>
        : null;
    if (prop == 'displayName') {
      return user?['name'] ??
          user?['display_name'] ??
          user?['full_name'] ??
          member['name'] ??
          member['display_name'] ??
          member['full_name']?.toString();
    }
    if (prop == 'profilePhotoUrl') {
      return user?['profile_photo_url'] ??
          user?['avatar'] ??
          member['profile_photo_url'] ??
          member['avatar']?.toString();
    }
    if (prop == 'companyName') {
      return user?['company_name'] ??
          user?['company'] ??
          member['company_name'] ??
          member['company']?.toString();
    }
    if (prop == 'designation') {
      return user?['designation'] ??
          user?['position'] ??
          member['designation'] ??
          member['position'] ??
          member['business_type']?.toString();
    }
    if (prop == 'cityName') {
      final cityVal =
          user?['city'] ??
          member['city'] ??
          user?['city_name'] ??
          member['city_name'];
      if (cityVal is Map) {
        return cityVal['name']?.toString() ?? cityVal['city_name']?.toString();
      }
      return cityVal?.toString();
    }
    if (prop == 'category') {
      final cats = user?['categories'] ?? member['categories'];
      if (cats is List && cats.isNotEmpty) {
        final List<String> segments = [];
        final cat = cats.first;
        if (cat is Map) {
          if (cat['level1_category']?['name'] != null) {
            segments.add(cat['level1_category']['name'].toString());
          }
          if (cat['level2_category']?['name'] != null) {
            segments.add(cat['level2_category']['name'].toString());
          }
        }
        if (segments.isNotEmpty) return segments.join(' > ');
      }
      return user?['category'] ?? member['category']?.toString();
    }
    if (prop == 'lifeImpactedCount') {
      final rawLifeImpacted =
          user?['life_impacted_count'] ??
          user?['lifeImpactedCount'] ??
          member['life_impacted_count'] ??
          member['lifeImpactedCount'];
      if (rawLifeImpacted != null) {
        return rawLifeImpacted.toString();
      }
      final id = user?['id']?.toString() ?? member['id']?.toString() ?? '';
      return (200 + (id.hashCode.abs() % 250)).toString();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final list = _displayList;
    final showLoadingIndicator = widget.members.isEmpty && _isFetchingMore && _loadedMembers.isEmpty;
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Select a Peer',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColor.textHeading,
            ),
          ),
          const SizedBox(height: 16),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search by Name, Company, City, Category...',
                prefixIcon: Icon(
                  Icons.search,
                  color: AppColor.iconSecondary,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.clear,
                          color: AppColor.iconSecondary,
                        ),
                        onPressed: () => _searchController.clear(),
                      )
                    : null,
                filled: true,
                fillColor: AppColor.backgroundSecondary,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 12),

          Expanded(
            child: showLoadingIndicator
                ? const Center(child: CircularProgressIndicator())
                : list.isEmpty
                    ? Center(
                        child: Text(
                          'No members found',
                          style: TextStyle(
                            color: AppColor.textSecondary,
                            fontSize: 15,
                          ),
                        ),
                      )
                    : NotificationListener<ScrollNotification>(
                        onNotification: (ScrollNotification scrollInfo) {
                          if (scrollInfo.metrics.pixels >= scrollInfo.metrics.maxScrollExtent - 200) {
                            if (_searchController.text.trim().isNotEmpty || widget.members.isEmpty) {
                              _fetchPage();
                            }
                          }
                          return false;
                        },
                        child: ListView.builder(
                            itemCount: list.length + (_isFetchingMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= list.length) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Center(child: CircularProgressIndicator()),
                                );
                              }
                              final member = list[index];
                              final displayName =
                                  _getMemberProp(member, 'displayName') ?? 'Unknown';
                              final profilePhotoUrl = _getMemberProp(
                                member,
                                'profilePhotoUrl',
                              );
                              final companyName = _getMemberProp(member, 'companyName');
                              final designation = _getMemberProp(member, 'designation');
                              final cityName = _getMemberProp(member, 'cityName');
                              final category = _getMemberProp(member, 'category');
                              final lifeImpactedCount =
                                  _getMemberProp(member, 'lifeImpactedCount') ?? '200';

                              String desc = '';
                              if (designation != null && designation.isNotEmpty) {
                                desc += designation;
                              }
                              if (companyName != null && companyName.isNotEmpty) {
                                if (desc.isNotEmpty) desc += ' at ';
                                desc += companyName;
                              }

                              return InkWell(
                                onTap: () {
                                  widget.onSelect(member);
                                  Navigator.pop(context);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: Color(0xFFF3F4F6),
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      AppAvatarSizes.createWithFallback(
                                        imageUrl: profilePhotoUrl,
                                        userName: displayName,
                                        size: AppAvatarSizes.medium,
                                        backgroundColor: AppColor.primary,
                                        initialsTextColor: Colors.white,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.center,
                                              mainAxisAlignment:
                                                  MainAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    displayName.toUpperCase(),
                                                    style: TextStyle(
                                                      color: AppColor.textPrimary,
                                                      fontSize: 14,
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                Icon(
                                                  Icons.person,
                                                  color: AppColor.primary,
                                                  size: 18,
                                                ),
                                                const SizedBox(width: 2),
                                                Text(
                                                  lifeImpactedCount,
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: AppColor.primary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            if (cityName != null &&
                                                cityName.isNotEmpty) ...[
                                              Text(
                                                cityName,
                                                style: const TextStyle(
                                                  color: Color(0xFF64748B),
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 4),
                                            ],
                                            if (desc.isNotEmpty)
                                              Text(
                                                desc,
                                                style: const TextStyle(
                                                  color: Color(0xFF64748B),
                                                  fontSize: 13,
                                                ),
                                                maxLines: 4,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            if (category != null &&
                                                category.isNotEmpty) ...[
                                              const SizedBox(height: 6),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColor.primaryUltraLight,
                                                  borderRadius: BorderRadius.circular(
                                                    4,
                                                  ),
                                                ),
                                                child: Text(
                                                  category,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w600,
                                                    color: AppColor.primary,
                                                  ),
                                                ),
                                              ),
                                            ],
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
          ),
        ],
      ),
    );
  }
}
