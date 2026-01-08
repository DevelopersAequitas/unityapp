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
import 'package:unity/screen/business_deals_screen.dart';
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
      final response = await apiService.get(
        '/members',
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
                content: Text('Error Parsing Response: ${parseError.toString()}'),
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
      lastDate: now, // Only allow current date and previous dates (no future dates)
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
          // Get current balance before refreshing
          int? previousBalance;
          String? activityName;
          try {
            final coinState = context.read<CoinBloc>().state;
            if (coinState is CoinLoaded) {
              previousBalance = coinState.coinsBalance;
            }
            
            // Try to get activity name from response
            try {
              if (response.body.isNotEmpty) {
                final responseData = jsonDecode(response.body);
                activityName = responseData['activity_title']?.toString() ?? 
                              responseData['activity_name']?.toString() ?? 
                              responseData['title']?.toString();
              }
            } catch (e) {
              // Ignore parsing errors
            }
            
            // Use "Business Deal" as default activity name if not found in response
            if (activityName == null || activityName.isEmpty) {
              activityName = 'Business Deal';
            }
            
            // Clear form data
            _dealAmountController.clear();
            _commentController.clear();
            _searchController.clear();
            setState(() {
              _selectedDate = null;
              _selectedToUserId = null;
              _selectedBusinessType = null;
            });

            // Get root navigator context before closing (for showing dialog after)
            final rootNavigator = Navigator.of(context, rootNavigator: true);
            final rootContext = rootNavigator.context;
            
            // Close the form screen first
            Navigator.pop(context, true);
            
            // Refresh coins and show notification after closing
            // Use a post-frame callback to ensure navigation is complete
            WidgetsBinding.instance.addPostFrameCallback((_) async {
              try {
                if (rootContext.mounted) {
                  // Refresh coins
                  rootContext.read<CoinBloc>().add(const RefreshCoinsEvent());
                  
                  // Wait for coin state to update
                  int? coinsEarned;
                  for (int i = 0; i < 10; i++) {
                    await Future.delayed(const Duration(milliseconds: 100));
                    
                    if (!rootContext.mounted) break;
                    
                    final updatedState = rootContext.read<CoinBloc>().state;
                    if (updatedState is CoinLoaded && previousBalance != null) {
                      final earned = updatedState.coinsBalance - previousBalance;
                      if (earned > 0) {
                        coinsEarned = earned;
                        break;
                      }
                    }
                  }
                  
                  // Show coin notification dialog with activity name if coins were earned
                  if (coinsEarned != null && coinsEarned! > 0 && rootContext.mounted) {
                    CoinNotificationDialog.show(
                      rootContext,
                      coinsEarned: coinsEarned!,
                      message: 'Peers Global Coins for $activityName',
                    );
                  }
                }
              } catch (e) {
                // Ignore errors - coin notification will be handled by BlocListener
              }
            });
          } catch (e) {
            // CoinBloc might not be available, ignore
          }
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
            'Add Business Deal',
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
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.add_business, color: Colors.white),
                  label: Text(
                    _isSubmitting ? 'Submitting...' : 'Add Business Deal',
                    style: const TextStyle(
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

  String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    // Split by spaces and capitalize first letter of each word
    return text.split(' ').map((word) {
      word = word.trim();
      if (word.isEmpty) return word;
      // Capitalize first letter and lowercase the rest
      return word[0].toUpperCase() + (word.length > 1 ? word.substring(1).toLowerCase() : '');
    }).join(' ');
  }

  Widget _buildSectionHeader(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        _toTitleCase(title),
        textAlign: TextAlign.left,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
          color: Colors.black87,
        ),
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
          final displayName = member['display_name']?.toString().toLowerCase() ?? '';
          final companyName = member['company_name']?.toString().toLowerCase() ?? '';
          return displayName.contains(queryLower) || companyName.contains(queryLower);
        }).toList();
      }
    });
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

    // Get selected member name for display
    String? selectedMemberName;
    if (_selectedToUserId != null) {
      final selectedMember = _members.firstWhere(
        (member) => member['id']?.toString() == _selectedToUserId,
        orElse: () => {},
      );
      selectedMemberName = selectedMember['display_name']?.toString();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search TextField
        TextFormField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search member...',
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
            prefixIcon: const Icon(Icons.search, color: Colors.grey),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _searchController,
              builder: (context, value, child) {
                return value.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.grey),
                        onPressed: () {
                          _searchController.clear();
                          _filterMembers('');
                        },
                      )
                    : const SizedBox.shrink();
              },
            ),
          ),
          onChanged: _filterMembers,
          validator: (value) {
            if (_selectedToUserId == null || _selectedToUserId!.isEmpty) {
              return 'Please select a member';
            }
            return null;
          },
        ),
        // Selected member display
        if (selectedMemberName != null) ...[
          const SizedBox(height: 8),
          Builder(
            builder: (context) {
              final selectedMember = _members.firstWhere(
                (m) => m['id']?.toString() == _selectedToUserId,
                orElse: () => {},
              );
              final profilePhotoUrl = selectedMember['profile_photo_url']?.toString();
              final companyName = selectedMember['company_name']?.toString();
              final isNetworkImage = profilePhotoUrl != null && 
                                     profilePhotoUrl.isNotEmpty && 
                                     (profilePhotoUrl.startsWith('http://') || profilePhotoUrl.startsWith('https://'));
              
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColor.primaryUltraLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColor.primary.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: AppAvatarSizes.medium,
                      backgroundColor: AppColor.primaryUltraLight,
                      backgroundImage: isNetworkImage
                          ? NetworkImage(profilePhotoUrl!) as ImageProvider
                          : const AssetImage('assets/peersuser.png'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedMemberName!,
                            style: const TextStyle(
                              color: AppColor.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          if (companyName != null && companyName.isNotEmpty)
                            Text(
                              companyName,
                              style: const TextStyle(
                                color: AppColor.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      color: AppColor.textSecondary,
                      onPressed: () {
                        setState(() {
                          _selectedToUserId = null;
                          _searchController.clear();
                          _filteredMembers = _members;
                        });
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ],
        // Search results dropdown
        if (_searchController.text.isNotEmpty && _filteredMembers.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 200),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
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
                final displayName = member['display_name']?.toString() ?? 'Unknown';
                final userId = member['id']?.toString() ?? '';
                final companyName = member['company_name']?.toString();
                final profilePhotoUrl = member['profile_photo_url']?.toString();
                final isNetworkImage = profilePhotoUrl != null && 
                                       profilePhotoUrl.isNotEmpty && 
                                       (profilePhotoUrl.startsWith('http://') || profilePhotoUrl.startsWith('https://'));

                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    radius: AppAvatarSizes.medium,
                    backgroundColor: AppColor.primaryUltraLight,
                    backgroundImage: isNetworkImage
                        ? NetworkImage(profilePhotoUrl!) as ImageProvider
                        : const AssetImage('assets/peersuser.png'),
                  ),
                  title: Text(
                    displayName,
                    style: AppTypography.listTitle.copyWith(fontWeight: FontWeight.w600),
                  ),
                  subtitle: companyName != null && companyName.isNotEmpty
                      ? Text(
                          companyName,
                          style: AppTypography.listSubtitle,
                        )
                      : null,
                  trailing: _selectedToUserId == userId
                      ? Icon(
                          Icons.check_circle,
                          color: AppColor.primary,
                          size: 20,
                        )
                      : null,
                  onTap: () {
                    setState(() {
                      _selectedToUserId = userId;
                      _searchController.text = displayName;
                      // Clear search to close dropdown
                      _searchController.clear();
                      _filterMembers('');
                    });
                  },
                );
              },
            ),
          ),
        ],
        if (_searchController.text.isNotEmpty && _filteredMembers.isEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.grey, size: 20),
                SizedBox(width: 8),
                Text(
                  'No members found',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ],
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
