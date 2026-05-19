import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/services/access_control_service.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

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

  DateTime? _selectedDate;
  String? _selectedToUserId;
  String? _selectedBusinessType;
  bool _isSubmitting = false;
  bool _isLoadingMembers = false;
  String? _currentUserId;

  // Members list - will be populated from API
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _filteredMembers = [];

  // Business type options
  final List<String> _businessTypes = ['new', 'repeat'];

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  @override
  void dispose() {
    _dealAmountController.dispose();
    _commentController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Get current user ID
  Future<String?> _getCurrentUserId() async {
    try {
      final apiService = ApiService();
      final response = await apiService.get('/auth/me', requiresAuth: true);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final userData = data['data'] ?? data;
        // Initialize membership_status for access control
        await AccessControlService.initFromProfile(
          userData is Map<String, dynamic> ? userData : <String, dynamic>{},
        );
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
      final response = await apiService.get('/members?per_page=1000', requiresAuth: true);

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

  Future<void> _handleSubmit() async {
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
          // Clear form data
          _dealAmountController.clear();
          _commentController.clear();
          _searchController.clear();
          setState(() {
            _selectedDate = null;
            _selectedToUserId = null;
            _selectedBusinessType = null;
          });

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
          String errorMessage = 'Failed to submit deal';
          try {
            if (response.body.isNotEmpty) {
              final errorData = jsonDecode(response.body);
              errorMessage =
                  errorData['message'] ??
                  errorData['error'] ??
                  'Failed to submit deal (Status: ${response.statusCode})';
            }
          } catch (e) {
            errorMessage =
                'Failed to submit deal (Status: ${response.statusCode})';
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
      appBar: SharedAppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Add Business Deal',
          style: AppTypography.title.withColor(Colors.black),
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
                  onPressed: _isSubmitting ? null : _handleSubmit,
                  icon: _isSubmitting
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
                    _isSubmitting ? 'Submitting...' : 'Add Business Deal',
                    style: AppTypography.button.withColor(Colors.white),
                  ),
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

  String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    // Split by spaces and capitalize first letter of each word
    return text
        .split(' ')
        .map((word) {
          word = word.trim();
          if (word.isEmpty) return word;
          // Capitalize first letter and lowercase the rest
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

  void _filterMembers(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredMembers = _members;
      } else {
        final queryLower = query.toLowerCase();
        _filteredMembers = _members.where((member) {
          final displayName =
              member['display_name']?.toString().toLowerCase() ?? '';
          final companyName =
              member['company_name']?.toString().toLowerCase() ?? '';
          return displayName.contains(queryLower) ||
              companyName.contains(queryLower);
        }).toList();
      }
    });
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
              _searchController.text = _getMemberProp(selectedMember, 'displayName') ?? '';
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
              final displayName = _getMemberProp(selectedMember, 'displayName') ?? 'Unknown';
              final profilePhotoUrl = _getMemberProp(selectedMember, 'profilePhotoUrl');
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
  late List<Map<String, dynamic>> _filteredMembers;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filteredMembers = widget.members;
    _searchController.addListener(_filterMembers);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterMembers() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      if (query.isEmpty) {
        _filteredMembers = widget.members;
      } else {
        _filteredMembers = widget.members.where((member) {
          final displayName =
              _getMemberProp(member, 'displayName')?.toLowerCase() ?? '';
          final companyName =
              _getMemberProp(member, 'companyName')?.toLowerCase() ?? '';
          final designation =
              _getMemberProp(member, 'designation')?.toLowerCase() ?? '';
          final cityName =
              _getMemberProp(member, 'cityName')?.toLowerCase() ?? '';
          final category =
              _getMemberProp(member, 'category')?.toLowerCase() ?? '';

          return displayName.contains(query) ||
              companyName.contains(query) ||
              designation.contains(query) ||
              cityName.contains(query) ||
              category.contains(query);
        }).toList();
      }
    });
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

  @override
  Widget build(BuildContext context) {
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
          const Text(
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
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColor.iconSecondary,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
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
            child: _filteredMembers.isEmpty
                ? const Center(
                    child: Text(
                      'No members found',
                      style: TextStyle(
                        color: AppColor.textSecondary,
                        fontSize: 15,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: _filteredMembers.length,
                    itemBuilder: (context, index) {
                      final member = _filteredMembers[index];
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
                                    Text(
                                      displayName.toUpperCase(),
                                      style: TextStyle(
                                        color: AppColor.textPrimary,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    if (desc.isNotEmpty)
                                      Text(
                                        desc,
                                        style: TextStyle(
                                          color: AppColor.textSecondary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    if (cityName != null &&
                                        cityName.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        cityName,
                                        style: TextStyle(
                                          color: AppColor.textSecondary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                    if (category != null &&
                                        category.isNotEmpty) ...[
                                      const SizedBox(height: 4),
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
                                          style: const TextStyle(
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
        ],
      ),
    );
  }
}

