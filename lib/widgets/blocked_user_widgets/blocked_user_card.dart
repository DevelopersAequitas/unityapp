import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class BlockedUserCard extends StatelessWidget {
  final dynamic peer;
  final VoidCallback onUnblock;

  const BlockedUserCard({
    super.key,
    required this.peer,
    required this.onUnblock,
  });

  @override
  Widget build(BuildContext context) {
    final name = peer['display_name'] ?? peer['full_name'] ?? 'User';
    final avatar = peer['profile_photo_url'] ?? 'assets/peersuser.png';

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      leading: CircleAvatar(
        radius: 24,
        backgroundImage: avatar.startsWith('http')
            ? NetworkImage(avatar) as ImageProvider
            : const AssetImage('assets/peersuser.png'),
      ),
      title: Text(
        name,
        style: AppTypography.body.semiBold,
      ),
      subtitle: Text(
        peer['designation'] ?? 'Member',
        style: AppTypography.caption.withColor(Colors.grey),
      ),
      trailing: OutlinedButton(
        onPressed: onUnblock,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColor.error),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Text(
          'Unblock',
          style: AppTypography.caption.withColor(AppColor.error).semiBold,
        ),
      ),
    );
  }
}
