import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/models/coin_model.dart';

class CoinLedgerScreen extends StatefulWidget {
  const CoinLedgerScreen({super.key});

  @override
  State<CoinLedgerScreen> createState() => _CoinLedgerScreenState();
}

class _CoinLedgerScreenState extends State<CoinLedgerScreen> {
  String _selectedFilter = 'All';
  final List<CoinTransaction> _allTransactions = [];
  int _totalBalance = 1250;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  void _loadTransactions() {
    _allTransactions.addAll([
      CoinTransaction(
        id: '1',
        type: 'earned',
        title: 'Daily Login Bonus',
        description: 'Daily check-in reward',
        amount: 50,
        date: DateTime(2023, 10, 26),
        icon: 'star',
      ),
      CoinTransaction(
        id: '2',
        type: 'spent',
        title: 'Purchase: Power-Up',
        description: 'Bought power-up item',
        amount: -100,
        date: DateTime(2023, 10, 25),
        icon: 'shopping_bag',
      ),
      CoinTransaction(
        id: '3',
        type: 'received',
        title: 'Gift from Alex',
        description: 'Received gift from friend',
        amount: 200,
        date: DateTime(2023, 10, 24),
        icon: 'card_giftcard',
      ),
      CoinTransaction(
        id: '4',
        type: 'earned',
        title: 'Quest Completion',
        description: 'Completed quest successfully',
        amount: 150,
        date: DateTime(2023, 10, 23),
        icon: 'emoji_events',
      ),
    ]);
  }

  List<CoinTransaction> get _filteredTransactions {
    if (_selectedFilter == 'All') {
      return _allTransactions;
    } else if (_selectedFilter == 'Earned') {
      return _allTransactions.where((t) => t.type == 'earned').toList();
    } else if (_selectedFilter == 'Spent') {
      return _allTransactions.where((t) => t.type == 'spent').toList();
    } else if (_selectedFilter == 'Received') {
      return _allTransactions.where((t) => t.type == 'received').toList();
    }
    return _allTransactions;
  }

  String _formatDate(DateTime date) {
    return '${_getMonthName(date.month)} ${date.day}, ${date.year}';
  }

  String _getMonthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return months[month - 1];
  }

  IconData _getIcon(String iconName) {
    switch (iconName) {
      case 'star':
        return Icons.star;
      case 'shopping_bag':
        return Icons.shopping_bag;
      case 'emoji_events':
        return Icons.emoji_events;
      case 'card_giftcard':
        return Icons.card_giftcard;
      default:
        return Icons.attach_money;
    }
  }

  Color _getIconColor(String type) {
    switch (type) {
      case 'earned':
        return Colors.green;
      case 'spent':
        return Colors.red;
      case 'received':
        return AppColor.buttonbackgroundcolor;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;

    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final double padding = scaleFor(16);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Coin Ledger',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: scaleFor(18),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list, color: Colors.black),
            onPressed: () {
              // Show filter options
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Total Balance Card
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(scaleFor(24)),
                decoration: BoxDecoration(
                  color: AppColor.buttonbackgroundcolor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Balance',
                      style: TextStyle(
                        fontSize: scaleFor(14),
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                    SizedBox(height: scaleFor(8)),
                    Row(
                      children: [
                        SizedBox(
                          width: scaleFor(40),
                          height: scaleFor(40),
                          child: Image.asset(
                            'assets/coin.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                        SizedBox(width: scaleFor(8)),
                        Text(
                          '$_totalBalance',
                          style: TextStyle(
                            fontSize: scaleFor(32),
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: scaleFor(24)),

              // Filter Tabs
              Row(
                children: [
                  _buildFilterTab('All', scaleFor),
                  SizedBox(width: scaleFor(8)),
                  _buildFilterTab('Earned', scaleFor),
                  SizedBox(width: scaleFor(8)),
                  _buildFilterTab('Spent', scaleFor),
                  SizedBox(width: scaleFor(8)),
                  _buildFilterTab('Received', scaleFor),
                ],
              ),
              SizedBox(height: scaleFor(24)),

              // Transactions List
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _filteredTransactions.length,
                itemBuilder: (context, index) {
                  final transaction = _filteredTransactions[index];
                  final isPositive = transaction.amount > 0;
                  final iconColor = _getIconColor(transaction.type);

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
                            color: iconColor.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _getIcon(transaction.icon),
                            color: iconColor,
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
                          '${isPositive ? '+' : ''}${transaction.amount}',
                          style: TextStyle(
                            fontSize: scaleFor(16),
                            fontWeight: FontWeight.bold,
                            color: isPositive ? Colors.green : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterTab(String label, double Function(double) scaleFor) {
    final isSelected = _selectedFilter == label;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedFilter = label;
          });
        },
        child: Container(
          padding: EdgeInsets.symmetric(vertical: scaleFor(10)),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColor.buttonbackgroundcolor
                : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? AppColor.buttonbackgroundcolor
                  : Colors.grey.shade300,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: scaleFor(13),
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : Colors.grey.shade600,
            ),
          ),
        ),
      ),
    );
  }
}

