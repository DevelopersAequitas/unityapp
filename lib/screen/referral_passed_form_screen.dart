import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'dart:convert';
import 'package:intl/intl.dart';

class ReferralPassedFormScreen extends StatefulWidget {
  const ReferralPassedFormScreen({super.key});

  @override
  State<ReferralPassedFormScreen> createState() => _ReferralPassedFormScreenState();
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

  // Members list - will be populated from API
  List<Map<String, dynamic>> _members = [];

  // Referral type options
  final List<String> _referralTypes = [
    'customer_referral',
    'business_referral',
    'job_referral',
    'service_referral',
    'other',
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
      final displayName = member['display_name']?.toString().toLowerCase() ?? '';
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

  /// Fetches members list from API
  /// Endpoint: GET https://peersunity.com/api/v1/members/names
  /// Only extracts display_name field for dropdown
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

      final apiService = ApiService();
      final response = await apiService.get(
        '/members/names',
        requiresAuth: true,
      );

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
            setState(() {
              _members = members;
              _isLoadingMembers = false;
            });

            if (members.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('No members found'),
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
                content: Text('Error parsing response: ${parseError.toString()}'),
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
            errorMessage = errorData['message'] ??
                errorData['error'] ??
                'Failed to load members (Status: ${response.statusCode})';
          }
        } catch (e) {
          errorMessage = 'Failed to load members (Status: ${response.statusCode})';
        }

        if (mounted) {
          setState(() {
            _isLoadingMembers = false;
          });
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
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Referral submitted successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        } else {
          String errorMessage = 'Failed to submit referral';
          try {
            if (response.body.isNotEmpty) {
              final errorData = jsonDecode(response.body);
              errorMessage = errorData['message'] ??
                  errorData['error'] ??
                  'Failed to submit referral (Status: ${response.statusCode})';
            }
          } catch (e) {
            errorMessage = 'Failed to submit referral (Status: ${response.statusCode})';
          }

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
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Submit a Referral',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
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

              // Referral Of
              _buildSectionHeader('Referral Of'),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _referralOfController,
                hint: 'Enter referral name',
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter referral name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Phone
              _buildSectionHeader('Phone'),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _phoneController,
                hint: 'Enter phone number',
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter phone number';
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
                hint: 'Enter email address',
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter email address';
                  }
                  if (!value.contains('@')) {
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
                hint: 'Enter address',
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
                hint: 'Enter remarks',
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
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Submit Referral',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: 2,
        onTap: (index) {},
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 14,
        color: Colors.black87,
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
            Text('Loading members...'),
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
            hintText: 'Search member by name...',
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
              _showSearchResults = value.isNotEmpty && _thankYouToFocusNode.hasFocus;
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
            constraints: const BoxConstraints(maxHeight: 200),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: filteredMembers.length > 10 ? 10 : filteredMembers.length,
              itemBuilder: (context, index) {
                final member = filteredMembers[index];
                final displayName = member['display_name']?.toString() ?? 'Unknown';
                return InkWell(
                  onTap: () => _selectMember(member),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.person, color: Colors.grey, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            displayName,
                            style: const TextStyle(
                              color: Colors.black87,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        if (_showSearchResults && filteredMembers.isEmpty && _thankYouToSearchController.text.isNotEmpty)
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
      value: _selectedReferralType,
      style: const TextStyle(color: Colors.black87),
      decoration: InputDecoration(
        hintText: 'Select referral type',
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
        // Display with proper formatting
        final displayText = type
            .split('_')
            .map((word) => word[0].toUpperCase() + word.substring(1))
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
      value: _hotValue,
      style: const TextStyle(color: Colors.black87),
      decoration: InputDecoration(
        hintText: 'Select hot value (1-5)',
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
          hintText: 'Select referral date',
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
          style: TextStyle(
            color: _selectedDate == null ? Colors.grey.shade600 : Colors.black87,
            fontSize: 16,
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
