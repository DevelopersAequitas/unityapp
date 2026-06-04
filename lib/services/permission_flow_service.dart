import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geolocator/geolocator.dart';
import 'package:iconsax/iconsax.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/services/contacts_service.dart';
import 'package:unity/services/push_notification_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// Service to orchestrate a sequential permission onboarding flow on login/register.
class PermissionFlowService {
  PermissionFlowService._internal();

  static final PermissionFlowService instance = PermissionFlowService._internal();

  static const String _onboardingCompletedKey = 'permission_onboarding_completed';

  /// Check if the onboarding should be shown and invoke it if necessary.
  Future<void> checkAndShowOnboarding(BuildContext context, {bool force = false}) async {
    if (kDebugMode && !force) {
      debugPrint('[PermissionFlowService] Skipping permission onboarding in debug mode.');
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final completed = prefs.getBool(_onboardingCompletedKey) ?? false;
    if (completed) return;

    // Determine which permissions are missing
    final steps = await _buildPendingSteps();
    if (steps.isEmpty) {
      // If all permissions are already granted, mark as completed
      await prefs.setBool(_onboardingCompletedKey, true);
      return;
    }

    if (!context.mounted) return;

    // Show the bottom sheet with the sequential steps
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) => PermissionOnboardingBottomSheet(steps: steps),
    );
  }

  /// Mark onboarding as completed in SharedPreferences
  Future<void> markCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingCompletedKey, true);
  }

  /// Builds a list of permissions that still need to be requested.
  Future<List<PermissionStepData>> _buildPendingSteps() async {
    final List<PermissionStepData> steps = [];

    // 1. Notification Permission Status
    final notificationStatus = await Permission.notification.status;
    if (!notificationStatus.isGranted && !notificationStatus.isLimited) {
      steps.add(
        PermissionStepData(
          type: PermissionType.notification,
          title: "Stay Updated",
          description: "Allow notification access to receive instant updates on chat messages, meeting invitations, and circle updates.",
          icon: Iconsax.notification5,
          actionText: "Enable Notifications",
          requestAction: () async {
            // PushNotificationService init requests Firebase messaging permission
            await PushNotificationService.instance.init();
          },
        ),
      );
    }

    // 2. Location Permission Status
    final locationPermission = await Geolocator.checkPermission();
    if (locationPermission == LocationPermission.denied ||
        locationPermission == LocationPermission.deniedForever) {
      steps.add(
        PermissionStepData(
          type: PermissionType.location,
          title: "Find Nearby Peers",
          description: "Enable location services to discover peers near you, view maps, and explore local business events.",
          icon: Iconsax.location5,
          actionText: "Share Location",
          requestAction: () async {
            await Geolocator.requestPermission();
          },
        ),
      );
    }

    // 3. Contacts Permission Status
    final contactsStatus = await Permission.contacts.status;
    if (!contactsStatus.isGranted && !contactsStatus.isLimited) {
      steps.add(
        PermissionStepData(
          type: PermissionType.contacts,
          title: "Connect Easily",
          description: "Grant contact permission to find colleagues, build your business network, and send referrals seamlessly.",
          icon: Iconsax.people5,
          actionText: "Sync Contacts",
          requestAction: () async {
            // Triggers requestPermission which auto-uploads contacts if granted
            await ContactsService.requestPermission();
          },
        ),
      );
    }

    // 4. Camera Permission Status
    final cameraStatus = await Permission.camera.status;
    if (!cameraStatus.isGranted && !cameraStatus.isLimited) {
      steps.add(
        PermissionStepData(
          type: PermissionType.camera,
          title: "Scan QR Profiles",
          description: "Allow camera access to instantly scan members' QR codes and visit their profile cards.",
          icon: Iconsax.camera5,
          actionText: "Access Camera",
          requestAction: () async {
            await Permission.camera.request();
          },
        ),
      );
    }

    return steps;
  }
}

enum PermissionType { notification, location, contacts, camera }

class PermissionStepData {
  final PermissionType type;
  final String title;
  final String description;
  final IconData icon;
  final String actionText;
  final Future<void> Function() requestAction;

  PermissionStepData({
    required this.type,
    required this.title,
    required this.description,
    required this.icon,
    required this.actionText,
    required this.requestAction,
  });
}

class PermissionOnboardingBottomSheet extends StatefulWidget {
  final List<PermissionStepData> steps;

  const PermissionOnboardingBottomSheet({super.key, required this.steps});

  @override
  State<PermissionOnboardingBottomSheet> createState() =>
      _PermissionOnboardingBottomSheetState();
}

class _PermissionOnboardingBottomSheetState
    extends State<PermissionOnboardingBottomSheet> {
  int _currentStepIndex = 0;
  bool _isRequesting = false;

  PermissionStepData get _currentStep => widget.steps[_currentStepIndex];

  Future<void> _handlePermissionRequest() async {
    if (_isRequesting) return;
    setState(() {
      _isRequesting = true;
    });

    try {
      // Execute the request action
      await _currentStep.requestAction();
    } catch (e) {
      debugPrint('[PermissionOnboarding] Error during request action: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isRequesting = false;
        });
        _moveToNextStep();
      }
    }
  }

  void _moveToNextStep() {
    if (_currentStepIndex < widget.steps.length - 1) {
      setState(() {
        _currentStepIndex++;
      });
    } else {
      // Completed onboarding
      PermissionFlowService.instance.markCompleted();
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final double keyboardPadding = MediaQuery.of(context).viewInsets.bottom;
    final double bottomPadding = MediaQuery.of(context).padding.bottom;
    final int totalSteps = widget.steps.length;

    return Container(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: bottomPadding + 24 + keyboardPadding,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(32),
          topRight: Radius.circular(32),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 20,
            spreadRadius: 5,
            offset: Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Step count indicator
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "PERMISSION WIZARD",
                style: AppTypography.caption.copyWith(
                  color: AppColor.primary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              Text(
                "Step ${_currentStepIndex + 1} of $totalSteps",
                style: AppTypography.caption.copyWith(
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Horizontal Progress Indicators
          Row(
            children: List.generate(totalSteps, (index) {
              final isActive = index == _currentStepIndex;
              final isCompleted = index < _currentStepIndex;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 4,
                  margin: EdgeInsets.only(right: index == totalSteps - 1 ? 0 : 6),
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? AppColor.primary
                        : isActive
                            ? AppColor.primary.withValues(alpha: 0.5)
                            : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 36),

          // Icon container with animated entrance
          Center(
            key: ValueKey('${_currentStep.type}_icon_center'),
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColor.primary.withValues(alpha: 0.15),
                    AppColor.primary.withValues(alpha: 0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _currentStep.icon,
                size: 44,
                color: AppColor.primary,
              ),
            )
                .animate(key: ValueKey('${_currentStep.type}_icon_anim'))
                .scale(duration: 400.ms, curve: Curves.easeOutBack)
                .fadeIn(duration: 400.ms),
          ),
          const SizedBox(height: 28),

          // Title
          Text(
            _currentStep.title,
            textAlign: TextAlign.center,
            style: AppTypography.h3.copyWith(
              color: AppColor.textHeading,
              fontWeight: FontWeight.w900,
            ),
          )
              .animate(key: ValueKey('${_currentStep.type}_title_anim'))
              .fadeIn(delay: 100.ms, duration: 400.ms)
              .slideY(begin: 0.2, end: 0, delay: 100.ms, duration: 400.ms),
          const SizedBox(height: 12),

          // Description
          Text(
            _currentStep.description,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              color: AppColor.textSecondary,
              height: 1.5,
            ),
          )
              .animate(key: ValueKey('${_currentStep.type}_desc_anim'))
              .fadeIn(delay: 200.ms, duration: 400.ms)
              .slideY(begin: 0.2, end: 0, delay: 200.ms, duration: 400.ms),
          const SizedBox(height: 40),

          // Primary Request Action Button
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: _isRequesting ? null : _handlePermissionRequest,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: _isRequesting
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      _currentStep.actionText.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),

          // Skip / Cancel Option
          Center(
            child: TextButton(
              onPressed: _isRequesting ? null : _moveToNextStep,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: Text(
                "SKIP FOR NOW",
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
