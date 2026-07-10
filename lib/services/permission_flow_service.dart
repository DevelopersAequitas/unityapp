import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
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

  /// Flag for testing the designs of the permission screen. Set to true to force show on restart.
  static bool debugForceShow = false;

  /// Check if the onboarding should be shown and invoke it if necessary.
  Future<void> checkAndShowOnboarding(BuildContext context, {bool force = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final completed = prefs.getBool(_onboardingCompletedKey) ?? false;
    if (completed && !force && !debugForceShow) {
      return;
    }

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
    await Permission.camera.status.isGranted;

    // If all required permissions are already granted or contacts are synced, and other permissions are met, mark as completed
    if (!debugForceShow && hasNotification && hasLocation && (hasContacts || contactsAlreadySynced)) {
      await prefs.setBool(_onboardingCompletedKey, true);
      return;
    }

    if (!context.mounted) return;

    // Show the full screen dashboard
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PermissionDashboardScreen(
          contactsAlreadySynced: contactsAlreadySynced,
        ),
        fullscreenDialog: false,
      ),
    );
  }

  /// Mark onboarding as completed in SharedPreferences
  Future<void> markCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingCompletedKey, true);
  }
}

class PermissionDashboardScreen extends StatefulWidget {
  final bool contactsAlreadySynced;

  const PermissionDashboardScreen({
    super.key,
    required this.contactsAlreadySynced,
  });

  @override
  State<PermissionDashboardScreen> createState() =>
      _PermissionDashboardScreenState();
}

class _PermissionDashboardScreenState
    extends State<PermissionDashboardScreen> {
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
        final status = await Permission.notification.status;
        if (status.isPermanentlyDenied) {
          await _showSettingsDialog("Notifications");
        } else {
          await PushNotificationService.instance.init();
          final newStatus = await Permission.notification.status;
          if (newStatus.isPermanentlyDenied) {
            await _showSettingsDialog("Notifications");
          }
        }
      } else if (type == 'location') {
        final status = await Permission.location.status;
        if (status.isPermanentlyDenied) {
          await _showSettingsDialog("Location");
        } else {
          await Geolocator.requestPermission();
          final newStatus = await Permission.location.status;
          if (newStatus.isPermanentlyDenied) {
            await _showSettingsDialog("Location");
          }
        }
      } else if (type == 'contacts') {
        final status = await Permission.contacts.status;
        if (status.isPermanentlyDenied) {
          await _showSettingsDialog("Contacts");
        } else {
          await ContactsService.requestPermission();
          final newStatus = await Permission.contacts.status;
          if (newStatus.isPermanentlyDenied) {
            await _showSettingsDialog("Contacts");
          }
        }
      } else if (type == 'camera') {
        final status = await Permission.camera.status;
        if (status.isPermanentlyDenied) {
          await _showSettingsDialog("Camera");
        } else {
          final newStatus = await Permission.camera.request();
          if (newStatus.isPermanentlyDenied) {
            await _showSettingsDialog("Camera");
          }
        }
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

  Future<void> _showSettingsDialog(String permissionName) async {
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          '$permissionName Required',
          style: AppTypography.title,
        ),
        content: Text(
          'You have permanently denied the $permissionName permission. Please go to app settings to enable it.',
          style: AppTypography.bodyMedium.copyWith(color: AppColor.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: AppTypography.bodyMedium.copyWith(color: AppColor.textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primary,
              foregroundColor: AppColor.textOnPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            child: Text('Open Settings', style: AppTypography.buttonSmall),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 16),
              // Header Title
              Text(
                "Permissions Setup",
                textAlign: TextAlign.center,
                style: AppTypography.headingLarge,
              ),
              const SizedBox(height: 12),
              // Header Description
              Text(
                "Enable these permissions to unlock the full potential of our app. You can grant them now or continue without them.",
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColor.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              
              // Permission Settings List
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _buildPermissionCard(
                      title: "Push Notifications",
                      description: "Stay updated with important alerts, messages, and app updates.",
                      icon: Icons.notifications_outlined,
                      isGranted: _notificationsGranted,
                      onTap: () => _handlePermissionRequest('notification'),
                    ),
                    _buildPermissionCard(
                      title: "Location Services",
                      description: "Required to find nearby events and connect with community members.",
                      icon: Icons.location_on_outlined,
                      isGranted: _locationGranted,
                      onTap: () => _handlePermissionRequest('location'),
                    ),
                    _buildPermissionCard(
                      title: "Contact Access",
                      description: "Sync your contacts to easily connect and network with your peers. Your contacts are securely encrypted to match connections, and are never stored or shared publicly.",
                      icon: Icons.people_outline,
                      isGranted: _contactsGranted,
                      onTap: () => _handlePermissionRequest('contacts'),
                      isSyncedStatus: widget.contactsAlreadySynced,
                    ),
                    _buildPermissionCard(
                      title: "Camera Permission",
                      description: "Used for scanning QR codes and taking profile pictures.",
                      icon: Icons.photo_camera_outlined,
                      isGranted: _cameraGranted,
                      onTap: () => _handlePermissionRequest('camera'),
                    ),
                  ],
                ),
              ),
              
              // Continue Button
              Container(
                padding: const EdgeInsets.only(top: 16.0),
                child: SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      PermissionFlowService.instance.markCompleted();
                      Navigator.of(context).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primary,
                      foregroundColor: AppColor.textOnPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      "CONTINUE",
                      style: AppTypography.button,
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

  Widget _buildPermissionCard({
    required String title,
    required String description,
    required IconData icon,
    required bool isGranted,
    required VoidCallback onTap,
    bool isSyncedStatus = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
          color: AppColor.borderLight.withValues(alpha: 0.6),
          width: 0.8,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Leading Icon
          Padding(
            padding: const EdgeInsets.only(top: 2.0),
            child: Icon(
              icon,
              color: isGranted ? AppColor.primary : AppColor.iconSecondary,
              size: 24.0,
            ),
          ),
          const SizedBox(width: 16.0),
          // Texts
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: AppTypography.titleSmall.copyWith(
                    color: AppColor.textHeading,
                  ),
                ),
                const SizedBox(height: 4.0),
                Text(
                  description,
                  style: AppTypography.caption.copyWith(
                    color: AppColor.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12.0),
          // Switch Toggle
          Switch.adaptive(
            value: isGranted,
            activeThumbColor: AppColor.primary,
            activeTrackColor: AppColor.primary.withValues(alpha: 0.4),
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: AppColor.borderLight,
            onChanged: _isRequesting
                ? null
                : (val) {
                    if (val && !isGranted) {
                      onTap();
                    }
                  },
          ),
        ],
      ),
    );
  }
}
