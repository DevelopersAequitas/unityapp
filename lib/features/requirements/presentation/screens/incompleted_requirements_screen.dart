import 'package:flutter/material.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import '../widgets/latest_requirements_widget.dart';

class IncompletedRequirementsScreen extends StatefulWidget {
  const IncompletedRequirementsScreen({super.key});

  @override
  State<IncompletedRequirementsScreen> createState() =>
      _IncompletedRequirementsScreenState();
}

class _IncompletedRequirementsScreenState
    extends State<IncompletedRequirementsScreen> {
  bool _isCheckingAccess = true;

  @override
  void initState() {
    super.initState();
    _refreshAccess();
  }

  Future<void> _refreshAccess() async {
    await AccessControlService.refreshFromServerIfPossible();
    if (mounted) {
      setState(() {
        _isCheckingAccess = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingAccess) {
      return Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: SharedAppBar(title: const Text('Open Requirements')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (AccessControlService.isFreePeer) {
      return Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: SharedAppBar(title: const Text('Open Requirements')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 64,
                  color: Colors.redAccent,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Open Requirements Blocked',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Viewing open requirements is a premium feature. Please upgrade your plan to unlock it.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      SubscriptionScreen.route(),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Upgrade Now'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(title: const Text('Open Requirements')),
      body: const SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: LatestRequirementsWidget(),
        ),
      ),
    );
  }
}
