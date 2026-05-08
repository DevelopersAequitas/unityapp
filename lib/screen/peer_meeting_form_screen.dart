import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/bloc/coin/coin_state.dart';
import 'package:unity/features/home/presentation/screens/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/features/highlights/presentation/screens/highlights_screen.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

class PeerMeetingFormScreen extends StatefulWidget {
  final String? prefilledPeerName;
  final DateTime? prefilledDate;
  final String? prefilledPlace;
  final String? prefilledPeerId;

  const PeerMeetingFormScreen({
    super.key,
    this.prefilledPeerName,
    this.prefilledDate,
    this.prefilledPlace,
    this.prefilledPeerId,
  });

  @override
  State<PeerMeetingFormScreen> createState() => _PeerMeetingFormScreenState();
}

class _PeerMeetingFormScreenState extends State<PeerMeetingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _meetingPlaceController = TextEditingController();
  final _remarksController = TextEditingController();
  final _memberSearchController = TextEditingController();

  DateTime? _selectedDate;
  String? _selectedPeerUserId;
  String? _selectedPeerUserName;
  bool _isSubmitting = false;
  bool _isLoadingMembers = false;
  String? _currentUserId;

  // Members list - will be populated from API
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _filteredMembers = [];
  bool _showMemberSuggestions = false;

  @override
  void initState() {
    super.initState();
    _loadMembers();
    _memberSearchController.addListener(_filterMembers);

    // Pre-fill data if provided
    if (widget.prefilledPeerName != null) {
      _selectedPeerUserName = widget.prefilledPeerName;
      _memberSearchController.text = widget.prefilledPeerName!;
      _selectedPeerUserId = widget.prefilledPeerId;
    }
    if (widget.prefilledDate != null) {
      _selectedDate = widget.prefilledDate;
    }
    if (widget.prefilledPlace != null) {
      _meetingPlaceController.text = widget.prefilledPlace!;
    }
  }

  @override
  void dispose() {
    _meetingPlaceController.dispose();
    _remarksController.dispose();
    _memberSearchController.dispose();
    super.dispose();
  }

  /// Clear all form data
  void _clearFormData() {
    setState(() {
      _meetingPlaceController.clear();
      _remarksController.clear();
      _memberSearchController.clear();
      _selectedDate = null;
      _selectedPeerUserId = null;
      _selectedPeerUserName = null;
      _showMemberSuggestions = false;
    });
    // Reset form validation state
    _formKey.currentState?.reset();
  }

  void _filterMembers() {
    final query = _memberSearchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredMembers = _members;
        _showMemberSuggestions = false;
      } else {
        _filteredMembers = _members.where((member) {
          final displayName =
              member['display_name']?.toString().toLowerCase() ?? '';
          final businessType =
              member['business_type']?.toString().toLowerCase() ?? '';
          return displayName.contains(query) || businessType.contains(query);
        }).toList();
        _showMemberSuggestions = true;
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
  /// Endpoint: GET https://peersunity.com/api/v1/members
  /// Filters out current user and displays image, display_name, and business_type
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
            // Filter out current user and invalid members
            final validMembers = members.where((member) {
              final memberId = member['id']?.toString() ?? '';
              final displayName = member['display_name']?.toString() ?? '';

              // Filter out current user
              if (_currentUserId != null && memberId == _currentUserId) {
                return false;
              }

              // Filter out invalid display names
              return displayName.isNotEmpty &&
                  !displayName.toLowerCase().contains('overridden') &&
                  !displayName.toLowerCase().contains('overriden');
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

  Future<void> _selectDate() async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? today,
      firstDate: DateTime(2000),
      lastDate: today,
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

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please Select Meeting Date'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedPeerUserId == null || _selectedPeerUserId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please Select A Member To Meet With'),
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

      // Format date as string (YYYY-MM-DD)
      final formattedDate = DateFormat('yyyy-MM-dd').format(_selectedDate!);

      // Prepare request body for p2p-meetings endpoint
      // The meeting is automatically associated with the current user via token
      final body = {
        'peer_user_id': _selectedPeerUserId,
        'peer_name': _selectedPeerUserName,
        'meeting_date': formattedDate,
        'meeting_place': _meetingPlaceController.text.trim(),
        'remarks': _remarksController.text.trim(),
      };

      // Call API
      final apiService = ApiService();
      final response = await apiService.post(
        '/activities/p2p-meetings',
        body: body,
        requiresAuth: true,
      );

      if (mounted) {
        if (response.statusCode == 200 || response.statusCode == 201) {
          // Clear all form data
          _clearFormData();

          // Close the form screen first
          Navigator.pop(context, true);

          // Refresh coins after closing (BlocListener will handle showing the notification)
          WidgetsBinding.instance.addPostFrameCallback((_) {
            try {
              final rootNavigator = Navigator.of(context, rootNavigator: true);
              final rootContext = rootNavigator.context;
              if (rootContext.mounted) {
                rootContext.read<CoinBloc>().add(const RefreshCoinsEvent());
              }
            } catch (e) {
              // Ignore errors
            }
          });
        } else {
          String errorMessage = 'Failed to submit meeting';
          try {
            if (response.body.isNotEmpty) {
              final errorData = jsonDecode(response.body);
              errorMessage =
                  errorData['message'] ??
                  errorData['error'] ??
                  'Failed to submit meeting (Status: ${response.statusCode})';
            }
          } catch (e) {
            errorMessage =
                'Failed to submit meeting (Status: ${response.statusCode})';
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
            content: Text('Error Submitting Meeting: ${e.toString()}'),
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
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(title: Text('Log a Peer Meeting')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Meeting With Search Field
              _buildSectionHeader('Meeting With'),
              const SizedBox(height: 8),
              _buildMemberSearchField(),
              const SizedBox(height: 16),

              // Meeting Date
              _buildSectionHeader('Meeting Date'),
              const SizedBox(height: 8),
              _buildDateField(),
              const SizedBox(height: 16),

              // Meeting Place
              _buildTextField(
                controller: _meetingPlaceController,
                label: 'Meeting Place',
                hint: 'Enter Meeting Location (E.g., Vadodara Office)',
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter meeting place';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Remarks
              _buildTextArea(
                controller: _remarksController,
                label: 'Remarks',
                hint:
                    'Enter Meeting Remarks (E.g., First P2P Sync About Collaboration Opportunities.)',
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter remarks';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.buttonbackgroundcolor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _isSubmitting ? null : _handleSubmit,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : Text('Submit Meeting', style: AppTypography.button),
                ),
              ),
            ],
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

  Widget _buildSectionHeader(String title) {
    return Text(title, style: AppTypography.label);
  }

  Widget _buildMemberSearchField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _memberSearchController,
          decoration: InputDecoration(
            hintText: 'Search By Name To Find A Member...',
            hintStyle: AppTypography.inputHint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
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
            prefixIcon: Icon(Icons.search, color: AppColor.iconSecondary),
            suffixIcon: _selectedPeerUserId != null
                ? IconButton(
                    icon: Icon(Icons.close, color: AppColor.iconSecondary),
                    onPressed: () {
                      setState(() {
                        _selectedPeerUserId = null;
                        _selectedPeerUserName = null;
                        _memberSearchController.clear();
                        _showMemberSuggestions = false;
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
          onTap: () {
            if (_memberSearchController.text.isEmpty) {
              setState(() {
                _showMemberSuggestions = true;
              });
            }
          },
          validator: (value) {
            if (_selectedPeerUserId == null || _selectedPeerUserId!.isEmpty) {
              return 'Please select a member';
            }
            return null;
          },
        ),
        // Show selected member
        if (_selectedPeerUserId != null && _selectedPeerUserName != null)
          Builder(
            builder: (context) {
              final selectedMember = _members.firstWhere(
                (m) => m['id']?.toString() == _selectedPeerUserId,
                orElse: () => {},
              );
              final profilePhotoUrl = selectedMember['profile_photo_url']
                  ?.toString();
              final isNetworkImage =
                  profilePhotoUrl != null &&
                  profilePhotoUrl.isNotEmpty &&
                  (profilePhotoUrl.startsWith('http://') ||
                      profilePhotoUrl.startsWith('https://'));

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
                    CircleAvatar(
                      radius: AppAvatarSizes.medium,
                      backgroundColor: AppColor.primaryUltraLight,
                      backgroundImage: isNetworkImage
                          ? NetworkImage(profilePhotoUrl) as ImageProvider
                          : const AssetImage('assets/peersuser.png'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedPeerUserName!,
                            style: AppTypography.label.withColor(
                              AppColor.buttonbackgroundcolor,
                            ),
                          ),
                          if (selectedMember['company_name'] != null &&
                              selectedMember['company_name']
                                  .toString()
                                  .isNotEmpty)
                            Text(
                              selectedMember['company_name'].toString(),
                              style: AppTypography.caption,
                            ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.check_circle,
                      color: AppColor.buttonbackgroundcolor,
                      size: 20,
                    ),
                  ],
                ),
              );
            },
          ),
        // Member suggestions dropdown
        if (_showMemberSuggestions &&
            _filteredMembers.isNotEmpty &&
            _selectedPeerUserId == null)
          Container(
            margin: const EdgeInsets.only(top: 8),
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.4,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColor.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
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
                final companyName = member['company_name']?.toString();
                final profilePhotoUrl = member['profile_photo_url']?.toString();
                final isNetworkImage =
                    profilePhotoUrl != null &&
                    profilePhotoUrl.isNotEmpty &&
                    (profilePhotoUrl.startsWith('http://') ||
                        profilePhotoUrl.startsWith('https://'));

                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: CircleAvatar(
                    radius: AppAvatarSizes.medium,
                    backgroundColor: AppColor.primaryUltraLight,
                    backgroundImage: isNetworkImage
                        ? NetworkImage(profilePhotoUrl) as ImageProvider
                        : const AssetImage('assets/peersuser.png'),
                  ),
                  title: Text(
                    displayName,
                    style: AppTypography.listTitle.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: companyName != null && companyName.isNotEmpty
                      ? Text(companyName, style: AppTypography.listSubtitle)
                      : null,
                  onTap: () {
                    setState(() {
                      _selectedPeerUserId = userId;
                      _selectedPeerUserName = displayName;
                      _memberSearchController.text = displayName;
                      _showMemberSuggestions = false;
                    });
                  },
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildDateField() {
    return InkWell(
      onTap: _selectDate,
      child: InputDecorator(
        decoration: InputDecoration(
          hintText: 'Select Meeting Date',
          hintStyle: TextStyle(color: AppColor.textTertiary),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppColor.borderLight),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppColor.borderLight),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColor.buttonbackgroundcolor),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          prefixIcon: Icon(Icons.calendar_today, color: AppColor.iconSecondary),
          suffixIcon: Icon(Icons.arrow_drop_down, color: AppColor.iconTertiary),
        ),
        child: Text(
          _selectedDate == null
              ? 'Select meeting date'
              : DateFormat('yyyy-MM-dd').format(_selectedDate!),
          style: AppTypography.input.withColor(
            _selectedDate == null
                ? AppColor.textTertiary
                : AppColor.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.label),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColor.buttonbackgroundcolor,
              ),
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
        ),
      ],
    );
  }

  Widget _buildTextArea({
    required TextEditingController controller,
    required String label,
    required String hint,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.label),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: 5,
          decoration: InputDecoration(
            hintText: hint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColor.buttonbackgroundcolor,
              ),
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
        ),
      ],
    );
  }
}
