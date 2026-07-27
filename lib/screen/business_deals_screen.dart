import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/screen/deal_form_screen.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import 'dart:convert';
import 'package:intl/intl.dart';

class BusinessDealsScreen extends StatefulWidget {
  final int? initialTab;

  const BusinessDealsScreen({super.key, this.initialTab});

  @override
  State<BusinessDealsScreen> createState() => _BusinessDealsScreenState();
}

class _BusinessDealsScreenState extends State<BusinessDealsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  bool _isLoadingGiven = false;
  bool _isLoadingReceived = false;
  List<Map<String, dynamic>> _givenDeals = [];
  List<Map<String, dynamic>> _receivedDeals = [];
  String? _errorGiven;
  String? _errorReceived;

  int? _businessDealsGivenCount;
  int? _businessDealsReceivedCount;

  @override
  void initState() {
    super.initState();
    final initialIndex = widget.initialTab ?? 0;
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: initialIndex,
    );
    _loadGivenDeals();
    _loadReceivedDeals();
    _loadStats();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Returns the initials from a display name (e.g., "Dhvanit Khatrani" → "DK")
  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (parts.isNotEmpty && parts[0].length >= 2) {
      return parts[0].substring(0, 2).toUpperCase();
    } else if (parts.isNotEmpty && parts[0].isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return '?';
  }

  Future<void> _loadGivenDeals() async {
    setState(() {
      _isLoadingGiven = true;
      _errorGiven = null;
    });

    try {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          setState(() {
            _isLoadingGiven = false;
            _errorGiven = 'Please login again to continue';
          });
        }
        return;
      }

      final apiService = ApiService();
      final response = await apiService.get(
        '/activities/business-deals?filter=given',
        requiresAuth: true,
      );

      if (mounted) {
        if (response.statusCode == 200 || response.statusCode == 201) {
          try {
            final data = jsonDecode(response.body);
            List<Map<String, dynamic>> deals = [];

            if (data is Map<String, dynamic>) {
              if (data.containsKey('data') && data['data'] is Map) {
                final dataMap = data['data'] as Map<String, dynamic>;
                if (dataMap.containsKey('items') && dataMap['items'] is List) {
                  deals = List<Map<String, dynamic>>.from(dataMap['items']);
                }
              } else if (data.containsKey('items') && data['items'] is List) {
                deals = List<Map<String, dynamic>>.from(data['items']);
              } else if (data.containsKey('data') && data['data'] is List) {
                deals = List<Map<String, dynamic>>.from(data['data']);
              }
            } else if (data is List) {
              deals = List<Map<String, dynamic>>.from(data);
            }

            setState(() {
              final count = _extractTotalCount(data);
              if (count != null) {
                _businessDealsGivenCount = count;
              }
              _givenDeals = deals;
              _isLoadingGiven = false;
            });
          } catch (e) {
            setState(() {
              _isLoadingGiven = false;
              _errorGiven = 'Error parsing response: ${e.toString()}';
            });
          }
        } else {
          String errorMessage = 'Failed to load given deals';
          try {
            if (response.body.isNotEmpty) {
              final errorData = jsonDecode(response.body);
              errorMessage =
                  errorData['message'] ??
                  errorData['error'] ??
                  'Failed to load given deals (Status: ${response.statusCode})';
            }
          } catch (e) {
            errorMessage =
                'Failed to load given deals (Status: ${response.statusCode})';
          }

          setState(() {
            _isLoadingGiven = false;
            _errorGiven = errorMessage;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingGiven = false;
          _errorGiven = 'Error loading given deals: ${e.toString()}';
        });
      }
    }
  }

  Future<void> _loadReceivedDeals() async {
    setState(() {
      _isLoadingReceived = true;
      _errorReceived = null;
    });

    try {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          setState(() {
            _isLoadingReceived = false;
            _errorReceived = 'Please login again to continue';
          });
        }
        return;
      }

      final apiService = ApiService();
      final response = await apiService.get(
        '/activities/business-deals?filter=received',
        requiresAuth: true,
      );

      if (mounted) {
        if (response.statusCode == 200 || response.statusCode == 201) {
          try {
            final data = jsonDecode(response.body);
            List<Map<String, dynamic>> deals = [];

            if (data is Map<String, dynamic>) {
              if (data.containsKey('data') && data['data'] is Map) {
                final dataMap = data['data'] as Map<String, dynamic>;
                if (dataMap.containsKey('items') && dataMap['items'] is List) {
                  deals = List<Map<String, dynamic>>.from(dataMap['items']);
                }
              } else if (data.containsKey('items') && data['items'] is List) {
                deals = List<Map<String, dynamic>>.from(data['items']);
              } else if (data.containsKey('data') && data['data'] is List) {
                deals = List<Map<String, dynamic>>.from(data['data']);
              }
            } else if (data is List) {
              deals = List<Map<String, dynamic>>.from(data);
            }

            setState(() {
              final count = _extractTotalCount(data);
              if (count != null) {
                _businessDealsReceivedCount = count;
              }
              _receivedDeals = deals;
              _isLoadingReceived = false;
            });
          } catch (e) {
            setState(() {
              _isLoadingReceived = false;
              _errorReceived = 'Error parsing response: ${e.toString()}';
            });
          }
        } else {
          String errorMessage = 'Failed to load received deals';
          try {
            if (response.body.isNotEmpty) {
              final errorData = jsonDecode(response.body);
              errorMessage =
                  errorData['message'] ??
                  errorData['error'] ??
                  'Failed to load received deals (Status: ${response.statusCode})';
            }
          } catch (e) {
            errorMessage =
                'Failed to load received deals (Status: ${response.statusCode})';
          }

          setState(() {
            _isLoadingReceived = false;
            _errorReceived = errorMessage;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingReceived = false;
          _errorReceived = 'Error loading received deals: ${e.toString()}';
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

      final apiService = ApiService();
      final response = await apiService.get(
        '/users/$userId/business-deals/stats',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final stats = data['data'];
          setState(() {
            _businessDealsGivenCount = stats['business_deals_given'] is int
                ? stats['business_deals_given'] as int
                : int.tryParse(
                        stats['business_deals_given']?.toString() ?? '',
                      ) ??
                      0;
            _businessDealsReceivedCount =
                stats['business_deals_received'] is int
                ? stats['business_deals_received'] as int
                : int.tryParse(
                        stats['business_deals_received']?.toString() ?? '',
                      ) ??
                      0;
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading business deals stats: $e');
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
    return _businessDealsGivenCount ?? _givenDeals.length;
  }

  int _getReceivedCount() {
    return _businessDealsReceivedCount ?? _receivedDeals.length;
  }

  String _formatCurrency(String amount) {
    try {
      final value = double.parse(amount);
      return NumberFormat.currency(symbol: '₹', decimalDigits: 0).format(value);
    } catch (e) {
      return amount;
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('MMM dd, yyyy').format(date);
    } catch (e) {
      return dateString;
    }
  }

  List<Map<String, dynamic>> _getFilteredGivenDeals() {
    if (_searchController.text.isEmpty) {
      return _givenDeals;
    }
    final query = _searchController.text.toLowerCase();
    return _givenDeals.where((deal) {
      final otherUserName =
          deal['other_user_name']?.toString().toLowerCase() ?? '';
      final dealAmount = deal['deal_amount']?.toString() ?? '';
      final comment = deal['comment']?.toString().toLowerCase() ?? '';
      final dealDate = deal['deal_date']?.toString() ?? '';
      return otherUserName.contains(query) ||
          dealAmount.contains(query) ||
          comment.contains(query) ||
          dealDate.contains(query);
    }).toList();
  }

  List<Map<String, dynamic>> _getFilteredReceivedDeals() {
    if (_searchController.text.isEmpty) {
      return _receivedDeals;
    }
    final query = _searchController.text.toLowerCase();
    return _receivedDeals.where((deal) {
      final otherUserName =
          deal['other_user_name']?.toString().toLowerCase() ?? '';
      final dealAmount = deal['deal_amount']?.toString() ?? '';
      final comment = deal['comment']?.toString().toLowerCase() ?? '';
      final dealDate = deal['deal_date']?.toString() ?? '';
      return otherUserName.contains(query) ||
          dealAmount.contains(query) ||
          comment.contains(query) ||
          dealDate.contains(query);
    }).toList();
  }

  Widget _buildDealCard(Map<String, dynamic> deal) {
    final otherUserName = deal['other_user_name']?.toString() ?? 'Unknown';
    final profilePhotoUrl = deal['other_user_profile_photo_url']?.toString();
    final dealAmount = deal['deal_amount']?.toString() ?? '0.00';
    final dealDate = deal['deal_date']?.toString() ?? '';
    final businessType = deal['business_type']?.toString() ?? '';
    final comment = deal['comment']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with profile, name, date, badge, and amount
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Image - Clickable
                GestureDetector(
                  onTap: () {
                    if (profilePhotoUrl != null &&
                        profilePhotoUrl.isNotEmpty &&
                        profilePhotoUrl.startsWith('http')) {
                      _showFullScreenImage(context, profilePhotoUrl);
                    }
                  },
                  child:
                      profilePhotoUrl != null &&
                          profilePhotoUrl.isNotEmpty &&
                          profilePhotoUrl.startsWith('http')
                      ? CircleAvatar(
                          radius: AppAvatarSizes.medium,
                          backgroundColor: AppColor.primaryUltraLight,
                          backgroundImage: NetworkImage(profilePhotoUrl),
                        )
                      : CircleAvatar(
                          radius: AppAvatarSizes.medium,
                          backgroundColor: AppColor.buttonbackgroundcolor,
                          child: Text(
                            _getInitials(otherUserName),
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: AppAvatarSizes.medium * 0.7,
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                // Name, Date, and Comment - Expanded to use available space
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name
                      Text(
                        otherUserName,
                        style: AppTypography.h5.copyWith(
                          color: AppColor.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      // Date
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today,
                            size: 13,
                            color: AppColor.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatDate(dealDate),
                            style: AppTypography.caption.copyWith(
                              color: AppColor.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      // Comment
                      if (comment.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          comment,
                          style: AppTypography.listSubtitle.copyWith(
                            color: AppColor.textBody,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Right side: Deal Type Badge and Amount
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Business Type Badge - First
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: businessType == 'repeat'
                            ? AppColor.successLight
                            : AppColor.infoLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        businessType == 'repeat' ? 'Repeat' : 'New',
                        style: AppTypography.captionSmall.copyWith(
                          fontWeight: FontWeight.w600,
                          color: businessType == 'repeat'
                              ? AppColor.success
                              : AppColor.info,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Deal Amount - Below badge
                    Text(
                      _formatCurrency(dealAmount),
                      style: AppTypography.h4.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColor.primary,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.business_center_outlined,
              size: 64,
              color: AppColor.textTertiary,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: AppTypography.bodyLarge.copyWith(
                color: AppColor.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String error, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppColor.error),
            const SizedBox(height: 16),
            Text(
              error,
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleBackNavigation() {
    // Navigate to HomeScreen (which has the drawer) instead of just popping
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => MainLayoutScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          // Handle back button press - navigate to HomeScreen (drawer)
          _handleBackNavigation();
        }
      },
      child: Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: SharedAppBar(
          title: Text('Business Deals'),
          bottom: TabBar(
            controller: _tabController,
            labelColor: AppColor.primary,
            unselectedLabelColor: AppColor.textSecondary,
            indicatorColor: AppColor.primary,
            indicatorWeight: 3,
            tabs: [
              Tab(text: 'Received (${_getReceivedCount()})'),
              Tab(text: 'Given (${_getGivenCount()})'),
            ],
          ),
        ),
        body: Column(
          children: [
            // Search Bar
            Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search By Name, Amount, Or Comment...',
                  hintStyle: AppTypography.bodySmall.copyWith(
                    color: AppColor.textTertiary,
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: AppColor.iconSecondary,
                    size: 22,
                  ),
                  suffixIcon: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _searchController,
                    builder: (context, value, child) {
                      return value.text.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.clear,
                                color: AppColor.iconSecondary,
                                size: 20,
                              ),
                              onPressed: () {
                                setState(() {
                                  _searchController.clear();
                                });
                              },
                            )
                          : const SizedBox.shrink();
                    },
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                onChanged: (value) {
                  setState(() {});
                },
              ),
            ),
            // Tab Content
            Expanded(
              child: AccessControlService.isFreePeer
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 64,
                              color: AppColor.primary,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Premium Feature',
                              style: AppTypography.h3.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Upgrade to premium to view business deals.',
                              textAlign: TextAlign.center,
                              style: AppTypography.bodyMedium.copyWith(color: AppColor.textSecondary),
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColor.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () {
                                Navigator.push(context, SubscriptionScreen.route());
                              },
                              child: const Text('Upgrade Now'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : TabBarView(
                      controller: _tabController,
                children: [
                  // Given Deals Tab (Tab 0)
                  Builder(
                    builder: (context) {
                      if (_isLoadingGiven) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (_errorGiven != null) {
                        return _buildErrorState(_errorGiven!, _loadGivenDeals);
                      }
                      final filtered = _getFilteredGivenDeals();
                      if (filtered.isEmpty && _givenDeals.isNotEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.search_off,
                                  size: 64,
                                  color: AppColor.textTertiary,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No deals found',
                                  style: AppTypography.h4.copyWith(
                                    color: AppColor.textHeading,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Try adjusting your search',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColor.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      if (filtered.isEmpty) {
                        return RefreshIndicator(
                          onRefresh: _loadGivenDeals,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: SizedBox(
                              height: MediaQuery.of(context).size.height * 0.5,
                              child: _buildEmptyState('No Deals Given Yet'),
                            ),
                          ),
                        );
                      }
                      return RefreshIndicator(
                        onRefresh: _loadGivenDeals,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            return _buildDealCard(filtered[index]);
                          },
                        ),
                      );
                    },
                  ),
                  // Received Deals Tab (Tab 1)
                  Builder(
                    builder: (context) {
                      if (_isLoadingReceived) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (_errorReceived != null) {
                        return _buildErrorState(
                          _errorReceived!,
                          _loadReceivedDeals,
                        );
                      }
                      final filtered = _getFilteredReceivedDeals();
                      if (filtered.isEmpty && _receivedDeals.isNotEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.search_off,
                                  size: 64,
                                  color: AppColor.textTertiary,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No deals found',
                                  style: AppTypography.h4.copyWith(
                                    color: AppColor.textHeading,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Try adjusting your search',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColor.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      if (filtered.isEmpty) {
                        return RefreshIndicator(
                          onRefresh: _loadReceivedDeals,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: SizedBox(
                              height: MediaQuery.of(context).size.height * 0.5,
                              child: _buildEmptyState('No Deals Received Yet'),
                            ),
                          ),
                        );
                      }
                      return RefreshIndicator(
                        onRefresh: _loadReceivedDeals,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            return _buildDealCard(filtered[index]);
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const DealFormScreen()),
            );
            if (!context.mounted) return;
            _loadGivenDeals();
            _loadReceivedDeals();
          },
          backgroundColor: AppColor.primary,
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text(
            'Add Business Deal',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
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
        //             _performNavigation(index);
        //           }
        //         });
        //         return;
        //       }
        //     } catch (e) {
        //       // If context is not available, proceed with navigation
        //     }

        //     _performNavigation(index);
        //   },
        // ),
      ),
    );
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: SharedAppBar(
            backgroundColor: Colors.black,
            // iconTheme: const IconThemeData(color: Colors.white),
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
}
