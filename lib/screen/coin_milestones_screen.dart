import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/models/coin_model.dart';

class CoinMilestonesScreen extends StatefulWidget {
  const CoinMilestonesScreen({super.key});

  @override
  State<CoinMilestonesScreen> createState() => _CoinMilestonesScreenState();
}

class _CoinMilestonesScreenState extends State<CoinMilestonesScreen> {
  String _selectedTab = 'In Progress';
  int _totalCoins = 1250;
  final List<Milestone> _milestones = [];

  @override
  void initState() {
    super.initState();
    _loadMilestones();
  }

  void _loadMilestones() {
    _milestones.addAll([
      Milestone(
        id: '1',
        title: 'Complete 10 tasks',
        description: 'Complete 10 tasks to unlock this achievement',
        currentProgress: 7,
        targetProgress: 10,
        coinReward: 100,
        isCompleted: false,
        icon: 'task',
      ),
      Milestone(
        id: '2',
        title: 'Invite 3 friends',
        description: 'Invite 3 friends to join the community',
        currentProgress: 1,
        targetProgress: 3,
        coinReward: 150,
        isCompleted: false,
        icon: 'people',
      ),
      Milestone(
        id: '3',
        title: 'Log in 7 days in a row',
        description: 'Maintain a 7-day login streak',
        currentProgress: 4,
        targetProgress: 7,
        coinReward: 75,
        isCompleted: false,
        icon: 'calendar',
      ),
      Milestone(
        id: '4',
        title: 'First task completed',
        description: 'Complete your first task',
        currentProgress: 1,
        targetProgress: 1,
        coinReward: 50,
        isCompleted: true,
        icon: 'check',
      ),
    ]);
  }

  List<Milestone> get _filteredMilestones {
    if (_selectedTab == 'In Progress') {
      return _milestones.where((m) => !m.isCompleted).toList();
    } else {
      return _milestones.where((m) => m.isCompleted).toList();
    }
  }

  IconData _getIcon(String iconName) {
    switch (iconName) {
      case 'task':
        return Icons.task_alt;
      case 'people':
        return Icons.people;
      case 'calendar':
        return Icons.calendar_today;
      case 'check':
        return Icons.check_circle;
      default:
        return Icons.star;
    }
  }

  String _getProgressText(Milestone milestone) {
    if (milestone.isCompleted) {
      return 'Achievement unlocked!';
    }
    switch (milestone.id) {
      case '1':
        return '${milestone.currentProgress}/${milestone.targetProgress} tasks completed';
      case '2':
        return '${milestone.currentProgress}/${milestone.targetProgress} friends invited';
      case '3':
        return 'Currently on a ${milestone.currentProgress}-day streak';
      default:
        return '${milestone.currentProgress}/${milestone.targetProgress}';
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
          'Milestones',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: scaleFor(18),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Coins Display
              Row(
                children: [
                  SizedBox(
                    width: scaleFor(32),
                    height: scaleFor(32),
                    child: Image.asset(
                      'assets/coin.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  SizedBox(width: scaleFor(8)),
                  Text(
                    '$_totalCoins',
                    style: TextStyle(
                      fontSize: scaleFor(24),
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
              SizedBox(height: scaleFor(4)),
              Text(
                'Unlock achievements and earn coins!',
                style: TextStyle(
                  fontSize: scaleFor(14),
                  color: Colors.grey.shade600,
                ),
              ),
              SizedBox(height: scaleFor(24)),

              // Filter Tabs
              Row(
                children: [
                  Expanded(
                    child: _buildTab('In Progress', scaleFor),
                  ),
                  SizedBox(width: scaleFor(8)),
                  Expanded(
                    child: _buildTab('Completed', scaleFor),
                  ),
                ],
              ),
              SizedBox(height: scaleFor(24)),

              // Milestones List
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _filteredMilestones.length,
                itemBuilder: (context, index) {
                  final milestone = _filteredMilestones[index];
                  return _buildMilestoneCard(milestone, scaleFor);
                },
              ),
              SizedBox(height: scaleFor(24)),

              // Learn More Button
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
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Learn more about coins feature coming soon!'),
                      ),
                    );
                  },
                  child: Text(
                    'Learn more about coins',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: scaleFor(16),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab(String label, double Function(double) scaleFor) {
    final isSelected = _selectedTab == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTab = label;
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(vertical: scaleFor(12)),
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
            fontSize: scaleFor(14),
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : Colors.grey.shade600,
          ),
        ),
      ),
    );
  }

  Widget _buildMilestoneCard(Milestone milestone, double Function(double) scaleFor) {
    return Container(
      margin: EdgeInsets.only(bottom: scaleFor(16)),
      padding: EdgeInsets.all(scaleFor(16)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: scaleFor(48),
            height: scaleFor(48),
            decoration: BoxDecoration(
              color: milestone.isCompleted
                  ? Colors.green.shade50
                  : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              _getIcon(milestone.icon),
              color: milestone.isCompleted
                  ? Colors.green
                  : Colors.grey.shade600,
              size: scaleFor(24),
            ),
          ),
          SizedBox(width: scaleFor(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  milestone.title,
                  style: TextStyle(
                    fontSize: scaleFor(16),
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: scaleFor(4)),
                if (!milestone.isCompleted) ...[
                  Text(
                    _getProgressText(milestone),
                    style: TextStyle(
                      fontSize: scaleFor(12),
                      color: Colors.grey.shade600,
                    ),
                  ),
                  SizedBox(height: scaleFor(8)),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: milestone.progressPercentage,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColor.buttonbackgroundcolor,
                      ),
                      minHeight: scaleFor(6),
                    ),
                  ),
                ] else
                  Text(
                    _getProgressText(milestone),
                    style: TextStyle(
                      fontSize: scaleFor(12),
                      color: Colors.green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: scaleFor(8)),
          Row(
            children: [
              SizedBox(
                width: scaleFor(20),
                height: scaleFor(20),
                child: Image.asset(
                  'assets/coin.png',
                  fit: BoxFit.contain,
                ),
              ),
              SizedBox(width: scaleFor(4)),
              Text(
                '+${milestone.coinReward}',
                style: TextStyle(
                  fontSize: scaleFor(16),
                  fontWeight: FontWeight.bold,
                  color: Colors.amber.shade700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

