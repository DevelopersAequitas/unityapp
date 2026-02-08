import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/screen/requirement_form_screen.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/profile_screen.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'dart:convert';
import 'package:intl/intl.dart';

class RequirementsScreen extends StatefulWidget {
  const RequirementsScreen({super.key});

  @override
  State<RequirementsScreen> createState() => _RequirementsScreenState();
}

class _RequirementsScreenState extends State<RequirementsScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isLoadingMyRequirements = false;
  List<Map<String, dynamic>> _myRequirements = [];
  String? _errorMyRequirements;

  @override
  void initState() {
    super.initState();
    _loadMyRequirements();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMyRequirements() async {
    setState(() {
      _isLoadingMyRequirements = true;
      _errorMyRequirements = null;
    });

    try {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          setState(() {
            _isLoadingMyRequirements = false;
            _errorMyRequirements = 'Please login again to continue';
          });
        }
        return;
      }

      final apiService = ApiService();
      final response = await apiService.get(
        '/activities/requirements?filter=my',
        requiresAuth: true,
      );

      if (mounted) {
        if (response.statusCode == 200 || response.statusCode == 201) {
          try {
            final data = jsonDecode(response.body);
            List<Map<String, dynamic>> requirements = [];

            if (data is Map<String, dynamic>) {
              if (data.containsKey('data') && data['data'] is Map) {
                final dataMap = data['data'] as Map<String, dynamic>;
                if (dataMap.containsKey('items') && dataMap['items'] is List) {
                  requirements = List<Map<String, dynamic>>.from(dataMap['items']);
                }
              } else if (data.containsKey('items') && data['items'] is List) {
                requirements = List<Map<String, dynamic>>.from(data['items']);
              } else if (data.containsKey('data') && data['data'] is List) {
                requirements = List<Map<String, dynamic>>.from(data['data']);
              }
            } else if (data is List) {
              requirements = List<Map<String, dynamic>>.from(data);
            }

            setState(() {
              _myRequirements = requirements;
              _isLoadingMyRequirements = false;
            });
          } catch (e) {
            setState(() {
              _isLoadingMyRequirements = false;
              _errorMyRequirements = 'Error parsing response: ${e.toString()}';
            });
          }
        } else {
          String errorMessage = 'Failed to load my requirements';
          try {
            if (response.body.isNotEmpty) {
              final errorData = jsonDecode(response.body);
              errorMessage = errorData['message'] ??
                  errorData['error'] ??
                  'Failed to load my requirements (Status: ${response.statusCode})';
            }
          } catch (e) {
            errorMessage =
                'Failed to load my requirements (Status: ${response.statusCode})';
          }

          setState(() {
            _isLoadingMyRequirements = false;
            _errorMyRequirements = errorMessage;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingMyRequirements = false;
          _errorMyRequirements = 'Error loading my requirements: ${e.toString()}';
        });
      }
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

  String? _parseCategory(String? categoryFilter) {
    if (categoryFilter == null || categoryFilter.isEmpty) return null;
    try {
      final categoryData = jsonDecode(categoryFilter);
      if (categoryData is Map) {
        return categoryData['category']?.toString();
      }
    } catch (e) {
      // If parsing fails, try to extract from string
      if (categoryFilter.contains('category')) {
        final match = RegExp(r'"category"\s*:\s*"([^"]+)"').firstMatch(categoryFilter);
        if (match != null) {
          return match.group(1);
        }
      }
    }
    return null;
  }

  String? _parseRegion(String? regionFilter) {
    if (regionFilter == null || regionFilter.isEmpty) return null;
    try {
      final regionData = jsonDecode(regionFilter);
      if (regionData is Map) {
        final city = regionData['city_name']?.toString();
        final region = regionData['region_label']?.toString();
        if (city != null && region != null) {
          return '$city, $region';
        }
        return city ?? region;
      }
    } catch (e) {
      // If parsing fails, try to extract from string
      if (regionFilter.contains('city_name') || regionFilter.contains('region_label')) {
        final cityMatch = RegExp(r'"city_name"\s*:\s*"([^"]+)"').firstMatch(regionFilter);
        final regionMatch = RegExp(r'"region_label"\s*:\s*"([^"]+)"').firstMatch(regionFilter);
        final city = cityMatch?.group(1);
        final region = regionMatch?.group(1);
        if (city != null && region != null) {
          return '$city, $region';
        }
        return city ?? region;
      }
    }
    return null;
  }

  List<Map<String, dynamic>> _parseMedia(String? mediaString) {
    if (mediaString == null || mediaString.isEmpty) return [];
    try {
      final mediaList = jsonDecode(mediaString);
      if (mediaList is List) {
        return List<Map<String, dynamic>>.from(mediaList);
      }
    } catch (e) {
      // If parsing fails, return empty
    }
    return [];
  }

  List<Map<String, dynamic>> _getFilteredMyRequirements() {
    if (_searchController.text.isEmpty) {
      return _myRequirements;
    }
    final query = _searchController.text.toLowerCase();
    return _myRequirements.where((req) {
      final subject = req['subject']?.toString().toLowerCase() ?? '';
      final description = req['description']?.toString().toLowerCase() ?? '';
      final category = _parseCategory(req['category_filter']?.toString())?.toLowerCase() ?? '';
      final region = _parseRegion(req['region_filter']?.toString())?.toLowerCase() ?? '';
      return subject.contains(query) ||
          description.contains(query) ||
          category.contains(query) ||
          region.contains(query);
    }).toList();
  }


  Widget _buildRequirementCard(Map<String, dynamic> requirement) {
    final subject = requirement['subject']?.toString() ?? 'No Subject';
    final description = requirement['description']?.toString() ?? '';
    final status = requirement['status']?.toString() ?? 'open';
    final createdAt = requirement['created_at']?.toString() ?? '';
    final category = _parseCategory(requirement['category_filter']?.toString());
    final region = _parseRegion(requirement['region_filter']?.toString());
    final mediaList = _parseMedia(requirement['media']?.toString());

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Subject, Status, and Date in one row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Subject - Expanded
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subject,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColor.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      // Date
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today,
                            size: 12,
                            color: AppColor.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatDate(createdAt),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColor.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Status badge - Right side
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: status == 'open'
                        ? AppColor.successLight
                        : AppColor.textTertiary.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: status == 'open'
                          ? AppColor.success
                          : AppColor.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            // Description
            if (description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColor.textBody,
                  height: 1.5,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            // Category and Region - Compact row
            if (category != null || region != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (category != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColor.primaryUltraLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.category,
                            size: 12,
                            color: AppColor.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            category,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppColor.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (region != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColor.infoLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 12,
                            color: AppColor.info,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              region,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppColor.info,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
            // Media preview if exists
            if (mediaList.isNotEmpty) ...[
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () {
                  final mediaId = mediaList.first['id']?.toString();
                  if (mediaId != null) {
                    final mediaUrl = 'https://peersunity.com/api/v1/files/$mediaId';
                    _showFullScreenImage(context, mediaUrl);
                  }
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    'https://peersunity.com/api/v1/files/${mediaList.first['id']}',
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        height: 120,
                        color: AppColor.backgroundLight,
                        child: Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                    loadingProgress.expectedTotalBytes!
                                : null,
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColor.buttonbackgroundcolor,
                            ),
                          ),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 120,
                        color: AppColor.backgroundLight,
                        child: Center(
                          child: Icon(
                            Icons.broken_image_rounded,
                            size: 28,
                            color: AppColor.textTertiary,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ],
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

  Widget _buildEmptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.description_outlined,
              size: 64,
              color: AppColor.textTertiary,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(
                fontSize: 16,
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
            Icon(
              Icons.error_outline,
              size: 64,
              color: AppColor.error,
            ),
            const SizedBox(height: 16),
            Text(
              error,
              style: const TextStyle(
                fontSize: 14,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColor.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'My Requirements',
          style: TextStyle(
            color: AppColor.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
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
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search By Subject, Description, Category...',
                hintStyle: TextStyle(
                  color: AppColor.textTertiary,
                  fontSize: 14,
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
          // Content
          Expanded(
            child: Builder(
              builder: (context) {
                if (_isLoadingMyRequirements) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (_errorMyRequirements != null) {
                  return _buildErrorState(_errorMyRequirements!, _loadMyRequirements);
                }
                final filtered = _getFilteredMyRequirements();
                if (filtered.isEmpty && _myRequirements.isNotEmpty) {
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
                            'No requirements found',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: AppColor.textHeading,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Try adjusting your search',
                            style: TextStyle(
                              fontSize: 14,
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
                    onRefresh: _loadMyRequirements,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: SizedBox(
                        height: MediaQuery.of(context).size.height * 0.5,
                        child: _buildEmptyState('No Requirements Yet'),
                      ),
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: _loadMyRequirements,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      return _buildRequirementCard(filtered[index]);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const RequirementFormScreen(),
            ),
          ).then((_) {
            // Refresh requirements after adding new one
            _loadMyRequirements();
          });
        },
        backgroundColor: AppColor.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Add Requirement',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        // Keep Home tab highlighted even on activity screens
        currentIndex: 0,
        onTap: (index) {
          // Close drawer if it's open before navigation
          try {
            final scaffold = Scaffold.of(context);
            if (scaffold.isDrawerOpen) {
              scaffold.closeDrawer();
              // Wait a frame for drawer to close before navigating
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  _performNavigation(index);
                }
              });
              return;
            }
          } catch (e) {
            // If context is not available, proceed with navigation
          }
          
          _performNavigation(index);
        },
      ),
    );
  }

  void _performNavigation(int index) {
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
          MaterialPageRoute(builder: (context) => const MyConnectionsScreen()),
        );
        break;
      case 2:
        // Open unified activities bottom sheet from center (+) button
        showActivitiesBottomSheet(context);
        break;
      case 3:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MyActivityScreen()),
        );
        break;
      case 4:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ProfileScreen()),
        );
        break;
    }
  }
}

