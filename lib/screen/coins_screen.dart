import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/models/coin_model.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/bloc/coin/coin_state.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/services/coin_service.dart';

class CoinsScreen extends StatefulWidget {
  const CoinsScreen({super.key});

  @override
  State<CoinsScreen> createState() => _CoinsScreenState();
}

class _CoinsScreenState extends State<CoinsScreen> {
  final List<CoinTransaction> _allTransactions = [];
  final CoinService _coinService = CoinService();
  bool _isLoadingTransactions = false;
  String? _transactionError;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
    // Fetch coins when screen loads
    context.read<CoinBloc>().add(const FetchCoinsEvent());
  }

  Future<void> _loadTransactions() async {
    setState(() {
      _isLoadingTransactions = true;
      _transactionError = null;
    });

    try {
      final result = await _coinService.fetchCoinHistory();

      if (result['success'] == true && result['data'] != null) {
        final data = result['data'] as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];

        final transactions = items.map((item) {
          return _mapApiItemToTransaction(item as Map<String, dynamic>);
        }).toList();

        setState(() {
          _allTransactions.clear();
          _allTransactions.addAll(transactions);
          _isLoadingTransactions = false;
        });
      } else {
        setState(() {
          _isLoadingTransactions = false;
          _transactionError = result['message']?.toString() ?? 'Failed to load coin history';
        });
      }
    } catch (e) {
      setState(() {
        _isLoadingTransactions = false;
        _transactionError = 'Error loading coin history: ${e.toString()}';
      });
    }
  }

  CoinTransaction _mapApiItemToTransaction(Map<String, dynamic> item) {
    final id = item['id']?.toString() ?? '';
    final coinsDelta = int.tryParse(item['coins_delta']?.toString() ?? '0') ?? 0;
    String reasonLabel = item['reason_label']?.toString() ?? '';
    final activityTitle = item['activity_title']?.toString() ?? '';
    final createdAt = item['created_at']?.toString() ?? '';
    final activityType = item['activity_type']?.toString() ?? '';
    
    // Remove "Activity:" prefix from reasonLabel if present
    final trimmedReasonLabel = reasonLabel.trim();
    if (trimmedReasonLabel.toLowerCase().startsWith('activity:')) {
      reasonLabel = trimmedReasonLabel.substring(9).trim();
    } else {
      reasonLabel = trimmedReasonLabel;
    }
    
    // Extract related user name
    String? relatedUserName;
    if (item['related_user'] != null && item['related_user'] is Map) {
      final relatedUser = item['related_user'] as Map<String, dynamic>;
      relatedUserName = relatedUser['display_name']?.toString();
    }

    // Determine type based on coins_delta
    final type = coinsDelta > 0 ? 'earned' : 'spent';

    // Parse date
    DateTime date;
    try {
      date = DateTime.parse(createdAt).toLocal();
    } catch (e) {
      date = DateTime.now();
    }

    // Determine icon based on activity_type or reason_label
    final lowerActivityType = activityType.toLowerCase();
    final icon = _getIconFromActivityType(lowerActivityType, reasonLabel);

    // Format title based on activity type
    String title;
    final lowerActivityTypeForTitle = activityType.toLowerCase();
    
    if (lowerActivityTypeForTitle.contains('p2p') || 
        lowerActivityTypeForTitle.contains('meeting')) {
      // For p2p meetings: "p2p meeting with {related_user.display_name}"
      if (relatedUserName != null && relatedUserName.isNotEmpty) {
        title = 'p2p meeting with $relatedUserName';
      } else {
        title = reasonLabel.isNotEmpty ? reasonLabel : 'p2p meeting';
      }
    } else if (lowerActivityTypeForTitle.contains('referral') || 
               lowerActivityTypeForTitle.contains('refer')) {
      // For referral: "referral given {related_user.display_name}"
      if (relatedUserName != null && relatedUserName.isNotEmpty) {
        title = 'referral given $relatedUserName';
      } else {
        title = 'referral given';
      }
    } else if (lowerActivityTypeForTitle.contains('testimonial')) {
      // For testimonial: "testimonial given to {related_user.display_name}"
      if (relatedUserName != null && relatedUserName.isNotEmpty) {
        title = 'testimonial given to $relatedUserName';
      } else {
        title = 'testimonial given';
      }
    } else if (lowerActivityTypeForTitle.contains('requirement')) {
      // For requirement: "my requirement shared"
      title = 'my requirement shared';
    } else if (lowerActivityTypeForTitle.contains('business') && 
               lowerActivityTypeForTitle.contains('deal')) {
      // For business deal: "business deal with {related_user.display_name}"
      if (relatedUserName != null && relatedUserName.isNotEmpty) {
        title = 'business deal with $relatedUserName';
      } else {
        title = reasonLabel.isNotEmpty ? reasonLabel : 'business deal';
      }
    } else {
      // Default: use reason_label or activity_title
      title = reasonLabel.isNotEmpty ? reasonLabel : 
              (activityTitle.isNotEmpty ? activityTitle : 'Coin Transaction');
    }

    // Capitalize first letter of title
    if (title.isNotEmpty) {
      title = title[0].toUpperCase() + title.substring(1);
    }

    return CoinTransaction(
      id: id,
      type: type,
      title: title,
      description: activityTitle.isNotEmpty ? activityTitle : reasonLabel,
      amount: coinsDelta,
      date: date,
      icon: icon,
      activityType: activityType.isNotEmpty ? activityType : null,
      relatedUserName: relatedUserName,
    );
  }

  String _getIconFromActivityType(String activityType, String reasonLabel) {
    final lowerActivityType = activityType.toLowerCase();
    final lowerReasonLabel = reasonLabel.toLowerCase();
    
    // Check activity_type first, then reason_label
    if (lowerActivityType.contains('meeting') || 
        lowerReasonLabel.contains('p2p') || 
        lowerReasonLabel.contains('meeting')) {
      return 'handshake';
    } else if (lowerActivityType.contains('login') || 
               lowerReasonLabel.contains('login')) {
      return 'star';
    } else if (lowerActivityType.contains('challenge') || 
               lowerReasonLabel.contains('challenge')) {
      return 'emoji_events';
    } else if (lowerActivityType.contains('check-in') || 
               lowerReasonLabel.contains('check-in')) {
      return 'calendar_today';
    } else if (lowerActivityType.contains('purchase') || 
               lowerReasonLabel.contains('purchase')) {
      return 'shopping_bag';
    }
    return 'coins'; // default icon - using coins icon instead of money
  }

  List<CoinTransaction> get _earnedTransactions {
    return _allTransactions
        .where((t) => t.type == 'earned' || (t.amount > 0 && t.type != 'spent'))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date)); // Sort by date descending
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  String _formatActivityType(String activityType) {
    // Convert snake_case to Title Case
    // e.g., 'business_deal' -> 'Business Deal'
    return activityType
        .split('_')
        .map((word) => word.isNotEmpty
            ? word[0].toUpperCase() + word.substring(1).toLowerCase()
            : '')
        .join(' ');
  }

  IconData _getIcon(String iconName) {
    switch (iconName) {
      case 'star':
        return Icons.star;
      case 'shopping_bag':
        return Icons.shopping_bag;
      case 'emoji_events':
        return Icons.emoji_events;
      case 'calendar_today':
        return Icons.calendar_today;
      case 'handshake':
        return Icons.handshake;
      case 'coins':
        return Icons.monetization_on; // Coin icon instead of dollar sign
      default:
        return Icons.monetization_on; // Default to coin icon
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;
    final isTablet = width >= 600;

    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final double padding = scaleFor(16);

    return BlocListener<CoinBloc, CoinState>(
      listener: (context, state) async {
        // Show notification when coins increase
        if (state is CoinLoaded && state.hasIncreased && state.increaseAmount != null) {
          // Get the latest transaction to determine activity type
          String message = 'Peers Global Coins';
          
          // Try to get activity type from loaded transactions first
          if (_allTransactions.isNotEmpty) {
            final latestTransaction = _allTransactions.first;
            final activityType = latestTransaction.activityType?.toLowerCase() ?? '';
            if (activityType.contains('business') && activityType.contains('deal')) {
              message = 'Peers Global Coins for Business Deal';
            } else if (activityType.contains('p2p') || activityType.contains('meeting')) {
              message = 'Peers Global Coins for P2P Meeting';
            }
          } else {
            // If transactions not loaded, fetch coin history to get latest activity
            try {
              final result = await _coinService.fetchCoinHistory();
              if (result['success'] == true && result['data'] != null) {
                final data = result['data'] as Map<String, dynamic>;
                final items = data['items'] as List<dynamic>? ?? [];
                if (items.isNotEmpty) {
                  final latestItem = items.first as Map<String, dynamic>;
                  final activityType = latestItem['activity_type']?.toString().toLowerCase() ?? '';
                  if (activityType.contains('business') && activityType.contains('deal')) {
                    message = 'Peers Global Coins for Business Deal';
                  } else if (activityType.contains('p2p') || activityType.contains('meeting')) {
                    message = 'Peers Global Coins for P2P Meeting';
                  }
                }
              }
            } catch (e) {
              // Use default message if fetch fails
            }
          }
          
          if (mounted) {
            CoinNotificationDialog.show(
              context,
              coinsEarned: state.increaseAmount!,
              message: message,
            );
          }
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'Coin Wallet',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.w600,
              fontSize: scaleFor(18),
            ),
          ),
        ),
        body: BlocBuilder<CoinBloc, CoinState>(
          builder: (context, state) {
            // Show loading indicator
            if (state is CoinLoading) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            // Show error message
            if (state is CoinError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: scaleFor(48),
                      color: Colors.red,
                    ),
                    SizedBox(height: scaleFor(16)),
                    Text(
                      state.message,
                      style: TextStyle(
                        fontSize: scaleFor(16),
                        color: Colors.red,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: scaleFor(16)),
                    ElevatedButton(
                      onPressed: () {
                        context.read<CoinBloc>().add(const FetchCoinsEvent());
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            // Get coins balance from state
            final coinsBalance = state is CoinLoaded ? state.coinsBalance : 0;

            return SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(padding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Balance Card
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(scaleFor(24)),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Available Balance',
                            style: TextStyle(
                              fontSize: scaleFor(14),
                              color: Colors.grey.shade600,
                            ),
                          ),
                          SizedBox(height: scaleFor(8)),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: scaleFor(90),
                                height: scaleFor(90),
                                child: Image.asset(
                                  'assets/coin.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                              SizedBox(width: scaleFor(12)),
                              Text(
                                coinsBalance.toString(),
                                style: TextStyle(
                                  fontSize: scaleFor(32),
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: scaleFor(16)),

                    // Tab Header
                    Padding(
                      padding: EdgeInsets.only(left: scaleFor(16)),
                      child: Text(
                        'Coin History',
                        style: TextStyle(
                          fontSize: scaleFor(18),
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    SizedBox(height: scaleFor(12)),

                    // Earned Coin History List
                    _isLoadingTransactions
                        ? Container(
                            padding: EdgeInsets.all(scaleFor(32)),
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          )
                        : _transactionError != null
                            ? Container(
                                padding: EdgeInsets.all(scaleFor(32)),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.error_outline,
                                        size: scaleFor(48),
                                        color: Colors.grey.shade400,
                                      ),
                                      SizedBox(height: scaleFor(16)),
                                      Text(
                                        _transactionError!,
                                        style: TextStyle(
                                          fontSize: scaleFor(14),
                                          color: Colors.grey.shade600,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                      SizedBox(height: scaleFor(16)),
                                      ElevatedButton(
                                        onPressed: _loadTransactions,
                                        child: const Text('Retry'),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : _earnedTransactions.isEmpty
                                ? Container(
                                    padding: EdgeInsets.all(scaleFor(32)),
                                    child: Center(
                                      child: Column(
                                        children: [
                                          Icon(
                                            Icons.history,
                                            size: scaleFor(48),
                                            color: Colors.grey.shade400,
                                          ),
                                          SizedBox(height: scaleFor(16)),
                                          Text(
                                            'No Earned Coins Yet',
                                            style: TextStyle(
                                              fontSize: scaleFor(16),
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : ListView.builder(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: _earnedTransactions.length,
                                    itemBuilder: (context, index) {
                                      final transaction = _earnedTransactions[index];
                                      return Container(
                                        margin: EdgeInsets.only(bottom: scaleFor(6)),
                                        padding: EdgeInsets.symmetric(horizontal: scaleFor(16), vertical: scaleFor(12)),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(0.05),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                          border: Border.all(color: Colors.grey.shade100),
                                        ),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.center,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                transaction.title,
                                                style: TextStyle(
                                                  fontSize: scaleFor(15),
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.black87,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            SizedBox(width: scaleFor(12)),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment: CrossAxisAlignment.center,
                                              children: [
                                                SizedBox(
                                                  width: scaleFor(36),
                                                  height: scaleFor(36),
                                                  child: Image.asset(
                                                    'assets/coin.png',
                                                    fit: BoxFit.contain,
                                                  ),
                                                ),
                                                SizedBox(width: scaleFor(6)),
                                                Text(
                                                  '${transaction.amount}',
                                                  style: TextStyle(
                                                    fontSize: scaleFor(17),
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.green.shade700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            SizedBox(width: scaleFor(12)),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment: CrossAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons.access_time,
                                                  size: scaleFor(14),
                                                  color: Colors.grey.shade500,
                                                ),
                                                SizedBox(width: scaleFor(4)),
                                                Text(
                                                  _formatDate(transaction.date),
                                                  style: TextStyle(
                                                    fontSize: scaleFor(12),
                                                    color: Colors.grey.shade600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                  ],
                ),
              ),
            );
          }
          ),
      )
    );
  }
}

