import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/highlights/presentation/widgets/certification_history_card.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class EntrepreneurCertificationHistoryScreen extends StatefulWidget {
  const EntrepreneurCertificationHistoryScreen({super.key});

  @override
  State<EntrepreneurCertificationHistoryScreen> createState() =>
      _EntrepreneurCertificationHistoryScreenState();
}

class _EntrepreneurCertificationHistoryScreenState
    extends State<EntrepreneurCertificationHistoryScreen> {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _submissions = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authStorage = AuthStorage();
      var userId = await authStorage.getUserId();

      if (userId == null || userId.isEmpty) {
        // Fetch user profile to retrieve user ID
        final profileRes = await _apiService.get(
          ApiEndpoints.profile,
          requiresAuth: true,
        );
        if (profileRes.statusCode == 200) {
          final pBody = jsonDecode(profileRes.body);
          final pData = pBody['data'] ?? pBody;
          if (pData is Map && pData['id'] != null) {
            userId = pData['id'].toString();
            await authStorage.saveUserId(userId);
          }
        }
      }

      // http_response_block:
      if (userId != null && userId.isNotEmpty) {
        final response = await _apiService.get(
          ApiEndpoints.userCertifications(userId),
          requiresAuth: true,
        );

        if (!mounted) return;

        if (response.statusCode == 200 || response.statusCode == 201) {
          final body = jsonDecode(response.body);
          if ((body['status'] == true || body['success'] == true) &&
              body['data'] != null) {
            final data = body['data'];
            final list = <Map<String, dynamic>>[];
            if (data is List) {
              for (final item in data) {
                if (item is Map) {
                  list.add(Map<String, dynamic>.from(item));
                }
              }
            } else if (data is Map) {
              list.add(Map<String, dynamic>.from(data));
            }

            final filtered = list.where((item) {
              final type = item['certification_type']?.toString().toLowerCase();
              return type == null || type.isEmpty || type == 'entrepreneur';
            }).toList();

            setState(() => _submissions = filtered);
            return;
          }
        }
      }

      // Fallback to legacy endpoint if unified endpoint did not yield results
      final fallbackResponse = await _apiService.get(
        ApiEndpoints.entrepreneurCertification,
        requiresAuth: true,
      );

      if (!mounted) return;

      if (fallbackResponse.statusCode == 200 ||
          fallbackResponse.statusCode == 201) {
        final body = jsonDecode(fallbackResponse.body);
        if ((body['status'] == true || body['success'] == true) &&
            body['data'] != null) {
          final data = body['data'];
          final list = <Map<String, dynamic>>[];
          if (data is List) {
            for (final item in data) {
              if (item is Map) list.add(Map<String, dynamic>.from(item));
            }
          } else if (data is Map) {
            list.add(Map<String, dynamic>.from(data));
          }
          setState(() => _submissions = list);
          return;
        }
      }

      final body = jsonDecode(fallbackResponse.body);
      setState(() => _errorMessage = body['message'] ?? 'Failed to load history.');
    } catch (e) {
      debugPrint('Error loading entrepreneur certification history: $e');
      setState(() => _errorMessage = 'Error loading history: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(
        titleText: 'Certification History',
      ),
      body: SafeArea(
        child: _isLoading
            ? Center(
                child: CircularProgressIndicator(
                  color: AppColor.primary,
                  strokeWidth: 2.5,
                ),
              )
            : _errorMessage != null
                ? _buildErrorState()
                : _submissions.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: _loadHistory,
                        color: AppColor.primary,
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          itemCount: _submissions.length,
                          itemBuilder: (context, index) {
                            return CertificationHistoryCard(
                              item: _submissions[index],
                              defaultType: 'entrepreneur',
                            );
                          },
                        ),
                      ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Iconsax.award,
              size: 56,
              color: AppColor.textTertiary,
            ),
            const SizedBox(height: 16),
            Text(
              'No Submissions Yet',
              style: AppTypography.body.semiBold
                  .withColor(AppColor.textHeading),
            ),
            const SizedBox(height: 8),
            Text(
              'You have not submitted any entrepreneur certification applications yet.',
              style: AppTypography.caption.withColor(AppColor.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: _loadHistory,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColor.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Refresh',
                style: AppTypography.bodySmall.medium
                    .withColor(AppColor.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Iconsax.info_circle, size: 48, color: AppColor.error),
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? 'Something went wrong',
              style: AppTypography.body.withColor(AppColor.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _loadHistory,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColor.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Try Again',
                style: AppTypography.bodySmall.medium
                    .withColor(AppColor.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
