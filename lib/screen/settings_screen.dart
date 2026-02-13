import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// Settings screen with a Permissions section.
/// User can see all permissions used by the app and toggle access (request or open app settings).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  Map<Permission, PermissionStatus> _status = {};
  bool _loading = true;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatuses();
    }
  }

  static const List<({
    Permission permission,
    String title,
    String description,
    IconData icon,
  })> _permissions = [
    (
      permission: Permission.camera,
      title: 'Camera',
      description: 'Take photos and record videos',
      icon: Icons.camera_alt_outlined,
    ),
    (
      permission: Permission.photos,
      title: 'Photos & media',
      description: 'Select and share images from your gallery',
      icon: Icons.photo_library_outlined,
    ),
    (
      permission: Permission.contacts,
      title: 'Contacts',
      description: 'Pick contact name and number for referrals',
      icon: Icons.contacts_outlined,
    ),
    (
      permission: Permission.notification,
      title: 'Notifications',
      description: 'Receive push notifications and updates',
      icon: Icons.notifications_outlined,
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshStatuses();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refreshStatuses() async {
    setState(() => _loading = true);
    final Map<Permission, PermissionStatus> status = {};
    for (final p in _permissions) {
      status[p.permission] = await p.permission.status;
    }
    if (mounted) {
      setState(() {
        _status = status;
        _loading = false;
      });
    }
  }

  bool _isGranted(Permission permission) {
    final status = _status[permission];
    return status == PermissionStatus.granted ||
        status == PermissionStatus.limited;
  }

  Future<void> _onPermissionSwitchChanged(
    Permission permission,
    bool value,
  ) async {
    if (value) {
      final status = await permission.request();
      if (mounted) {
        setState(() => _status[permission] = status);
        if (status.isPermanentlyDenied) {
          _showOpenSettingsSnackBar();
        } else if (!status.isGranted && !status.isLimited) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Permission denied. You can enable it in app settings.',
              ),
              action: SnackBarAction(
                label: 'Open settings',
                onPressed: () => openAppSettings(),
              ),
            ),
          );
        }
      }
    } else {
      await openAppSettings();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Use device settings to revoke this permission. Returning here will refresh the status.',
            ),
            duration: Duration(seconds: 4),
          ),
        );
      }
    }
  }

  void _showOpenSettingsSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Permission was permanently denied. Open app settings to enable it.',
        ),
        action: SnackBarAction(
          label: 'Open settings',
          onPressed: () => openAppSettings(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundSecondary,
      appBar: AppBar(
        title: Text(
          'Settings',
          style: AppTypography.bodyLarge.copyWith(
            color: AppColor.headingtext,
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: AppColor.background,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, size: 20, color: AppColor.headingtext),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 6),
                  child: Text(
                    'Permissions',
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColor.headingtext,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 10),
                  child: Text(
                    'Control app access. Disabling may limit some features.',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ),
                Material(
                  color: AppColor.background,
                  borderRadius: BorderRadius.circular(12),
                  elevation: 0,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Column(
                      children: [
                        for (int i = 0; i < _permissions.length; i++) ...[
                          _buildPermissionTile(_permissions[i]),
                          if (i < _permissions.length - 1)
                            Divider(height: 1, indent: 56, endIndent: 12, color: AppColor.dividerLight),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildPermissionTile(
    ({
      Permission permission,
      String title,
      String description,
      IconData icon,
    }) p,
  ) {
    final granted = _isGranted(p.permission);
    final status = _status[p.permission];
    final permanentlyDenied = status == PermissionStatus.permanentlyDenied;

    return InkWell(
      onTap: permanentlyDenied
          ? () => openAppSettings()
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColor.primaryUltraLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(p.icon, color: AppColor.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    p.title,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColor.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    p.description,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.textSecondary,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (permanentlyDenied) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Tap to open settings',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColor.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Switch(
              value: granted,
              onChanged: (value) =>
                  _onPermissionSwitchChanged(p.permission, value),
              activeTrackColor: AppColor.primary.withOpacity(0.5),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ],
        ),
      ),
    );
  }
}
