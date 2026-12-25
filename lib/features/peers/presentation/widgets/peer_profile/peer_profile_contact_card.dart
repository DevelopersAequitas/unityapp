import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/theme/app_typography.dart';
import 'package:unity_app/core/utils/paywall_gate_helper.dart';
import 'package:unity_app/core/widgets/app_snack_bar.dart';
import 'package:unity_app/features/profile/domain/entities/contact_visibility.dart';
import 'package:unity_app/features/profile/domain/entities/profile_entity.dart';
import 'package:unity_app/features/profile/presentation/bloc/profile_bloc.dart';

class PeerProfileContactCard extends StatelessWidget {
  final ProfileEntity profile;

  const PeerProfileContactCard({super.key, required this.profile});

  Future<void> _open(BuildContext context, String scheme, String value) async {
    if (!profile.allowsContact(context.read<ProfileBloc>().state.profile) ||
        !PaywallGateHelper.checkPro(context))
      return;
    final uri = Uri(scheme: scheme, path: value);
    try {
      if (await launchUrl(uri)) return;
    } catch (_) {
      // The device may have no application for this contact method.
    }
    if (context.mounted)
      AppSnackBar.showInfo(context, 'Unable to open this contact method.');
  }

  @override
  Widget build(BuildContext context) {
    final viewer = context.select((ProfileBloc bloc) => bloc.state.profile);
    final allowed = profile.allowsContact(viewer);
    final email = profile.email?.trim() ?? '';
    final phone = profile.phone?.trim() ?? '';
    if (allowed && email.isEmpty && phone.isEmpty)
      return const SizedBox.shrink();
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      color: dark ? AppColor.darkSurface : AppColor.lightSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: dark ? AppColor.darkBorder : AppColor.lightBorder,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Contact Information', style: AppTypography.titleSmall),
            if (email.isNotEmpty) _row(context, allowed, email, true),
            if (phone.isNotEmpty) _row(context, allowed, phone, false),
            if (!allowed && email.isEmpty && phone.isEmpty)
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.lock_outline),
                title: Text('Contact details are private.'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, bool allowed, String value, bool email) {
    final masked = value.contains('•') || value.contains('*');
    final visible = allowed && !masked;
    final display = allowed
        ? value
        : (email ? maskContactEmail(value) : maskContactPhone(value));
    return Row(
      children: [
        Icon(email ? Icons.mail_outline : Icons.phone_outlined, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(display, style: AppTypography.bodySmall)),
        IconButton(
          tooltip: visible
              ? (email ? 'Send email' : 'Call')
              : 'Private contact details',
          onPressed: visible
              ? () => _open(context, email ? 'mailto' : 'tel', value)
              : null,
          icon: !visible
              ? const Icon(Icons.lock_outline)
              : email
              ? Image.asset(
                  'assets/images/gmail.png',
                  width: 20,
                  height: 20,
                  errorBuilder: (_, _, _) => const Icon(Icons.mail_outline),
                )
              : const Icon(Icons.phone_outlined, color: AppColor.success),
        ),
      ],
    );
  }
}
