import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'dart:convert';
import 'package:intl/intl.dart';

class DealFormScreen extends StatefulWidget {
  const DealFormScreen({super.key});

  @override
  State<DealFormScreen> createState() => _DealFormScreenState();
}

class _DealFormScreenState extends State<DealFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dealAmountController = TextEditingController();
  final _commentController = TextEditingController();

  DateTime? _selectedDate;
  String? _selectedToUserId;
  String? _selectedBusinessType;
  bool _isSubmitting = false;
  bool _isLoadingMembers = false;

  // Members list - will be populated from API
  List<Map<String, dynamic>> _members = [];

  // Business type options
  final List<String> _businessTypes = [
    'new',
    'repeat',
  ];

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  @override
  void dispose() {
    _dealAmountController.dispose();
    _commentController.dispose();
    super.dispose();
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
          content: Text('Please select deal date'),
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

    if (_selectedBusinessType == null || _selectedBusinessType!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select business type'),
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

      // Parse deal amount as double
      final dealAmount = double.tryParse(_dealAmountController.text.trim());
      if (dealAmount == null) {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please enter a valid deal amount'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Prepare request body for deals endpoint
      // The deal is automatically associated with the current user via token
      final body = {
        'to_user_id': _selectedToUserId,
        'deal_date': formattedDate,
        'deal_amount': dealAmount,
        'business_type': _selectedBusinessType,
        'comment': _commentController.text.trim(),
      };

      // Call API
      final apiService = ApiService();
      final response = await apiService.post(
        '/activities/business-deals',
        body: body,
        requiresAuth: true,
      );

      if (mounted) {
        if (response.statusCode == 200 || response.statusCode == 201) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Deal submitted successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        } else {
          String errorMessage = 'Failed to submit deal';
          try {
            if (response.body.isNotEmpty) {
              final errorData = jsonDecode(response.body);
              errorMessage = errorData['message'] ??
                  errorData['error'] ??
                  'Failed to submit deal (Status: ${response.statusCode})';
            }
          } catch (e) {
            errorMessage = 'Failed to submit deal (Status: ${response.statusCode})';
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
            content: Text('Error submitting deal: ${e.toString()}'),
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
          'Submit a Deal',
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
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
                hint: 'Enter comment about the deal (e.g., Closed CRM implementation project from the earlier referral.)',
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter comment';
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
                          'Submit Deal',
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

    return DropdownButtonFormField<String>(
      value: _selectedToUserId,
      style: const TextStyle(color: Colors.black87),
      decoration: InputDecoration(
        hintText: 'Select member',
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
        prefixIcon: const Icon(Icons.person, color: Colors.grey),
        suffixIcon: Icon(
          Icons.keyboard_arrow_down,
          color: AppColor.iconTertiary,
        ),
      ),
      items: _members.map((member) {
        // Only extract display_name from API response
        final displayName = member['display_name']?.toString() ?? 'Unknown';
        final userId = member['id']?.toString() ?? '';

        return DropdownMenuItem<String>(
          value: userId,
          child: Text(
            displayName, // Only display the display_name field
            style: const TextStyle(color: Colors.black87),
          ),
        );
      }).toList(),
      onChanged: (String? newValue) {
        setState(() {
          _selectedToUserId = newValue;
        });
      },
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please select a member';
        }
        return null;
      },
    );
  }

  Widget _buildBusinessTypeDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedBusinessType,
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
              ? 'Select deal date'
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
