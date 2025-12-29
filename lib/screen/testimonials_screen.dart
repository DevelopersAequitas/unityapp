import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/models/testimonial_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/screen/testimonial_form_screen.dart';
import 'package:unity/screen/feed_screen.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/profile_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'dart:convert';

class TestimonialsScreen extends StatefulWidget {
  const TestimonialsScreen({super.key});

  @override
  State<TestimonialsScreen> createState() => _TestimonialsScreenState();
}

class _TestimonialsScreenState extends State<TestimonialsScreen>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 2;
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  // Data from API
  final List<TestimonialModel> _givenTestimonials = [];
  final List<TestimonialModel> _receivedTestimonials = [];
  bool _isLoadingGiven = false;
  bool _isLoadingReceived = false;
  String? _errorMessage;
  final ApiService _apiService = ApiService();
  
  // Default user image path
  static const String defaultUserImage = 'assets/unity.png';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _loadTabData(_tabController.index);
      }
    });
    // Load given testimonials initially
    _loadGivenTestimonials();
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
        if (_givenTestimonials.isEmpty && !_isLoadingGiven) {
          _loadGivenTestimonials();
        }
        break;
      case 1: // Received
        if (_receivedTestimonials.isEmpty && !_isLoadingReceived) {
          _loadReceivedTestimonials();
        }
        break;
    }
  }

  Future<void> _loadGivenTestimonials() async {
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
        '/activities/testimonials?filter=given',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List<dynamic> items = _extractItems(data);

        _givenTestimonials.clear();
        for (var item in items) {
          if (item is Map<String, dynamic>) {
            final testimonial = _mapToTestimonialModel(item, true);
            if (testimonial != null) {
              _givenTestimonials.add(testimonial);
            }
          }
        }

        // Sort by date (most recent first)
        _givenTestimonials.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        setState(() {
          _isLoadingGiven = false;
        });
      } else {
        setState(() {
          _isLoadingGiven = false;
          _errorMessage = 'Failed to load testimonials';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingGiven = false;
          _errorMessage = 'Error loading testimonials: ${e.toString()}';
        });
      }
    }
  }

  Future<void> _loadReceivedTestimonials() async {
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
        '/activities/testimonials?filter=received',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List<dynamic> items = _extractItems(data);

        _receivedTestimonials.clear();
        for (var item in items) {
          if (item is Map<String, dynamic>) {
            final testimonial = _mapToTestimonialModel(item, false);
            if (testimonial != null) {
              _receivedTestimonials.add(testimonial);
            }
          }
        }

        // Sort by date (most recent first)
        _receivedTestimonials.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        setState(() {
          _isLoadingReceived = false;
        });
      } else {
        setState(() {
          _isLoadingReceived = false;
          _errorMessage = 'Failed to load testimonials';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingReceived = false;
          _errorMessage = 'Error loading testimonials: ${e.toString()}';
        });
      }
    }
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

  TestimonialModel? _mapToTestimonialModel(Map<String, dynamic> item, bool isGiven) {
    try {
      final id = item['id']?.toString() ?? '';
      final fromUserId = item['from_user_id']?.toString() ?? '';
      final toUserId = item['to_user_id']?.toString() ?? '';
      final content = item['content']?.toString() ?? '';
      final media = item['media']?.toString();
      
      final createdAtStr = item['created_at']?.toString() ?? '';
      final updatedAtStr = item['updated_at']?.toString() ?? '';
      
      DateTime? createdAt;
      try {
        createdAt = DateTime.parse(createdAtStr);
      } catch (e) {
        createdAt = DateTime.now();
      }
      
      DateTime? updatedAt;
      try {
        updatedAt = DateTime.parse(updatedAtStr);
      } catch (e) {
        updatedAt = DateTime.now();
      }

      // Extract other user name and profile photo URL
      final otherUserName = item['other_user_name']?.toString() ?? 'Unknown';
      
      // Extract profile photo URL - try multiple field names and nested structures
      String? otherUserProfilePhotoUrl;
      
      // Method 1: Direct field access (primary)
      if (item.containsKey('other_user_profile_photo_url')) {
        final value = item['other_user_profile_photo_url'];
        if (value != null) {
          final urlStr = value.toString().trim();
          if (urlStr.isNotEmpty && urlStr != 'null') {
            otherUserProfilePhotoUrl = urlStr;
          }
        }
      }
      
      // Method 2: Alternative field names
      if (otherUserProfilePhotoUrl == null || otherUserProfilePhotoUrl.isEmpty) {
        final altFields = ['other_user_profile_photo', 'profile_photo_url', 'avatar_url', 'photo_url'];
        for (final field in altFields) {
          if (item.containsKey(field)) {
            final value = item[field];
            if (value != null) {
              final urlStr = value.toString().trim();
              if (urlStr.isNotEmpty && urlStr != 'null') {
                otherUserProfilePhotoUrl = urlStr;
                break;
              }
            }
          }
        }
      }
      
      // Method 3: Check nested structures (e.g., other_user object)
      if ((otherUserProfilePhotoUrl == null || otherUserProfilePhotoUrl.isEmpty) && 
          item.containsKey('other_user') && item['other_user'] is Map) {
        final otherUser = item['other_user'] as Map<String, dynamic>;
        if (otherUser.containsKey('profile_photo_url')) {
          final value = otherUser['profile_photo_url'];
          if (value != null) {
            final urlStr = value.toString().trim();
            if (urlStr.isNotEmpty && urlStr != 'null') {
              otherUserProfilePhotoUrl = urlStr;
            }
          }
        }
      }
      
      // Clean up - remove empty strings and "null" strings
      if (otherUserProfilePhotoUrl != null) {
        otherUserProfilePhotoUrl = otherUserProfilePhotoUrl.trim();
        if (otherUserProfilePhotoUrl.isEmpty || 
            otherUserProfilePhotoUrl == 'null' || 
            otherUserProfilePhotoUrl == 'Null') {
          otherUserProfilePhotoUrl = null;
        }
      }
      
      // If URL is a file ID (not a full URL), construct the full URL
      if (otherUserProfilePhotoUrl != null && 
          otherUserProfilePhotoUrl.isNotEmpty &&
          !otherUserProfilePhotoUrl.startsWith('http://') &&
          !otherUserProfilePhotoUrl.startsWith('https://')) {
        otherUserProfilePhotoUrl = 'https://peersunity.com/api/v1/files/$otherUserProfilePhotoUrl';
      }
      
      // Debug: Log the extracted URL for troubleshooting
      if (otherUserProfilePhotoUrl != null && otherUserProfilePhotoUrl.isNotEmpty) {
        debugPrint('✅ Extracted profile photo URL for ${otherUserName}: $otherUserProfilePhotoUrl');
      } else {
        debugPrint('⚠️ No profile photo URL found for ${otherUserName}');
        debugPrint('   Available keys: ${item.keys.toList()}');
        // Check if the field exists but is null
        if (item.containsKey('other_user_profile_photo_url')) {
          debugPrint('   other_user_profile_photo_url exists but value is: ${item['other_user_profile_photo_url']}');
        }
      }

      return TestimonialModel(
        id: id,
        fromUserId: fromUserId,
        toUserId: toUserId,
        content: content,
        media: media,
        createdAt: createdAt,
        updatedAt: updatedAt,
        otherUserName: otherUserName,
        isGiven: isGiven,
        otherUserProfilePhotoUrl: otherUserProfilePhotoUrl,
      );
    } catch (e) {
      return null;
    }
  }

  List<TestimonialModel> _getFilteredTestimonials(List<TestimonialModel> testimonials) {
    if (_searchController.text.isEmpty) {
      return testimonials;
    }
    final query = _searchController.text.toLowerCase();
    return testimonials.where((testimonial) {
      return testimonial.otherUserName.toLowerCase().contains(query) ||
          testimonial.content.toLowerCase().contains(query);
    }).toList();
  }

  Widget _buildAvatarImage(String? photoUrl) {
    // Clean and validate the URL
    String? cleanUrl;
    if (photoUrl != null) {
      cleanUrl = photoUrl.trim();
      if (cleanUrl.isEmpty || cleanUrl == 'null' || cleanUrl == 'Null') {
        cleanUrl = null;
      }
    }
    
    final hasValidUrl = cleanUrl != null && cleanUrl.isNotEmpty;

    // Debug: Print the URL being used
    if (hasValidUrl) {
      debugPrint('🖼️ Building avatar with URL: $cleanUrl');
    } else {
      debugPrint('⚠️ No valid URL for avatar. Original: $photoUrl');
    }

    // Outer container with white border
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(2),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColor.primaryUltraLight,
        ),
        child: hasValidUrl
            ? ClipOval(
                child: Image.network(
                  cleanUrl!,
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  cacheWidth: 88, // 2x for retina displays
                  cacheHeight: 88,
                  headers: {
                    'Accept': 'image/*',
                  },
                  errorBuilder: (context, error, stackTrace) {
                    // Only show icon if image fails to load
                    debugPrint('❌ Avatar image error for URL: $cleanUrl');
                    debugPrint('   Error: $error');
                    debugPrint('   StackTrace: $stackTrace');
                    return Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColor.primaryUltraLight,
                      ),
                      child: Icon(
                        Icons.person,
                        color: AppColor.buttonbackgroundcolor,
                        size: 22,
                      ),
                    );
                  },
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) {
                      debugPrint('✅ Avatar image loaded successfully: $cleanUrl');
                      return child;
                    }
                    return Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColor.primaryUltraLight,
                      ),
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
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
                  frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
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
                size: 22,
              ),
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
          body: Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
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
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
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
                        const Text(
                          'Failed to load image',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;
    final isTablet = width > 600;
    final horizontalPadding = isTablet ? 24.0 : 16.0;
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);

    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.black.withOpacity(0.05),
        title: const Text(
          'Testimonials',
          style: TextStyle(
            color: AppColor.textHeading,
            fontWeight: FontWeight.w700,
            fontSize: 22,
            letterSpacing: -0.5,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TabBar(
              controller: _tabController,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
                color: AppColor.buttonbackgroundcolor,
              ),
              indicatorColor: AppColor.buttonbackgroundcolor,
              labelColor: Colors.white,
              unselectedLabelColor: AppColor.textSecondary,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                letterSpacing: 0.2,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
              dividerColor: Colors.transparent,
              tabs: const [
                Tab(text: 'Given'),
                Tab(text: 'Received'),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Enhanced Search Bar
          Container(
            padding: EdgeInsets.fromLTRB(horizontalPadding, 16, horizontalPadding, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search testimonials...',
                hintStyle: TextStyle(
                  color: AppColor.textTertiary,
                  fontSize: 15,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: AppColor.iconSecondary,
                  size: 22,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.clear_rounded,
                          color: AppColor.iconSecondary,
                          size: 20,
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
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: AppColor.buttonbackgroundcolor,
                    width: 2,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
              ),
              onChanged: (value) {
                setState(() {});
              },
            ),
          ),
          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildGivenTab(scaleFor, horizontalPadding),
                _buildReceivedTab(scaleFor, horizontalPadding),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColor.buttonbackgroundcolor.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const TestimonialFormScreen(),
              ),
            ).then((_) {
              // Refresh data after returning from form
              if (_tabController.index == 0) {
                _loadGivenTestimonials();
              } else {
                _loadReceivedTestimonials();
              }
            });
          },
          backgroundColor: AppColor.buttonbackgroundcolor,
          elevation: 0,
          icon: const Icon(
            Icons.add_rounded,
            color: Colors.white,
            size: 24,
          ),
          label: const Text(
            'Add Testimonial',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 15,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
          switch (index) {
            case 0:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const HomeScreen()),
              );
              break;
            case 1:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const FeedScreen()),
              );
              break;
            case 2:
              // Already on testimonials screen
              break;
            case 3:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const MyConnectionsScreen()),
              );
              break;
            case 4:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
              break;
          }
        },
      ),
    );
  }

  Widget _buildGivenTab(double Function(double) scaleFor, double horizontalPadding) {
    if (_isLoadingGiven) {
      return _buildShimmerList(scaleFor, horizontalPadding);
    }

    if (_errorMessage != null) {
      return _buildErrorState(_errorMessage!, _loadGivenTestimonials);
    }

    final filtered = _getFilteredTestimonials(_givenTestimonials);

    if (filtered.isEmpty) {
      return _buildEmptyState(
        'No testimonials given yet',
        'Start sharing your appreciation with others!',
        scaleFor,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadGivenTestimonials,
      color: AppColor.buttonbackgroundcolor,
      child: ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          return _buildTestimonialCard(filtered[index], index, scaleFor);
        },
      ),
    );
  }

  Widget _buildReceivedTab(double Function(double) scaleFor, double horizontalPadding) {
    if (_isLoadingReceived) {
      return _buildShimmerList(scaleFor, horizontalPadding);
    }

    if (_errorMessage != null) {
      return _buildErrorState(_errorMessage!, _loadReceivedTestimonials);
    }

    final filtered = _getFilteredTestimonials(_receivedTestimonials);

    if (filtered.isEmpty) {
      return _buildEmptyState(
        'No testimonials received yet',
        'Testimonials you receive will appear here',
        scaleFor,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadReceivedTestimonials,
      color: AppColor.buttonbackgroundcolor,
      child: ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          return _buildTestimonialCard(filtered[index], index, scaleFor);
        },
      ),
    );
  }

  Widget _buildTestimonialCard(
      TestimonialModel testimonial, int index, double Function(double) scaleFor) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 300 + (index * 40)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 16 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
          gradient: LinearGradient(
            colors: [
              AppColor.primaryUltraLight,
              Colors.white,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () {},
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top: avatar, name, status chip
                  Row(
                    children: [
                      Builder(
                        builder: (context) {
                          final photoUrl = testimonial.otherUserProfilePhotoUrl;
                          debugPrint('📸 Building avatar for ${testimonial.otherUserName}');
                          debugPrint('   URL from model: $photoUrl');
                          debugPrint('   Is Given: ${testimonial.isGiven}');
                          return GestureDetector(
                            onTap: () {
                              if (photoUrl != null && photoUrl.isNotEmpty) {
                                _showFullScreenImage(context, photoUrl);
                              }
                            },
                            child: _buildAvatarImage(photoUrl),
                          );
                        },
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              testimonial.otherUserName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColor.textHeading,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.access_time,
                                  size: 14,
                                  color: AppColor.iconSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  testimonial.formattedDate,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColor.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: testimonial.isGiven
                              ? AppColor.buttonbackgroundcolor
                              : Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: testimonial.isGiven
                                ? AppColor.buttonbackgroundcolor
                                : AppColor.buttonbackgroundcolor.withOpacity(0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              testimonial.isGiven
                                  ? Icons.north_east_rounded
                                  : Icons.south_west_rounded,
                              size: 14,
                              color: testimonial.isGiven
                                  ? Colors.white
                                  : AppColor.buttonbackgroundcolor,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              testimonial.isGiven ? 'Given' : 'Received',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: testimonial.isGiven
                                    ? Colors.white
                                    : AppColor.buttonbackgroundcolor,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Quote + text
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.format_quote_rounded,
                          color: AppColor.buttonbackgroundcolor,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          testimonial.content,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.6,
                            color: AppColor.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  // Media preview if exists
                  if (testimonial.mediaItems.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: () {
                        final mediaUrl = 'https://peersunity.com/api/v1/files/${testimonial.mediaItems.first['id']}';
                        _showFullScreenImage(context, mediaUrl);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: AspectRatio(
                            aspectRatio: 16 / 9,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.network(
                                  'https://peersunity.com/api/v1/files/${testimonial.mediaItems.first['id']}',
                                  fit: BoxFit.cover,
                                  loadingBuilder: (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return Container(
                                      color: AppColor.backgroundLight,
                                      child: Center(
                                        child: CircularProgressIndicator(
                                          value: loadingProgress.expectedTotalBytes != null
                                              ? loadingProgress.cumulativeBytesLoaded /
                                                  loadingProgress.expectedTotalBytes!
                                              : null,
                                          strokeWidth: 2.5,
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                            AppColor.buttonbackgroundcolor,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            AppColor.backgroundLight,
                                            AppColor.backgroundLight.withOpacity(0.8),
                                          ],
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.broken_image_rounded,
                                            size: 40,
                                            color: AppColor.iconSecondary,
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'Image unavailable',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppColor.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                                // Overlay to indicate it's clickable
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.5),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.fullscreen,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ],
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
      ),
    );
  }

  Widget _buildShimmerList(double Function(double) scaleFor, double horizontalPadding) {
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20),
      itemCount: 5,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          height: 200,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: ShimmerWidget(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(String title, String message, double Function(double) scaleFor) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 100,
            color: AppColor.iconSecondary,
          ),
          const SizedBox(height: 24),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColor.textHeading,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(
              fontSize: 14,
              color: AppColor.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: AppColor.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Error',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColor.error,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(
                fontSize: 14,
                color: AppColor.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.buttonbackgroundcolor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


