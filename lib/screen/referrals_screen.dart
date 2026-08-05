import 'package:unity/core/constants/api_endpoints.dart';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/models/referral_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/screen/referral_passed_form_screen.dart';
import 'package:unity/screen/deal_form_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonial_form_screen.dart';

import 'dart:convert';

class ReferralsScreen extends StatefulWidget {
  const ReferralsScreen({super.key});

  @override
  State<ReferralsScreen> createState() => _ReferralsScreenState();
}

class _ReferralsScreenState extends State<ReferralsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  // Data from API
  final List<ReferralModel> _givenReferrals = [];
  final List<ReferralModel> _receivedReferrals = [];
  bool _isLoadingGiven = false;
  bool _isLoadingReceived = false;
  String? _errorMessage;
  final ApiService _apiService = ApiService();

  int? _referralsGivenCount;
  int? _referralsReceivedCount;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _loadTabData(_tabController.index);
      }
    });

    // Load initial tab data
    _loadGivenReferrals();
    _loadStats();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _loadTabData(int tabIndex) {
    switch (tabIndex) {
      case 0: // Given
        if (_givenReferrals.isEmpty && !_isLoadingGiven) {
          _loadGivenReferrals();
        }
        break;
      case 1: // Received
        if (_receivedReferrals.isEmpty && !_isLoadingReceived) {
          _loadReceivedReferrals();
        }
        break;
    }
  }

  Future<void> _loadGivenReferrals() async {
    setState(() {
      _isLoadingGiven = true;
      _errorMessage = null;
    });

    try {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          setState(() {
            _isLoadingGiven = false;
            _errorMessage = 'Please login again to continue';
          });
        }
        return;
      }

      final response = await _apiService.get(
        '/activities/referrals?filter=given',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List<dynamic> items = _extractItems(data);

        _givenReferrals.clear();
        for (var item in items) {
          if (item is Map<String, dynamic>) {
            final referral = _mapToReferralModel(item, true);
            if (referral != null) {
              _givenReferrals.add(referral);
            }
          }
        }

        // Sort by date (most recent first)
        _givenReferrals.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        setState(() {
          final count = _extractTotalCount(data);
          if (count != null) {
            _referralsGivenCount = count;
          }
          _isLoadingGiven = false;
        });
      } else {
        setState(() {
          _isLoadingGiven = false;
          _errorMessage = 'Failed to load referrals';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingGiven = false;
          _errorMessage = 'Error loading referrals: ${e.toString()}';
        });
      }
    }
  }

  Future<void> _loadReceivedReferrals() async {
    setState(() {
      _isLoadingReceived = true;
      _errorMessage = null;
    });

    try {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          setState(() {
            _isLoadingReceived = false;
            _errorMessage = 'Please login again to continue';
          });
        }
        return;
      }

      final response = await _apiService.get(
        '/activities/referrals?filter=received',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List<dynamic> items = _extractItems(data);

        _receivedReferrals.clear();
        for (var item in items) {
          if (item is Map<String, dynamic>) {
            final referral = _mapToReferralModel(item, false);
            if (referral != null) {
              _receivedReferrals.add(referral);
            }
          }
        }

        // Sort by date (most recent first)
        _receivedReferrals.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        setState(() {
          final count = _extractTotalCount(data);
          if (count != null) {
            _referralsReceivedCount = count;
          }
          _isLoadingReceived = false;
        });
      } else {
        setState(() {
          _isLoadingReceived = false;
          _errorMessage = 'Failed to load referrals';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingReceived = false;
          _errorMessage = 'Error loading referrals: ${e.toString()}';
        });
      }
    }
  }

  Future<void> _loadStats() async {
    try {
      final authStorage = AuthStorage();
      final userId = await authStorage.getUserId();
      if (userId == null || userId.isEmpty) {
        return;
      }

      final response = await _apiService.get(
        '/referrals/stats/$userId',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final counts = data['data']['counts'];
          if (counts != null) {
            setState(() {
              _referralsGivenCount = counts['referrals_given'] is int
                  ? counts['referrals_given'] as int
                  : int.tryParse(counts['referrals_given']?.toString() ?? '') ??
                        0;
              _referralsReceivedCount = counts['referrals_received'] is int
                  ? counts['referrals_received'] as int
                  : int.tryParse(
                          counts['referrals_received']?.toString() ?? '',
                        ) ??
                        0;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading referral stats: $e');
    }
  }

  int? _extractTotalCount(dynamic data) {
    try {
      if (data is Map<String, dynamic>) {
        if (data['data'] is Map<String, dynamic>) {
          final dataMap = data['data'] as Map<String, dynamic>;
          if (dataMap['meta'] is Map<String, dynamic>) {
            final meta = dataMap['meta'] as Map<String, dynamic>;
            if (meta['total'] != null) {
              return int.tryParse(meta['total'].toString());
            }
          }
        }
        if (data['meta'] is Map<String, dynamic>) {
          final meta = data['meta'] as Map<String, dynamic>;
          if (meta['total'] != null) {
            return int.tryParse(meta['total'].toString());
          }
        }
        if (data['total'] != null) {
          return int.tryParse(data['total'].toString());
        }
      }
    } catch (_) {}
    return null;
  }

  int _getGivenCount() {
    final count = _referralsGivenCount ?? 0;
    return count > _givenReferrals.length ? count : _givenReferrals.length;
  }

  int _getReceivedCount() {
    final count = _referralsReceivedCount ?? 0;
    return count > _receivedReferrals.length ? count : _receivedReferrals.length;
  }

  List<dynamic> _extractItems(dynamic data) {
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is Map) {
        final dataMap = data['data'] as Map<String, dynamic>;
        if (dataMap.containsKey('items') && dataMap['items'] is List) {
          return dataMap['items'] as List<dynamic>;
        }
      } else if (data.containsKey('items') && data['items'] is List) {
        return data['items'] as List<dynamic>;
      } else if (data.containsKey('data') && data['data'] is List) {
        return data['data'] as List<dynamic>;
      }
    } else if (data is List) {
      return data;
    }
    return [];
  }

  Color _getStatusColor(int? statusId) {
    switch (statusId) {
      case 1: // Not Contacted Yet
        return Colors.grey.shade600;
      case 2: // Contacted
        return Colors.amber.shade700;
      case 3: // No Response
        return Colors.blue.shade600;
      case 4: // Got The Business
        return Colors.green.shade600;
      case 5: // Got things done
        return Colors.teal.shade600;
      case 6: // Did Not Get The Business
        return Colors.red.shade600;
      case 7: // Not a Good Fit
        return Colors.orange.shade700;
      case 8: // Confidential
        return Colors.blueGrey.shade800;
      default:
        return AppColor.textSecondary;
    }
  }


  ReferralModel? _mapToReferralModel(Map<String, dynamic> item, bool isGiven) {
    try {
      final id = item['id']?.toString() ?? '';
      final fromUserId = item['from_user_id']?.toString() ?? '';
      final toUserId = item['to_user_id']?.toString() ?? '';
      final referralType = item['referral_type']?.toString() ?? '';
      final referralDate = item['referral_date']?.toString() ?? '';
      final referralOf = item['referral_of']?.toString() ?? '';
      final phone = item['phone']?.toString() ?? '';
      final email = item['email']?.toString() ?? '';
      final address = item['address']?.toString() ?? '';
      final hotValue = item['hot_value'] is int
          ? item['hot_value'] as int
          : (item['hot_value'] is String
                ? int.tryParse(item['hot_value']) ?? 0
                : 0);
      final remarks = item['remarks']?.toString() ?? '';
      final isDeleted = item['is_deleted'] == true;

      final createdAtStr = item['created_at']?.toString() ?? '';
      final updatedAtStr = item['updated_at']?.toString() ?? '';

      DateTime createdAt;
      try {
        createdAt = DateTime.parse(createdAtStr);
      } catch (e) {
        createdAt = DateTime.now();
      }

      DateTime updatedAt;
      try {
        updatedAt = DateTime.parse(updatedAtStr);
      } catch (e) {
        updatedAt = DateTime.now();
      }

      DateTime? deletedAt;
      if (item['deleted_at'] != null) {
        try {
          deletedAt = DateTime.parse(item['deleted_at'].toString());
        } catch (e) {
          deletedAt = null;
        }
      }

      // Extract other user name and profile photo URL
      final otherUserName = item['other_user_name']?.toString() ?? 'Unknown';

      // Extract profile photo URL
      String? otherUserProfilePhotoUrl;
      if (item.containsKey('other_user_profile_photo_url')) {
        final value = item['other_user_profile_photo_url'];
        if (value != null) {
          final urlStr = value.toString().trim();
          if (urlStr.isNotEmpty && urlStr != 'null') {
            otherUserProfilePhotoUrl = urlStr;
          }
        }
      }

      // Clean up
      if (otherUserProfilePhotoUrl != null &&
          otherUserProfilePhotoUrl.trim().isEmpty) {
        otherUserProfilePhotoUrl = null;
      }

      // If URL is a file ID (not a full URL), construct the full URL
      if (otherUserProfilePhotoUrl != null &&
          otherUserProfilePhotoUrl.isNotEmpty &&
          !otherUserProfilePhotoUrl.startsWith('http://') &&
          !otherUserProfilePhotoUrl.startsWith('https://')) {
        otherUserProfilePhotoUrl =
            '${ApiEndpoints.baseUrl}/files/$otherUserProfilePhotoUrl';
      }

      final statusId = item['status_id'] is int
          ? item['status_id'] as int
          : (item['status_id'] is String
                ? int.tryParse(item['status_id'].toString())
                : null);

      String? status;
      if (item['status'] != null) {
        if (item['status'] is Map) {
          status = item['status']['name']?.toString();
        } else {
          status = item['status']?.toString();
        }
      }

      return ReferralModel(
        id: id,
        fromUserId: fromUserId,
        toUserId: toUserId,
        referralType: referralType,
        referralDate: referralDate,
        referralOf: referralOf,
        phone: phone,
        email: email,
        address: address,
        hotValue: hotValue,
        remarks: remarks,
        isDeleted: isDeleted,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
        otherUserName: otherUserName,
        isGiven: isGiven,
        otherUserProfilePhotoUrl: otherUserProfilePhotoUrl,
        statusId: statusId,
        status: status,
      );
    } catch (e) {
      debugPrint('Error mapping referral: $e');
      return null;
    }
  }

  List<ReferralModel> _getFilteredReferrals(List<ReferralModel> referrals) {
    if (_searchController.text.isEmpty) {
      return referrals;
    }
    final query = _searchController.text.toLowerCase();
    return referrals.where((referral) {
      return referral.otherUserName.toLowerCase().contains(query) ||
          referral.referralOf.toLowerCase().contains(query) ||
          referral.email.toLowerCase().contains(query) ||
          referral.phone.contains(query) ||
          referral.remarks.toLowerCase().contains(query);
    }).toList();
  }

  Widget _buildAvatarImage(String? photoUrl) {
    String? cleanUrl;
    if (photoUrl != null) {
      cleanUrl = photoUrl.trim();
      if (cleanUrl.isEmpty || cleanUrl == 'null' || cleanUrl == 'Null') {
        cleanUrl = null;
      }
    }

    final hasValidUrl = cleanUrl != null && cleanUrl.isNotEmpty;

    return Container(
      width: 48.0,
      height: 48.0,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4.0,
            offset: Offset(0, 2.0),
          ),
        ],
      ),
      padding: EdgeInsets.all(1.0),
      child: Container(
        width: 44.0,
        height: 44.0,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColor.primaryUltraLight,
        ),
        child: hasValidUrl
            ? ClipOval(
                child: Image.network(
                  cleanUrl,
                  width: 44.0,
                  height: 44.0,
                  fit: BoxFit.cover,
                  cacheWidth: 88,
                  cacheHeight: 88,
                  headers: {'Accept': 'image/*'},
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 44.0,
                      height: 44.0,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColor.primaryUltraLight,
                      ),
                      child: Icon(
                        Icons.person,
                        color: AppColor.buttonbackgroundcolor,
                        size: 24.0,
                      ),
                    );
                  },
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      width: 44.0,
                      height: 44.0,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColor.primaryUltraLight,
                      ),
                      child: Center(
                        child: SizedBox(
                          width: 20.0,
                          height: 20.0,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.0,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColor.buttonbackgroundcolor,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  frameBuilder:
                      (context, child, frame, wasSynchronouslyLoaded) {
                        if (wasSynchronouslyLoaded) return child;
                        return AnimatedOpacity(
                          opacity: frame == null ? 0 : 1,
                          duration: const Duration(milliseconds: 200),
                          child: child,
                        );
                      },
                ),
              )
            : Icon(
                Icons.person,
                color: AppColor.buttonbackgroundcolor,
                size: 24.0,
              ),
      ),
    );
  }

  Widget _buildCustomTab(String label, int count, int index) {
    return GestureDetector(
      onTap: () {
        _tabController.animateTo(index);
      },
      child: AnimatedBuilder(
        animation: _tabController,
        builder: (context, child) {
          // Calculate the selection value based on animation
          // TabController animation value ranges from 0.0 to (length-1)
          final double value = _tabController.animation!.value;
          // Calculate how "selected" this tab is (1.0 = fully selected, 0.0 = not selected)
          final double selectionValue =
              1.0 - (value - index).abs().clamp(0.0, 1.0);
          final isSelected = selectionValue > 0.5;

          return Container(
            padding: EdgeInsets.symmetric(vertical: 10.0),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Color.lerp(
                    Colors.transparent,
                    AppColor.buttonbackgroundcolor,
                    selectionValue,
                  )!,
                  width: 1.0,
                ),
              ),
            ),
            child: Center(
              child: Text(
                '$label ($count)',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    (isSelected
                            ? AppTypography.tabLabelSelected
                            : AppTypography.tabLabel)
                        .copyWith(
                          color: Color.lerp(
                            AppColor.textSecondary,
                            AppColor.buttonbackgroundcolor,
                            selectionValue,
                          ),
                        ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 0,
          ),
          body: SizedBox.expand(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Center(
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                            : null,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Colors.white,
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.broken_image_rounded,
                            size: 64,
                            color: Colors.white70,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Failed to load image',
                            style: AppTypography.body.withColor(Colors.white70),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = 16.0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SharedAppBar(title: Text('Referrals')),
      body: Column(
        children: [
          // Header Section with Title and Subtitle
          Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              8.0,
              horizontalPadding,
              16.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Text('Referrals', style: AppTypography.headingLarge),
                // SizedBox(height: 6.0),
                Text(
                  'Manage your referral network',
                  style: AppTypography.body.withColor(AppColor.textSecondary),
                ),
                SizedBox(height: 20.0),
                // Custom Tabs with Underline Indicator
                Row(
                  children: [
                    Expanded(
                      child: _buildCustomTab('Given', _getGivenCount(), 0),
                    ),
                    SizedBox(width: 8.0),
                    Expanded(
                      child: _buildCustomTab(
                        'Received',
                        _getReceivedCount(),
                        1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Search Bar
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name or location...',
                hintStyle: AppTypography.bodyMedium.withColor(
                  AppColor.textTertiary,
                ),
                prefixIcon: Icon(
                  Icons.search,
                  color: AppColor.iconSecondary,
                  size: 24.0,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.clear,
                          color: AppColor.iconSecondary,
                          size: 22.0,
                        ),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                          });
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColor.backgroundLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: BorderSide(
                    color: AppColor.buttonbackgroundcolor,
                    width: 1.0,
                  ),
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 12.0,
                ),
              ),
              onChanged: (value) {
                setState(() {});
              },
            ),
          ),
          SizedBox(height: 16.0),
          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildGivenTab(horizontalPadding),
                _buildReceivedTab(horizontalPadding),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(right: horizontalPadding),
        child: Container(
          width: 180.0,
          height: 52.0,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.0),
            color: AppColor.buttonbackgroundcolor,
            boxShadow: [
              BoxShadow(
                color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.3),
                blurRadius: 8.0,
                offset: Offset(0, 4.0),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12.0),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ReferralPassedFormScreen(),
                  ),
                ).then((_) {
                  // Refresh data after returning from form
                  _loadStats();
                  _loadGivenReferrals();
                  _loadReceivedReferrals();
                });
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add, color: Colors.white, size: 24.0),
                  SizedBox(width: 8.0),
                  Flexible(
                    child: Text(
                      'Add Referral',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.button,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      // bottomNavigationBar: BottomNavBar(
      //   // Keep Home tab highlighted even on activity screens
      //   currentIndex: 0,
      //   onTap: (index) {
      //     // Close drawer if it's open before navigation
      //     try {
      //       final scaffold = Scaffold.of(context);
      //       if (scaffold.isDrawerOpen) {
      //         scaffold.closeDrawer();
      //         // Wait a frame for drawer to close before navigating
      //         WidgetsBinding.instance.addPostFrameCallback((_) {
      //           if (mounted) {
      //             setState(() {
      //               _currentIndex = index;
      //             });
      //             _performNavigation(index);
      //           }
      //         });
      //         return;
      //       }
      //     } catch (e) {
      //       // If context is not available, proceed with navigation
      //     }

      //     setState(() {
      //       _currentIndex = index;
      //     });
      //     _performNavigation(index);
      //   },
      // ),
    );
  }

  Widget _buildGivenTab(double horizontalPadding) {
    if (_isLoadingGiven) {
      return _buildShimmerList(horizontalPadding);
    }

    if (_errorMessage != null) {
      return _buildErrorState(_errorMessage!, _loadGivenReferrals);
    }

    final filtered = _getFilteredReferrals(_givenReferrals);

    if (filtered.isEmpty) {
      return _buildEmptyState(
        'No Referrals Given Yet',
        'Start sharing referrals with others!',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadGivenReferrals,
      color: AppColor.buttonbackgroundcolor,
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          16.0,
          horizontalPadding,
          80.0,
        ),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          return _buildReferralCard(filtered[index], index, horizontalPadding);
        },
      ),
    );
  }

  Widget _buildReceivedTab(double horizontalPadding) {
    if (_isLoadingReceived) {
      return _buildShimmerList(horizontalPadding);
    }

    if (_errorMessage != null) {
      return _buildErrorState(_errorMessage!, _loadReceivedReferrals);
    }

    final filtered = _getFilteredReferrals(_receivedReferrals);

    if (filtered.isEmpty) {
      return _buildEmptyState(
        'No Referrals Received Yet',
        'Referrals you receive will appear here',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadReceivedReferrals,
      color: AppColor.buttonbackgroundcolor,
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          16.0,
          horizontalPadding,
          80.0,
        ),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          return _buildReferralCard(filtered[index], index, horizontalPadding);
        },
      ),
    );
  }

  Widget _buildReferralCard(
    ReferralModel referral,
    int index,
    double horizontalPadding,
  ) {
    return Container(
      margin: EdgeInsets.only(bottom: 16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16.0),
          onTap: () {},
          child: Padding(
            padding: EdgeInsets.all(18.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Avatar, Name, Status
                Row(
                  children: [
                    // Profile Picture
                    GestureDetector(
                      onTap: () {
                        final photoUrl = referral.otherUserProfilePhotoUrl;
                        if (photoUrl != null && photoUrl.isNotEmpty) {
                          _showFullScreenImage(context, photoUrl);
                        }
                      },
                      child: _buildAvatarImage(
                        referral.otherUserProfilePhotoUrl,
                      ),
                    ),
                    SizedBox(width: 12.0),
                    // Name and Date
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            referral.otherUserName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleSmall,
                          ),
                          SizedBox(height: 6.0),
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_today,
                                size: 20.0,
                                color: AppColor.iconSecondary,
                              ),
                              SizedBox(width: 6.0),
                              Flexible(
                                child: Text(
                                  referral.formattedReferralDate,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.caption,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Badge showing "Given" or "Received"
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.0,
                        vertical: 8.0,
                      ),
                      decoration: BoxDecoration(
                        color: referral.isGiven
                            ? AppColor.buttonbackgroundcolor
                            : Colors.green.shade600,
                        borderRadius: BorderRadius.circular(20.0),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            referral.isGiven
                                ? Icons.arrow_upward
                                : Icons.arrow_downward,
                            size: 20.0,
                            color: Colors.white,
                          ),
                          SizedBox(width: 6.0),
                          Flexible(
                            child: Text(
                              referral.isGiven ? 'Given' : 'Received',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.labelSmall.semiBold
                                  .withColor(Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14.0),
                // Divider
                Divider(height: 1, thickness: 1.0, color: Colors.grey.shade200),
                SizedBox(height: 14.0),
                // Referral Type
                Padding(
                  padding: EdgeInsets.only(bottom: 12.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.category_outlined,
                        size: 22.0,
                        color: AppColor.iconSecondary,
                      ),
                      SizedBox(width: 10.0),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Referral Type',
                              style: AppTypography.labelSmall,
                            ),
                            SizedBox(height: 4.0),
                            Text(
                              referral.referralTypeDisplay,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.listTitle.semiBold,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Phone
                if (referral.phone.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(bottom: 12.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.phone_outlined,
                          size: 22.0,
                          color: AppColor.iconSecondary,
                        ),
                        SizedBox(width: 10.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Phone', style: AppTypography.labelSmall),
                              SizedBox(height: 4.0),
                              Text(
                                referral.phone,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.listTitle.semiBold,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                // Email
                if (referral.email.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(bottom: 12.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.email_outlined,
                          size: 22.0,
                          color: AppColor.iconSecondary,
                        ),
                        SizedBox(width: 10.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Email', style: AppTypography.labelSmall),
                              SizedBox(height: 4.0),
                              Text(
                                referral.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.listTitle.semiBold,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                // Status Section
                if (referral.status != null && referral.status!.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(bottom: 12.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 22.0,
                          color: AppColor.iconSecondary,
                        ),
                        SizedBox(width: 10.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Status', style: AppTypography.labelSmall),
                              SizedBox(height: 4.0),
                              Text(
                                referral.status!,
                                style: AppTypography.listTitle.semiBold.copyWith(
                                  color: _getStatusColor(referral.statusId),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                // Update Button for Received Referrals
                if (!referral.isGiven) ...[
                  SizedBox(height: 8.0),
                  Divider(height: 1, thickness: 1.0, color: Colors.grey.shade200),
                  SizedBox(height: 12.0),
                  Align(
                    alignment: Alignment.centerRight,
                    child: SizedBox(
                      height: 38.0,
                      child: OutlinedButton(
                        onPressed: () => _showUpdateStatusBottomSheet(referral),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: AppColor.buttonbackgroundcolor, width: 1.0),
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.0),
                          ),
                        ),
                        child: Text(
                          'Update Referral Status',
                          style: AppTypography.bodyMedium.semiBold.copyWith(
                            color: AppColor.buttonbackgroundcolor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showUpdateStatusBottomSheet(ReferralModel referral) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      builder: (context) {
        List<Map<String, dynamic>> statusOptions = [];
        bool isLoadingOptions = true;

        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheetState) {
            // Fetch status options if not loaded
            if (isLoadingOptions && statusOptions.isEmpty) {
              Future.microtask(() async {
                try {
                  final response = await _apiService.get(
                    '/activities/referrals/statuses',
                    requiresAuth: true,
                  );
                  if (response.statusCode == 200 || response.statusCode == 201) {
                    final decoded = jsonDecode(response.body);
                    if (decoded['success'] == true && decoded['data'] is List) {
                      setSheetState(() {
                        statusOptions = List<Map<String, dynamic>>.from(decoded['data']);
                        isLoadingOptions = false;
                      });
                      return;
                    }
                  }
                  throw Exception('Failed to load statuses');
                } catch (e) {
                  // Fallback to default options
                  setSheetState(() {
                    statusOptions = [
                      { "id": 1, "name": "Not Contacted Yet" },
                      { "id": 2, "name": "Contacted" },
                      { "id": 3, "name": "No Response" },
                      { "id": 4, "name": "Got The Business" },
                      { "id": 5, "name": "Got things done" },
                      { "id": 6, "name": "Did Not Get The Business" },
                      { "id": 7, "name": "Not a Good Fit" },
                      { "id": 8, "name": "Confidential" }
                    ];
                    isLoadingOptions = false;
                  });
                }
              });
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.85,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back_ios, size: 20.0, color: Colors.black87),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const Spacer(),
                          Text(
                            'UPDATE STATUS',
                            style: AppTypography.title.copyWith(
                              color: Colors.black87,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const Spacer(),
                          const SizedBox(width: 48.0), // Spacer to balance back button
                        ],
                      ),
                    ),
                    const Divider(height: 1),

                    // Body
                    if (isLoadingOptions)
                      const SizedBox(
                        height: 250,
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          physics: const ClampingScrollPhysics(),
                          itemCount: statusOptions.length,
                          separatorBuilder: (context, index) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final status = statusOptions[index];
                            final statusId = status['id'] as int;
                            final statusName = status['name']?.toString() ?? '';
                            final isSelected = referral.statusId == statusId;
                            final color = _getStatusColor(statusId);

                             return InkWell(
                              onTap: () async {
                                final cleanName = statusName.trim().toLowerCase();
                                if (statusId == 4 || cleanName == 'got the business') {
                                  // Got The Business -> Business Deal Form
                                  Navigator.pop(context);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => DealFormScreen(
                                        referralId: referral.id,
                                        toUserId: referral.fromUserId,
                                      ),
                                    ),
                                  ).then((val) {
                                    if (val == true) {
                                      _loadStats();
                                      _loadGivenReferrals();
                                      _loadReceivedReferrals();
                                    }
                                  });
                                } else if (statusId == 5 || cleanName == 'got things done') {
                                  // Got things done -> Testimonial Form
                                  Navigator.pop(context);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => TestimonialFormScreen(
                                        referralId: referral.id,
                                        toUserId: referral.fromUserId,
                                      ),
                                    ),
                                  ).then((val) {
                                    if (val == true) {
                                      _loadStats();
                                      _loadGivenReferrals();
                                      _loadReceivedReferrals();
                                    }
                                  });
                                } else {
                                  // Other Status -> PATCH Update API
                                  final scaffoldMessenger = ScaffoldMessenger.of(context);
                                  Navigator.pop(context);
                                  
                                  try {
                                    final response = await _apiService.patch(
                                      '/activities/referrals/${referral.id}/status',
                                      body: {'status_id': statusId},
                                      requiresAuth: true,
                                    );
                                    if (response.statusCode == 200 || response.statusCode == 201) {
                                      scaffoldMessenger.showSnackBar(
                                        const SnackBar(
                                          content: Text('Status updated successfully!'),
                                          backgroundColor: Colors.green,
                                        ),
                                      );
                                      _loadStats();
                                      _loadGivenReferrals();
                                      _loadReceivedReferrals();
                                    } else {
                                      throw Exception('Failed to update status');
                                    }
                                  } catch (e) {
                                    scaffoldMessenger.showSnackBar(
                                      SnackBar(
                                        content: Text('Error updating status: ${e.toString()}'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                }
                              },
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
                                      child: Text(
                                        statusName,
                                        style: AppTypography.body.copyWith(
                                          color: Colors.black87,
                                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 50.0,
                                    height: 50.0,
                                    color: color,
                                    child: isSelected
                                        ? const Icon(Icons.check, color: Colors.white, size: 22.0)
                                        : null,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildShimmerList(double horizontalPadding) {
    return ListView.builder(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: 20.0,
      ),
      itemCount: 5,
      itemBuilder: (context, index) {
        return Container(
          margin: EdgeInsets.only(bottom: 16.0),
          height: 200.0,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.0),
          ),
          child: ShimmerWidget(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(20.0),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(String title, String message) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.handshake_outlined,
              size: 96.0,
              color: AppColor.iconSecondary,
            ),
            SizedBox(height: 24.0),
            Text(
              title,
              style: AppTypography.headingMedium,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8.0),
            Text(
              message,
              style: AppTypography.body.withColor(AppColor.textSecondary),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 65.0, color: AppColor.error),
            SizedBox(height: 16.0),
            Text(
              'Error',
              style: AppTypography.headingMedium.withColor(AppColor.error),
            ),
            SizedBox(height: 8.0),
            Text(
              message,
              style: AppTypography.body.withColor(AppColor.textSecondary),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 24.0),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: Icon(Icons.refresh, size: 20),
              label: Text(
                'Retry',
                style: AppTypography.body.withColor(Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.buttonbackgroundcolor,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
