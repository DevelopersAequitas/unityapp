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
    const bool debugAlwaysShow = true; // Set to true to test the permission flow on every restart

    final prefs = await SharedPreferences.getInstance();
    final completed = prefs.getBool(_onboardingCompletedKey) ?? false;
    if (completed && !force && !debugAlwaysShow) return;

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
    if (!debugAlwaysShow && hasNotification && hasLocation && (hasContacts || contactsAlreadySynced) && hasCamera) {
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
        fullscreenDialog: true,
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
        title: Text('$permissionName Required', style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text('You have permanently denied the $permissionName permission. Please go to app settings to enable it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: Colors.grey.shade600)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    final allGranted = _notificationsGranted &&
        _locationGranted &&
        _contactsGranted &&
        _cameraGranted;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              // Header Title
              const Text(
                "Permissions Setup",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 12),
              // Header Description
              Text(
                "Enable these permissions to unlock the full potential of our app. You must grant them to continue.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              
              // Permission Settings List
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildPermissionCard(
                      title: "Push Notifications",
                      description: "Stay updated with important alerts, messages, and app updates.",
                      icon: Iconsax.notification5,
                      isGranted: _notificationsGranted,
                      onTap: () => _handlePermissionRequest('notification'),
                    ),
                    _buildPermissionCard(
                      title: "Location Services",
                      description: "Required to find nearby events and connect with community members.",
                      icon: Iconsax.location5,
                      isGranted: _locationGranted,
                      onTap: () => _handlePermissionRequest('location'),
                    ),
                    _buildPermissionCard(
                      title: "Contact Access",
                      description: "Sync your contacts to easily connect and network with your peers.",
                      icon: Iconsax.people5,
                      isGranted: _contactsGranted,
                      onTap: () => _handlePermissionRequest('contacts'),
                      isSyncedStatus: widget.contactsAlreadySynced,
                    ),
                    _buildPermissionCard(
                      title: "Camera Permission",
                      description: "Used for scanning QR codes and taking profile pictures.",
                      icon: Iconsax.camera5,
                      isGranted: _cameraGranted,
                      onTap: () => _handlePermissionRequest('camera'),
                    ),
                  ],
                ),
              ),
              
              // Continue Button
              Container(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  height: 56,
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: allGranted
                        ? () {
                            PermissionFlowService.instance.markCompleted();
                            Navigator.of(context).pop();
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primary,
                      disabledBackgroundColor: Colors.grey.shade300,
                      foregroundColor: Colors.white,
                      disabledForegroundColor: Colors.grey.shade500,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      "CONTINUE",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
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
    final bool showSynced = isSyncedStatus && isGranted;

    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          leading: Icon(
            icon,
            color: isGranted ? AppColor.primary : Colors.grey.shade400,
            size: 28,
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: Colors.black87,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              description,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
          trailing: Switch(
            value: isGranted,
            activeColor: AppColor.primary,
            activeTrackColor: AppColor.primary.withValues(alpha: 0.5),
            onChanged: _isRequesting
                ? null
                : (val) {
                    if (val && !isGranted) {
                      onTap();
                    }
                  },
          ),
        ),
      ],
    );
  }
}
