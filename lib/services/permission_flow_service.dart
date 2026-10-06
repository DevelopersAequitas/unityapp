import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/constants/app_assets.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/contacts_service.dart';
import 'package:unity/services/push_notification_service.dart';
import 'package:unity/theme/color/app_color.dart';

/// Service to orchestrate a standard WhatsApp-style permission prompt on launch.
class PermissionFlowService {
  PermissionFlowService._internal();

  static final PermissionFlowService instance = PermissionFlowService._internal();

  static const String _onboardingCompletedKey = 'permission_onboarding_completed';

  /// Flag for testing the designs of the permission screen. Set to true to force show on restart.
  static bool debugForceShow = false;

  /// Check if the onboarding dialog should be shown and invoke it if necessary.
  Future<void> checkAndShowOnboarding(BuildContext context, {bool force = false}) async {
    final isForced = force || debugForceShow;
    final prefs = await SharedPreferences.getInstance();
    final completed = prefs.getBool(_onboardingCompletedKey) ?? false;
    if (completed && !isForced) {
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
    final hasCamera = await Permission.camera.status.isGranted;

    // If all required permissions are already granted or contacts are synced, mark as completed
    if (!isForced && hasNotification && hasLocation && (hasContacts || contactsAlreadySynced) && hasCamera) {
      await prefs.setBool(_onboardingCompletedKey, true);
      return;
    }

    if (!context.mounted) return;

    // Show standard WhatsApp-style permission dialog
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PermissionDialog(
        contactsAlreadySynced: contactsAlreadySynced,
      ),
    );
  }

  /// Mark onboarding as completed in SharedPreferences
  Future<void> markCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingCompletedKey, true);
  }

  /// Request a specific feature permission dynamically when accessed in the app.
  /// Returns true if permission is granted.
  /// If permanently denied (denied multiple times), shows a SnackBar guiding the user to App Settings.
  static Future<bool> requestFeaturePermission(
    BuildContext context, {
    required Permission permission,
    required String featureName,
  }) async {
    var status = await permission.status;

    if (status.isGranted || status.isLimited) {
      return true;
    }

    if (status.isPermanentlyDenied) {
      if (context.mounted) {
        showPermissionSettingsSnackBar(context, featureName: featureName);
      }
      return false;
    }

    final result = await permission.request();
    if (result.isGranted || result.isLimited) {
      return true;
    }

    if (result.isPermanentlyDenied) {
      if (context.mounted) {
        showPermissionSettingsSnackBar(context, featureName: featureName);
      }
    }

    return false;
  }

  /// Show a SnackBar prompting the user to open app settings when a permission is permanently denied.
  static void showPermissionSettingsSnackBar(
    BuildContext context, {
    required String featureName,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$featureName permission is permanently denied. Please allow access in App Settings.',
          style: const TextStyle(color: Colors.white, fontSize: 13),
        ),
        backgroundColor: const Color(0xFF323232),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'SETTINGS',
          textColor: AppColor.primary,
          onPressed: () {
            openAppSettings();
          },
        ),
      ),
    );
  }
}

/// Standard WhatsApp-style permission modal dialog.
class PermissionDialog extends StatefulWidget {
  final bool contactsAlreadySynced;

  const PermissionDialog({
    super.key,
    required this.contactsAlreadySynced,
  });

  @override
  State<PermissionDialog> createState() => _PermissionDialogState();
}

class _PermissionDialogState extends State<PermissionDialog> {
  bool _isProcessing = false;

  Future<void> _handleAllow() async {
    if (_isProcessing) return;
    setState(() {
      _isProcessing = true;
    });

    try {
      // Batch request all permissions at once
      Map<Permission, PermissionStatus> statuses = await [
        Permission.notification,
        Permission.contacts,
        Permission.camera,
        Permission.location,
      ].request();

      // Initialize push notifications
      await PushNotificationService.instance.init();

      // Upload contacts if permission granted
      if (statuses[Permission.contacts]?.isGranted == true) {
        await ContactsService.uploadContacts();
      }
    } catch (e) {
      debugPrint('[PermissionDialog] Error requesting permissions: $e');
    } finally {
      await PermissionFlowService.instance.markCompleted();
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _handleDeny() async {
    await PermissionFlowService.instance.markCompleted();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E1E1E);
    final isFempreneur = AppEnvironment.product == Product.fampreneur;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 24.0),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // Main Dialog Body
          Container(
            margin: const EdgeInsets.only(top: 28), // Allowance for floating logo badge
            padding: const EdgeInsets.fromLTRB(24, 38, 24, 20),
            decoration: BoxDecoration(
              color: cardBgColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Permission Icons Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildIconItem(Icons.person),
                    const SizedBox(width: 14),
                    _buildIconItem(Icons.mic),
                    const SizedBox(width: 14),
                    _buildIconItem(Icons.videocam),
                    const SizedBox(width: 14),
                    _buildIconItem(Icons.location_on),
                  ],
                ),
                const SizedBox(height: 24),
                // Dialog Prompt Title & Description
                if (isFempreneur) ...[
                  Text(
                    "Stay Connected with ${AppEnvironment.appName}",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "To help you connect with members, participate in audio & video discussions, discover nearby community events, and receive updates, ${AppEnvironment.appName} requests access to contacts, microphone, camera, location, and notifications.",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: isDark ? Colors.white70 : const Color(0xFF4B5563),
                      height: 1.45,
                    ),
                  ),
                ] else ...[
                  Text(
                    "Allow ${AppEnvironment.appName} to access your contacts, microphone, camera, location, and notifications?",
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                      height: 1.35,
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                // Bottom Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _isProcessing ? null : _handleDeny,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      child: Text(
                        isFempreneur ? "Not Now" : "DENY",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: isFempreneur
                              ? (isDark ? Colors.white70 : const Color(0xFF6B7280))
                              : AppColor.primary,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _isProcessing ? null : _handleAllow,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: _isProcessing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              isFempreneur ? "Continue" : "ALLOW",
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                              ),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Top Floating Badge with App Logo
          Positioned(
            top: 0,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(4),
              child: ClipOval(
                child: Image.asset(
                  AppAssets.unityLogo,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: AppColor.primary,
                      child: const Icon(
                        Icons.shield,
                        color: Colors.white,
                        size: 28,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconItem(IconData icon) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColor.primary.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        size: 24,
        color: AppColor.primary,
      ),
    );
  }
}

