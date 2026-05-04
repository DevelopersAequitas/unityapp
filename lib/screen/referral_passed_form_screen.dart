import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/contacts_service.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/bloc/coin/coin_state.dart';
import 'package:unity/features/home/presentation/screens/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/screen/latest_updates_screen.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

class ReferralPassedFormScreen extends StatefulWidget {
  const ReferralPassedFormScreen({super.key});

  @override
  State<ReferralPassedFormScreen> createState() =>
      _ReferralPassedFormScreenState();
}

class _ReferralPassedFormScreenState extends State<ReferralPassedFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _referralOfController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _remarksController = TextEditingController();
  final _thankYouToSearchController = TextEditingController();
  final _thankYouToFocusNode = FocusNode();

  DateTime? _selectedDate;
  String? _selectedToUserId;
  String? _selectedReferralType;
  int? _hotValue;
  bool _isSubmitting = false;
  bool _isLoadingMembers = false;
  bool _showSearchResults = false;
  String? _currentUserId;

  // Members list - will be populated from API
  List<Map<String, dynamic>> _members = [];

  // Referral type options
  final List<String> _referralTypes = [
    'customer_referral',
    'b2b_referral',
    'b2g_referral',
    'collaborative_projects',
    'referral_partnerships',
    'vendor_referrals',
    'others',
  ];

  // Hot value options (1-5)
  final List<int> _hotValues = [1, 2, 3, 4, 5];

  @override
  void initState() {
    super.initState();
    _loadMembers();
    _thankYouToFocusNode.addListener(() {
      if (!_thankYouToFocusNode.hasFocus) {
        setState(() {
          _showSearchResults = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _referralOfController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _remarksController.dispose();
    _thankYouToSearchController.dispose();
    _thankYouToFocusNode.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _getFilteredMembers() {
    if (_thankYouToSearchController.text.isEmpty) {
      return _members;
    }
    final query = _thankYouToSearchController.text.toLowerCase();
    return _members.where((member) {
      final displayName =
          member['display_name']?.toString().toLowerCase() ?? '';
      return displayName.contains(query);
    }).toList();
  }

  void _selectMember(Map<String, dynamic> member) {
    final userId = member['id']?.toString() ?? '';
    final displayName = member['display_name']?.toString() ?? 'Unknown';
    setState(() {
      _selectedToUserId = userId;
      _thankYouToSearchController.text = displayName;
      _showSearchResults = false;
    });
    _thankYouToFocusNode.unfocus();
  }

  /// Picks a contact from device and fills Referral Of + Phone.
  Future<void> _pickFromContacts() async {
    final granted = await ContactsService.requestPermission();
    if (!granted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Contacts access is required. Enable it in Settings if needed.',
          ),
        ),
      );
      return;
    }
    List<ContactPickResult> contacts = [];
    try {
      contacts = await ContactsService.getContactsWithPhone();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not load contacts: $e')));
      }
      return;
    }
    if (!mounted) return;
    if (contacts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No contacts with phone numbers found.')),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => _ContactPickerSheet(
        contacts: contacts,
        onSelect: (result) {
          _referralOfController.text = result.displayName;
          _phoneController.text = result.phone;
          setState(() {});
          Navigator.pop(ctx);
        },
      ),
    );
  }

  /// Clear all form fields and reset form state
  void _clearForm() {
    // Clear all text controllers
    _referralOfController.clear();
    _phoneController.clear();
    _emailController.clear();
    _addressController.clear();
    _remarksController.clear();
    _thankYouToSearchController.clear();

    // Reset form state
    _formKey.currentState?.reset();

    // Clear all state variables
    setState(() {
      _selectedDate = null;
      _selectedToUserId = null;
      _selectedReferralType = null;
      _hotValue = null;
      _showSearchResults = false;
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
              content: Text('Please login again to continue'),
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
                  'Error parsing response: ${parseError.toString()}',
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
            content: Text('Error loading members: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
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
          content: Text('Please select referral date'),
          backgroundColor: Colors.red,
        ),
      );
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

    if (_selectedReferralType == null || _selectedReferralType!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select referral type'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_hotValue == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select hot value'),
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
              content: Text('Please login again to continue'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Format date as string (YYYY-MM-DD)
      final formattedDate = DateFormat('yyyy-MM-dd').format(_selectedDate!);

      // Prepare request body for referrals endpoint
      // The referral is automatically associated with the current user via token
      final body = {
        'to_user_id': _selectedToUserId,
        'referral_type': _selectedReferralType,
        'referral_date': formattedDate,
        'referral_of': _referralOfController.text.trim(),
        'phone': _phoneController.text.trim(),
        'email': _emailController.text.trim(),
        'address': _addressController.text.trim(),
        'hot_value': _hotValue,
        'remarks': _remarksController.text.trim(),
      };

      // Call API
      final apiService = ApiService();
      final response = await apiService.post(
        '/activities/referrals',
        body: body,
        requiresAuth: true,
      );

      if (mounted) {
        if (response.statusCode == 200 || response.statusCode == 201) {
          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Referral submitted successfully!'),
              backgroundColor: Colors.green,
            ),
          );

          // Clear all form fields
          _clearForm();

          // Get root navigator context before closing (for triggering coin refresh)
          final rootNavigator = Navigator.of(context, rootNavigator: true);
          final rootContext = rootNavigator.context;

          // Close the form
          Navigator.pop(context);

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
          String errorMessage = 'Failed to submit referral';
          try {
            if (response.body.isNotEmpty) {
              final errorData = jsonDecode(response.body);
              errorMessage =
                  errorData['message'] ??
                  errorData['error'] ??
                  'Failed to submit referral (Status: ${response.statusCode})';
            }
          } catch (e) {
            errorMessage =
                'Failed to submit referral (Status: ${response.statusCode})';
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
            content: Text('Error submitting referral: ${e.toString()}'),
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
      backgroundColor: Colors.grey.shade100,
      appBar: SharedAppBar(
       
        title: Text(
          'Submit a Referral',
           ),
      ),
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

              // Referral Type Dropdown
              _buildSectionHeader('Referral Type'),
              const SizedBox(height: 8),
              _buildReferralTypeDropdown(),
              const SizedBox(height: 16),

              // Referral Date
              _buildSectionHeader('Referral Date'),
              const SizedBox(height: 8),
              _buildDateField(),
              const SizedBox(height: 16),

              // Referral Of & Phone — with "Pick from contacts"
              _buildSectionHeader('Referral Of'),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _referralOfController,
                hint: 'Enter Referral Name',
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter referral name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    'From your phone contacts',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _pickFromContacts,
                    icon: const Icon(Icons.contacts_outlined, size: 18),
                    label: const Text('Pick contact'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColor.primary,
                      side: const BorderSide(color: AppColor.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Phone
              _buildSectionHeader('Phone'),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _phoneController,
                hint: 'Enter Phone Number',
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter phone number';
                  }
                  final trimmedValue = value.trim().replaceAll(
                    RegExp(r'[^0-9]'),
                    '',
                  );
                  if (trimmedValue.length != 10) {
                    return 'Mobile number must be exactly 10 digits';
                  }
                  if (!RegExp(r'^[0-9]{10}$').hasMatch(trimmedValue)) {
                    return 'Please enter a valid 10-digit mobile number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Email
              _buildSectionHeader('Email'),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _emailController,
                hint: 'Enter Email Address',
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter email address';
                  }
                  final trimmedValue = value.trim();
                  final emailRegex = RegExp(
                    r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                  );
                  if (!emailRegex.hasMatch(trimmedValue)) {
                    return 'Please enter a valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Address
              _buildSectionHeader('Address'),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _addressController,
                hint: 'Enter Address',
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Hot Value Dropdown
              _buildSectionHeader('Hot Value'),
              const SizedBox(height: 8),
              _buildHotValueDropdown(),
              const SizedBox(height: 16),

              // Remarks
              _buildSectionHeader('Remarks'),
              const SizedBox(height: 8),
              _buildTextArea(
                controller: _remarksController,
                hint: 'Enter Remarks',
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
                      : Text('Submit Referral', style: AppTypography.button),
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
      //             builder: (context) => const LatestUpdatesScreen(),
      //           ),
      //         );
      //         break;
      //     }
      //   },
      // ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(title, style: AppTypography.label.withColor(Colors.black87));
  }

  /// Build profile avatar image widget
  Widget _buildMemberAvatar(String? photoUrl) {
    String? cleanUrl;
    if (photoUrl != null) {
      cleanUrl = photoUrl.trim();
      if (cleanUrl.isEmpty || cleanUrl == 'null' || cleanUrl == 'Null') {
        cleanUrl = null;
      }
    }

    final hasValidUrl = cleanUrl != null && cleanUrl.isNotEmpty;

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade200, width: 1),
      ),
      child: hasValidUrl
          ? ClipOval(
              child: Image.network(
                cleanUrl,
                width: 40,
                height: 40,
                fit: BoxFit.cover,
                cacheWidth: 80,
                cacheHeight: 80,
                headers: {'Accept': 'image/*'},
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColor.primaryUltraLight,
                    ),
                    child: Icon(
                      Icons.person,
                      color: AppColor.buttonbackgroundcolor,
                      size: 20,
                    ),
                  );
                },
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColor.primaryUltraLight,
                    ),
                    child: Center(
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColor.buttonbackgroundcolor,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            )
          : Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColor.primaryUltraLight,
              ),
              child: Icon(
                Icons.person,
                color: AppColor.buttonbackgroundcolor,
                size: 20,
              ),
            ),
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

    final filteredMembers = _getFilteredMembers();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _thankYouToSearchController,
          focusNode: _thankYouToFocusNode,
          style: const TextStyle(color: Colors.black87),
          decoration: InputDecoration(
            hintText: 'Search Member By Name...',
            hintStyle: const TextStyle(color: Colors.grey),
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
            prefixIcon: const Icon(Icons.search, color: Colors.grey),
            suffixIcon: _thankYouToSearchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, color: Colors.grey),
                    onPressed: () {
                      setState(() {
                        _thankYouToSearchController.clear();
                        _selectedToUserId = null;
                        _showSearchResults = false;
                      });
                    },
                  )
                : null,
          ),
          onChanged: (value) {
            setState(() {
              _showSearchResults =
                  value.isNotEmpty && _thankYouToFocusNode.hasFocus;
              _selectedToUserId = null;
            });
          },
          onTap: () {
            setState(() {
              _showSearchResults = _thankYouToSearchController.text.isNotEmpty;
            });
          },
          validator: (value) {
            if (_selectedToUserId == null || _selectedToUserId!.isEmpty) {
              return 'Please select a member';
            }
            return null;
          },
        ),
        if (_showSearchResults && filteredMembers.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            constraints: const BoxConstraints(maxHeight: 300),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: filteredMembers.length > 10
                  ? 10
                  : filteredMembers.length,
              itemBuilder: (context, index) {
                final member = filteredMembers[index];
                final displayName =
                    member['display_name']?.toString() ?? 'Unknown';
                final companyName = member['company_name']?.toString();
                final profilePhotoUrl = member['profile_photo_url']?.toString();
                return InkWell(
                  onTap: () => _selectMember(member),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        _buildMemberAvatar(profilePhotoUrl),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: AppTypography.listTitle.semiBold,
                              ),
                              if (companyName != null &&
                                  companyName.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  companyName,
                                  style: AppTypography.caption.withColor(
                                    Colors.grey.shade600,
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
        if (_showSearchResults &&
            filteredMembers.isEmpty &&
            _thankYouToSearchController.text.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: const Text(
              'No members found',
              style: TextStyle(color: Colors.grey),
            ),
          ),
      ],
    );
  }

  Widget _buildReferralTypeDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedReferralType,
      style: const TextStyle(color: Colors.black87),
      decoration: InputDecoration(
        hintText: 'Select Referral Type',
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
          borderSide: const BorderSide(color: AppColor.buttonbackgroundcolor),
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
        prefixIcon: const Icon(Icons.category, color: Colors.grey),
        suffixIcon: Icon(
          Icons.keyboard_arrow_down,
          color: AppColor.iconTertiary,
        ),
      ),
      items: _referralTypes.map((type) {
        // Display with proper formatting - handle acronyms like B2B, B2G
        final displayText = type
            .split('_')
            .map((word) {
              // Check if word contains numbers (like b2b, b2g) - make it fully uppercase
              if (word.contains(RegExp(r'[0-9]'))) {
                return word.toUpperCase();
              }
              // Otherwise capitalize first letter
              return word[0].toUpperCase() + word.substring(1);
            })
            .join(' ');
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
          _selectedReferralType = newValue;
        });
      },
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please select referral type';
        }
        return null;
      },
    );
  }

  Widget _buildHotValueDropdown() {
    return DropdownButtonFormField<int>(
      initialValue: _hotValue,
      style: const TextStyle(color: Colors.black87),
      decoration: InputDecoration(
        hintText: 'Select Hot Value (1-5)',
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
          borderSide: const BorderSide(color: AppColor.buttonbackgroundcolor),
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
        prefixIcon: const Icon(Icons.star, color: Colors.grey),
        suffixIcon: Icon(
          Icons.keyboard_arrow_down,
          color: AppColor.iconTertiary,
        ),
      ),
      items: _hotValues.map((value) {
        return DropdownMenuItem<int>(
          value: value,
          child: Text(
            value.toString(),
            style: const TextStyle(color: Colors.black87),
          ),
        );
      }).toList(),
      onChanged: (int? newValue) {
        setState(() {
          _hotValue = newValue;
        });
      },
      validator: (value) {
        if (value == null) {
          return 'Please select hot value';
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
          hintText: 'Select Referral Date',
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
            borderSide: const BorderSide(color: AppColor.buttonbackgroundcolor),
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
              ? 'Select referral date'
              : DateFormat('yyyy-MM-dd').format(_selectedDate!),
          style: AppTypography.body.withColor(
            _selectedDate == null ? Colors.grey.shade600 : Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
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
          borderSide: const BorderSide(color: AppColor.buttonbackgroundcolor),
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
          borderSide: const BorderSide(color: AppColor.buttonbackgroundcolor),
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

/// Bottom sheet to pick a contact (name + phone) from device contacts.
class _ContactPickerSheet extends StatefulWidget {
  const _ContactPickerSheet({required this.contacts, required this.onSelect});

  final List<ContactPickResult> contacts;
  final void Function(ContactPickResult) onSelect;

  @override
  State<_ContactPickerSheet> createState() => _ContactPickerSheetState();
}

class _ContactPickerSheetState extends State<_ContactPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ContactPickResult> get _filtered {
    if (_query.isEmpty) return widget.contacts;
    return widget.contacts.where((c) {
      return c.displayName.toLowerCase().contains(_query) ||
          c.phone.contains(_query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Text(
                'Pick a contact',
                style: AppTypography.bodyLarge.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColor.headingtext,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search by name or number',
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: _filtered.length,
                itemBuilder: (context, index) {
                  final c = _filtered[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColor.primaryUltraLight,
                      child: Icon(
                        Icons.person_outline,
                        color: AppColor.primary,
                      ),
                    ),
                    title: Text(
                      c.displayName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColor.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      c.phone,
                      style: TextStyle(
                        color: AppColor.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    onTap: () => widget.onSelect(c),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
