import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/models/coin_model.dart';
import 'package:unity/screen/coin_ledger_screen.dart';
import 'package:unity/screen/coin_milestones_screen.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/bloc/coin/coin_state.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';

class CoinsScreen extends StatefulWidget {
  const CoinsScreen({super.key});

  @override
  State<CoinsScreen> createState() => _CoinsScreenState();
}

class _CoinsScreenState extends State<CoinsScreen> {
  final List<CoinTransaction> _recentTransactions = [];

  @override
  void initState() {
    super.initState();
    _loadRecentTransactions();
    // Fetch coins when screen loads
    context.read<CoinBloc>().add(const FetchCoinsEvent());
  }

  void _loadRecentTransactions() {
    _recentTransactions.addAll([
      CoinTransaction(
        id: '1',
        type: 'earned',
        title: 'Daily Login Bonus',
        description: 'Daily check-in reward',
        amount: 10,
        date: DateTime.now(),
        icon: 'star',
      ),
      CoinTransaction(
        id: '2',
        type: 'spent',
        title: 'Store Purchase',
        description: 'Purchased item from store',
        amount: -50,
        date: DateTime.now().subtract(const Duration(days: 1)),
        icon: 'shopping_bag',
      ),
      CoinTransaction(
        id: '3',
        type: 'earned',
        title: 'Reward from Challenge',
        description: 'Completed challenge successfully',
        amount: 150,
        date: DateTime.now().subtract(const Duration(days: 4)),
        icon: 'emoji_events',
      ),
      CoinTransaction(
        id: '4',
        type: 'earned',
        title: 'Daily Check-in',
        description: 'Daily check-in reward',
        amount: 10,
        date: DateTime.now().subtract(const Duration(days: 5)),
        icon: 'calendar_today',
      ),
    ]);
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
      default:
        return Icons.attach_money;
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
      listener: (context, state) {
        // Show notification when coins increase
        if (state is CoinLoaded && state.hasIncreased && state.increaseAmount != null) {
          CoinNotificationDialog.show(
            context,
            coinsEarned: state.increaseAmount!,
            message: 'Peers Global Coins for P2P Meeting',
          );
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
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.black),
              onPressed: () {
                context.read<CoinBloc>().add(const RefreshCoinsEvent());
              },
            ),
          ],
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
                            children: [
                              SizedBox(
                                width: scaleFor(56),
                                height: scaleFor(56),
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
                          SizedBox(height: scaleFor(4)),
                          Text(
                            'Total Coins',
                            style: TextStyle(
                              fontSize: scaleFor(12),
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: scaleFor(24)),

                    // Action Buttons
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.buttonbackgroundcolor,
                          padding: EdgeInsets.symmetric(vertical: scaleFor(16)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          // Navigate to earn coins screen
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text(
                                'Earn Coins feature coming soon!')),
                          );
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.add, color: Colors.white),
                            SizedBox(width: scaleFor(8)),
                            Text(
                              'Earn Coins',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: scaleFor(16),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: scaleFor(12)),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                              color: AppColor.buttonbackgroundcolor),
                          padding: EdgeInsets.symmetric(vertical: scaleFor(16)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          // Navigate to spend coins screen
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text(
                                'Spend Coins feature coming soon!')),
                          );
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.shopping_cart,
                                color: AppColor.buttonbackgroundcolor),
                            SizedBox(width: scaleFor(8)),
                            Text(
                              'Spend Coins',
                              style: TextStyle(
                                color: AppColor.buttonbackgroundcolor,
                                fontSize: scaleFor(16),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: scaleFor(32)),

                    // Recent Activity Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Recent Activity',
                          style: TextStyle(
                            fontSize: scaleFor(18),
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const CoinLedgerScreen(),
                              ),
                            );
                          },
                          child: Text(
                            'View All',
                            style: TextStyle(
                              color: AppColor.buttonbackgroundcolor,
                              fontSize: scaleFor(14),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: scaleFor(16)),

                    // Recent Transactions List
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _recentTransactions.length,
                      itemBuilder: (context, index) {
                        final transaction = _recentTransactions[index];
                        final isEarned = transaction.amount > 0;
                        return Container(
                          margin: EdgeInsets.only(bottom: scaleFor(12)),
                          padding: EdgeInsets.all(scaleFor(16)),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: scaleFor(40),
                                height: scaleFor(40),
                                decoration: BoxDecoration(
                                  color: isEarned
                                      ? Colors.green.shade50
                                      : Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  _getIcon(transaction.icon),
                                  color: isEarned ? Colors.green : Colors.red,
                                  size: scaleFor(20),
                                ),
                              ),
                              SizedBox(width: scaleFor(12)),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      transaction.title,
                                      style: TextStyle(
                                        fontSize: scaleFor(14),
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    SizedBox(height: scaleFor(4)),
                                    Text(
                                      _formatDate(transaction.date),
                                      style: TextStyle(
                                        fontSize: scaleFor(12),
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${isEarned ? '+' : ''}${transaction.amount}',
                                style: TextStyle(
                                  fontSize: scaleFor(16),
                                  fontWeight: FontWeight.bold,
                                  color: isEarned ? Colors.green : Colors.red,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    SizedBox(height: scaleFor(24)),

                    // Milestones Button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                              color: AppColor.buttonbackgroundcolor),
                          padding: EdgeInsets.symmetric(vertical: scaleFor(16)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (
                                  context) => const CoinMilestonesScreen(),
                            ),
                          );
                        },
                        child: Text(
                          'View Milestones',
                          style: TextStyle(
                            color: AppColor.buttonbackgroundcolor,
                            fontSize: scaleFor(16),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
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

