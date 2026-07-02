import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_state.dart';
import 'package:unity/bloc/coin/coin_event.dart';

class RewardsStoreScreen extends StatefulWidget {
  const RewardsStoreScreen({super.key});

  @override
  State<RewardsStoreScreen> createState() => _RewardsStoreScreenState();
}

class _RewardsStoreScreenState extends State<RewardsStoreScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  String? _errorMessage;
  List<dynamic> _items = [];

  @override
  void initState() {
    super.initState();
    _fetchStoreItems();
    // Fetch fresh coin balance
    context.read<CoinBloc>().add(const FetchCoinsEvent());
  }

  Future<void> _fetchStoreItems() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _apiService.get(ApiEndpoints.rewardsStore, requiresAuth: true);
      debugPrint('[API-Log] Rewards Store Response: Status=${response.statusCode}, Body=${response.body}');
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['success'] == true && body['data'] != null && body['data']['items'] != null) {
          setState(() {
            _items = body['data']['items'];
            _isLoading = false;
          });
        } else {
          setState(() {
            _errorMessage = body['message'] ?? 'Failed to parse store items.';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _errorMessage = _apiService.extractErrorMessage(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'An error occurred. Please check your internet connection.';
        _isLoading = false;
      });
    }
  }

  void _confirmRedeem(BuildContext context, Map<String, dynamic> item, int userCoins) {
    final String itemId = item['id'] ?? '';
    final String title = item['title'] ?? 'Reward Item';
    final int cost = item['cost_in_coins'] ?? 0;

    if (userCoins < cost) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppColor.warning, size: 28),
              const SizedBox(width: 8),
              Text('Insufficient Coins', style: AppTypography.dialogTitle),
            ],
          ),
          content: Text(
            'You need $cost coins to redeem "$title". You currently have $userCoins coins.',
            style: AppTypography.dialogBody,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK', style: TextStyle(fontWeight: FontWeight.bold, color: AppColor.primary)),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Confirm Redemption', style: AppTypography.dialogTitle),
        content: RichText(
          text: TextSpan(
            style: AppTypography.dialogBody.withColor(AppColor.textPrimary),
            children: [
              const TextSpan(text: 'Are you sure you want to redeem '),
              TextSpan(text: title, style: const TextStyle(fontWeight: FontWeight.bold)),
              const TextSpan(text: ' for '),
              TextSpan(
                text: '$cost Coins',
                style: const TextStyle(fontWeight: FontWeight.bold, color: AppColor.warning),
              ),
              const TextSpan(text: '?'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel', style: TextStyle(color: AppColor.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              _executeRedemption(itemId, title, cost);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Confirm', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _executeRedemption(String itemId, String title, int cost) async {
    // Show quick processing HUD/Dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: AppColor.primary),
      ),
    );

    // Simulate API call to redeem
    await Future.delayed(const Duration(seconds: 1));

    if (mounted) {
      Navigator.pop(context); // Dismiss loading
      
      // Update coins locally (trigger refresh)
      context.read<CoinBloc>().add(const RefreshCoinsEvent());

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: AppColor.success, size: 28),
              const SizedBox(width: 8),
              Text('Success!', style: AppTypography.dialogTitle),
            ],
          ),
          content: Text(
            'Successfully redeemed "$title". Your benefits will apply shortly.',
            style: AppTypography.dialogBody,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done', style: TextStyle(fontWeight: FontWeight.bold, color: AppColor.primary)),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text('Rewards Store', style: AppTypography.headingLarge),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColor.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: BlocBuilder<CoinBloc, CoinState>(
        builder: (context, coinState) {
          int currentCoins = 0;
          if (coinState is CoinLoaded) {
            currentCoins = coinState.coinsBalance;
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<CoinBloc>().add(const FetchCoinsEvent());
              await _fetchStoreItems();
            },
            color: AppColor.primary,
            child: _buildBody(currentCoins),
          );
        },
      ),
    );
  }

  Widget _buildBody(int userCoins) {
    return Column(
      children: [
        // Coins display card
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(16.0),
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.monetization_on_rounded, color: Colors.amber, size: 36),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Your Available Balance',
                      style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$userCoins Coins',
                      style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: _buildStoreContent(userCoins),
        ),
      ],
    );
  }

  Widget _buildStoreContent(int userCoins) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColor.primary),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline_rounded, color: AppColor.error, size: 64),
                const SizedBox(height: 16),
                Text(
                  _errorMessage!,
                  style: AppTypography.body,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _fetchStoreItems,
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  label: const Text('Try Again'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_items.isEmpty) {
      return const Center(
        child: Text('No rewards available at the moment.'),
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _items.length,
      itemBuilder: (context, index) {
        final item = _items[index];
        final String title = item['title'] ?? '';
        final String description = item['description'] ?? '';
        final int cost = item['cost_in_coins'] ?? 0;
        final bool isAvailable = item['is_available'] ?? true;

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AppColor.borderLight),
          ),
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: AppTypography.titleSmall),
                          const SizedBox(height: 6),
                          Text(description, style: AppTypography.bodySmall),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.monetization_on_rounded, color: Colors.amber, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '$cost',
                            style: AppTypography.labelSmall.bold.withColor(Colors.amber.shade900),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isAvailable ? () => _confirmRedeem(context, item, userCoins) : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isAvailable ? AppColor.primary : AppColor.buttonDisabled,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                      isAvailable ? 'Redeem Item' : 'Sold Out',
                      style: AppTypography.buttonSmall,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
