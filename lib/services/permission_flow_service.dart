import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geolocator/geolocator.dart';
import 'package:iconsax/iconsax.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/contacts_service.dart';
import 'package:unity/services/push_notification_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// Service to orchestrate a centralized permission onboarding dashboard on login/register.
class PermissionFlowService {
  PermissionFlowService._internal();

  static final PermissionFlowService instance = PermissionFlowService._internal();

  static const String _onboardingCompletedKey = 'permission_onboarding_completed';

  /// Check if the onboarding should be shown and invoke it if necessary.
  Future<void> checkAndShowOnboarding(BuildContext context, {bool force = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final completed = prefs.getBool(_onboardingCompletedKey) ?? false;
    if (completed) return;

    // Check if contacts are already uploaded from the API
    bool contactsAlreadySynced = false;
    try {
      debugPrint('[PermissionFlowService] Checking contact sync status from API...');
      final res = await ApiService().get(ApiEndpoints.contactsPermission, requiresAuth: true);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is Map<String, dynamic>) {
          final success = data['success'] ?? true;
          if (success) {
            final nestedData = data['data'];
            if (nestedData is Map<String, dynamic>) {
              if (nestedData['contacts_allowed'] == true) {
                contactsAlreadySynced = true;
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[PermissionFlowService] Error checking contacts status: $e');
    }

    // Determine which permissions are missing
    final hasNotification = await Permission.notification.status.isGranted;
    final loc = await Geolocator.checkPermission();
    final hasLocation = loc == LocationPermission.whileInUse || loc == LocationPermission.always;
    final hasContacts = await Permission.contacts.status.isGranted;
    final hasCamera = await Permission.camera.status.isGranted;

    // If all required permissions are already granted or contacts are synced, and other permissions are met, mark as completed
    if (hasNotification && hasLocation && (hasContacts || contactsAlreadySynced) && hasCamera) {
      await prefs.setBool(_onboardingCompletedKey, true);
      return;
    }

    if (!context.mounted) return;

    // Show the bottom sheet with all permissions dashboard
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) => PermissionDashboardBottomSheet(
        contactsAlreadySynced: contactsAlreadySynced,
      ),
    );
  }

  /// Mark onboarding as completed in SharedPreferences
  Future<void> markCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingCompletedKey, true);
  }
}

class PermissionDashboardBottomSheet extends StatefulWidget {
  final bool contactsAlreadySynced;

  const PermissionDashboardBottomSheet({
    super.key,
    required this.contactsAlreadySynced,
  });

  @override
  State<PermissionDashboardBottomSheet> createState() =>
      _PermissionDashboardBottomSheetState();
}

class _PermissionDashboardBottomSheetState
    extends State<PermissionDashboardBottomSheet> {
  bool _notificationsGranted = false;
  bool _locationGranted = false;
  bool _contactsGranted = false;
  bool _cameraGranted = false;
  bool _isRequesting = false;

  @override
  void initState() {
    super.initState();
    _checkCurrentPermissions();
  }

  Future<void> _checkCurrentPermissions() async {
    // 1. Notification
    final notificationStatus = await Permission.notification.status;
    final notificationVal = notificationStatus.isGranted || notificationStatus.isLimited;

    // 2. Location
    final locationPermission = await Geolocator.checkPermission();
    final locationVal = locationPermission == LocationPermission.whileInUse ||
        locationPermission == LocationPermission.always;

    // 3. Contacts
    final contactsStatus = await Permission.contacts.status;
    final contactsVal = contactsStatus.isGranted || contactsStatus.isLimited || widget.contactsAlreadySynced;

    // 4. Camera
    final cameraStatus = await Permission.camera.status;
    final cameraVal = cameraStatus.isGranted || cameraStatus.isLimited;

    if (mounted) {
      setState(() {
        _notificationsGranted = notificationVal;
        _locationGranted = locationVal;
        _contactsGranted = contactsVal;
        _cameraGranted = cameraVal;
      });
    }
  }

  Future<void> _handlePermissionRequest(String type) async {
    if (_isRequesting) return;
    setState(() {
      _isRequesting = true;
    });

    try {
      if (type == 'notification') {
        await PushNotificationService.instance.init();
      } else if (type == 'location') {
        await Geolocator.requestPermission();
      } else if (type == 'contacts') {
        await ContactsService.requestPermission();
      } else if (type == 'camera') {
        await Permission.camera.request();
      }
    } catch (e) {
      debugPrint('[PermissionDashboard] Error requesting $type: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isRequesting = false;
        });
        await _checkCurrentPermissions();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final double keyboardPadding = MediaQuery.of(context).viewInsets.bottom;
    final double bottomPadding = MediaQuery.of(context).padding.bottom;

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

          // Header Title
          Text(
            "Permissions Portal",
            textAlign: TextAlign.center,
            style: AppTypography.headingLarge.copyWith(
              color: AppColor.textHeading,
              fontWeight: FontWeight.w900,
            ),
          ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0),
          const SizedBox(height: 8),

          // Header Subtitle
          Text(
            "Enable permissions to get the full Peers Unity experience. You can customize these details at any time.",
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              color: AppColor.textSecondary,
              height: 1.4,
            ),
          ).animate().fadeIn(delay: 100.ms, duration: 300.ms),
          const SizedBox(height: 28),

          // Permission Dashboard Cards List
          Column(
            children: [
              _buildPermissionCard(
                title: "Stay Updated",
                description: "Allow notifications to receive messages, meetings, and circle updates.",
                icon: Iconsax.notification5,
                isGranted: _notificationsGranted,
                onTap: () => _handlePermissionRequest('notification'),
              ),
              _buildPermissionCard(
                title: "Find Nearby Peers",
                description: "Enable location services to discover members and events near you.",
                icon: Iconsax.location5,
                isGranted: _locationGranted,
                onTap: () => _handlePermissionRequest('location'),
              ),
              _buildPermissionCard(
                title: "Connect Easily",
                description: "Grant contact permission to find colleagues and build your business network.",
                icon: Iconsax.people5,
                isGranted: _contactsGranted,
                onTap: () => _handlePermissionRequest('contacts'),
                isSyncedStatus: widget.contactsAlreadySynced,
              ),
              _buildPermissionCard(
                title: "Scan QR Profiles",
                description: "Allow camera access to scan member QR codes and view cards.",
                icon: Iconsax.camera5,
                isGranted: _cameraGranted,
                onTap: () => _handlePermissionRequest('camera'),
              ),
            ],
          ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
          const SizedBox(height: 24),

          // Primary Get Started Button
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: () {
                PermissionFlowService.instance.markCompleted();
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: const Text(
                "CONTINUE TO APP",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionCard({
    required String title,
    required String description,
    required IconData icon,
    required bool isGranted,
    required VoidCallback onTap,
    bool isSyncedStatus = false,
  }) {
    final bool showSynced = isSyncedStatus && isGranted;

    return InkWell(
      onTap: isGranted ? null : onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColor.backgroundLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isGranted ? AppColor.success.withValues(alpha: 0.2) : AppColor.borderLight,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            // Icon in colored container
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isGranted
                    ? AppColor.success.withValues(alpha: 0.1)
                    : AppColor.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isGranted ? AppColor.success : AppColor.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 16),

            // Content text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.label.copyWith(
                      color: AppColor.textHeading,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: AppTypography.caption.copyWith(
                      color: AppColor.textSecondary,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Trailing action / badge
            if (isGranted)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColor.successLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check,
                      size: 14,
                      color: AppColor.success,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      showSynced ? "Synced" : "Enabled",
                      style: AppTypography.caption.copyWith(
                        color: AppColor.success,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              )
            else
              ElevatedButton(
                onPressed: _isRequesting ? null : onTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primary.withValues(alpha: 0.1),
                  foregroundColor: AppColor.primary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  "Enable",
                  style: AppTypography.buttonSmall.copyWith(
                    color: AppColor.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
