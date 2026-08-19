import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/contacts_service.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import 'package:unity/services/firebase_analytics_service.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/p2p_meetings/presentation/widgets/member_selection_bottom_sheet.dart';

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

  DateTime? _selectedDate;
  String? _selectedToUserId;
  String? _selectedToUserName;
  String? _selectedReferralType;
  int? _hotValue;
  bool _isSubmitting = false;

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
    // Synchronously initialize from cache for a 0-second loading experience!
    final cached = MembersCacheService.instance.cachedMembers;
    if (cached.isNotEmpty) {
      _members = cached;
    } else {}
    FirebaseAnalyticsService.logScreenView(
      screenName: 'ReferralPassedFormScreen',
    );
    _loadMembers();
  }

  @override
  void dispose() {
    _referralOfController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _remarksController.dispose();
    _thankYouToSearchController.dispose();
    super.dispose();
  }

  void _showThankYouToSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => MemberSelectionBottomSheet(
        members: _members,
        initialQuery: '',
        onSelect: (selectedMember) {
          setState(() {
            _selectedToUserId = selectedMember['id']?.toString();
            _selectedToUserName =
                selectedMember['display_name']?.toString() ??
                selectedMember['name']?.toString() ??
                '';
            _thankYouToSearchController.text = _selectedToUserName ?? '';
          });
        },
      ),
    );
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
          // Auto-fill optional fields if available in contact
          if (result.email != null && result.email!.isNotEmpty) {
            _emailController.text = result.email!;
          }
          if (result.address != null && result.address!.isNotEmpty) {
            _addressController.text = result.address!;
          }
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
    });
  }

  /// Fetches members list from API using the centralized cache
  Future<void> _loadMembers() async {
    try {
      final members = await MembersCacheService.instance.getMembers();

      if (mounted) {
        setState(() {
          _members = members;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {});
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
          content: Text('Please select a peer for Thank You To'),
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

      FirebaseAnalyticsService.logButtonPress(
        buttonId: 'submit_referral_passed',
        screenName: 'ReferralPassedFormScreen',
      );

      // Prepare request body for referrals endpoint
      // The referral is automatically associated with the current user via token
      final emailVal = _emailController.text.trim();
      final addressVal = _addressController.text.trim();
      final remarksVal = _remarksController.text.trim();
      final body = {
        'to_user_id': _selectedToUserId,
        'referral_type': _selectedReferralType,
        'referral_date': formattedDate,
        'referral_of': _referralOfController.text.trim(),
        'phone': _phoneController.text.trim(),
        if (emailVal.isNotEmpty) 'email': emailVal,
        if (addressVal.isNotEmpty) 'address': addressVal,
        'hot_value': _hotValue,
        if (remarksVal.isNotEmpty) 'remarks': remarksVal,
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
          FirebaseAnalyticsService.logEvent(
            name: 'submit_referral_passed_success',
            parameters: {
              'recipient_user_id': _selectedToUserId ?? '',
              'referral_type': _selectedReferralType ?? '',
              'hot_value': _hotValue ?? 0,
            },
          );
          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Referral submitted successfully!'),
              backgroundColor: Colors.green,
            ),
          );

          // Clear all form fields
          _clearForm();

          // Refresh coins and profile silently in background
          try {
            if (mounted) {
              context.read<CoinBloc>().add(const RefreshCoinsEvent(isSilent: true));
              context.read<ProfileBloc>().add(
                const LoadProfileEvent(isOwnProfile: true),
              );
            }
          } catch (_) {}

          String? activityId;
          try {
            if (response.body.isNotEmpty) {
              final respData = jsonDecode(response.body);
              final payload = respData['data'] ?? respData;
              activityId = payload['id']?.toString() ?? payload['activity_id']?.toString();
            }
          } catch (_) {}

          if (!mounted) return;
          CoinNotificationDialog.show(
            context,
            coinsEarned: 3000,
            message: AppEnvironment.product == Product.fampreneur
                ? 'Fem Coins for Referral Passed'
                : (AppEnvironment.product == Product.greenpreneur
                    ? 'Greenpreneur Coins for Referral Passed'
                    : 'Peers Global Coins for Referral Passed'),
            activityName: 'Referral Passed',
            impactEarned: 1,
            transactionId: activityId ?? 'referral_${DateTime.now().millisecondsSinceEpoch}',
            isManual: true,
          ).then((_) {
            if (mounted) {
              Navigator.pop(context, true);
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
    return FormDiscardBarrier(
      hasUnsavedChanges: () =>
          _referralOfController.text.trim().isNotEmpty ||
          _phoneController.text.trim().isNotEmpty ||
          _emailController.text.trim().isNotEmpty ||
          _addressController.text.trim().isNotEmpty ||
          _remarksController.text.trim().isNotEmpty ||
          _thankYouToSearchController.text.trim().isNotEmpty ||
          _selectedDate != null ||
          _selectedToUserId != null ||
          _selectedReferralType != null ||
          _hotValue != null,
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: SharedAppBar(title: Text('Submit a Referral')),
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
                        side: BorderSide(color: AppColor.primary),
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

                // Email (Optional)
                _buildSectionHeader('Email (Optional)'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _emailController,
                  hint: 'Enter Email Address (optional)',
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      // Email is optional — skip validation if empty
                      return null;
                    }
                    final emailRegex = RegExp(
                      r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                    );
                    if (!emailRegex.hasMatch(value.trim())) {
                      return 'Please enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Address (Optional)
                _buildSectionHeader('Address (Optional)'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _addressController,
                  hint: 'Enter Address (optional)',
                  validator: null,
                ),
                const SizedBox(height: 16),

                // Hot Value Dropdown
                _buildSectionHeader('Hot Value'),
                const SizedBox(height: 8),
                _buildHotValueDropdown(),
                const SizedBox(height: 16),

                // Remarks (Optional)
                _buildSectionHeader('Remarks (Optional)'),
                const SizedBox(height: 8),
                _buildTextArea(
                  controller: _remarksController,
                  hint: 'Enter Remarks (optional)',
                  validator: null,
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
        //             builder: (context) => const HighlightsScreen(),
        //           ),
        //         );
        //         break;
        //     }
        //   },
        // ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(title, style: AppTypography.label.withColor(Colors.black87));
  }

  Widget _buildThankYouToDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _thankYouToSearchController,
          readOnly: true,
          onTap: _showThankYouToSheet,
          style: const TextStyle(color: Colors.black87),
          decoration: InputDecoration(
            hintText: 'Select Peer To Thank...',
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
            prefixIcon: const Icon(Icons.search, color: Colors.grey),
            suffixIcon: _selectedToUserId != null
                ? IconButton(
                    icon: const Icon(Icons.clear, color: Colors.grey),
                    onPressed: () {
                      setState(() {
                        _thankYouToSearchController.clear();
                        _selectedToUserId = null;
                        _selectedToUserName = null;
                      });
                    },
                  )
                : const Icon(Icons.arrow_drop_down, color: Colors.grey),
          ),
          validator: (value) {
            if (_selectedToUserId == null || _selectedToUserId!.isEmpty) {
              return 'Please select a peer';
            }
            return null;
          },
        ),
        if (_selectedToUserId != null && _selectedToUserName != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColor.primaryUltraLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: AppColor.buttonbackgroundcolor,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _selectedToUserName!,
                    style: TextStyle(
                      color: AppColor.textPrimary,
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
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
                      style: TextStyle(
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
