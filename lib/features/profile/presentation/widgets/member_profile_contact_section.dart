import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:url_launcher/url_launcher.dart';

class MemberProfileContactSection extends StatelessWidget {
  final ProfileEntity member;
  final ProfileEntity? ownProfile;

  const MemberProfileContactSection({
    super.key,
    required this.member,
    this.ownProfile,
  });

  @override
  Widget build(BuildContext context) {
    final double w = MediaQuery.sizeOf(context).width;
    double scaleFor(double val) => w >= 600 ? val * 1.15 : val;

    final status = member.connectionStatus?.toLowerCase() ?? 'none';
    final isConnected = status == 'connected';

    final visibility = member.contactVisibility?.toLowerCase() ?? 'everyone';
    bool canShowContact = false;

    if (visibility == 'everyone') {
      canShowContact = true;
    } else if (visibility == 'connected_only' || visibility == 'connections') {
      canShowContact = isConnected;
    } else if (visibility == 'circle_only') {
      bool hasCommonCircle = false;
      try {
        final currentOwnProfile = ownProfile;
        if (currentOwnProfile != null) {
          final ownCircleIds = currentOwnProfile.joinedCircles.map((c) => c.id).toSet();
          final memberCircleIds = member.joinedCircles.map((c) => c.id).toSet();
          hasCommonCircle = ownCircleIds.intersection(memberCircleIds).isNotEmpty;
        } else {
          final profileState = context.read<ProfileBloc>().state;
          if (profileState is ProfileSuccess) {
            final ownProfileFallback = profileState.profile;
            final ownCircleIds = ownProfileFallback.joinedCircles.map((c) => c.id).toSet();
            final memberCircleIds = member.joinedCircles.map((c) => c.id).toSet();
            hasCommonCircle = ownCircleIds.intersection(memberCircleIds).isNotEmpty;
          }
        }
      } catch (_) {}
      canShowContact = hasCommonCircle;
    } else if (visibility == 'hidden') {
      canShowContact = false;
    }

    final showEmail = member.email != null && member.email!.trim().isNotEmpty;
    final showPhone = member.phone != null && member.phone!.trim().isNotEmpty;
    final locationLabel = _buildLocationLabel(isConnected);

    if (!showEmail && !showPhone && locationLabel == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: scaleFor(13), vertical: scaleFor(6)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Padding(
            padding: EdgeInsets.only(bottom: scaleFor(6), left: scaleFor(3)),
            child: Text(
              'CONTACT',
              style: TextStyle(
                fontSize: scaleFor(10.5),
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: Colors.grey.shade500,
              ),
            ),
          ),

          // Contact Card
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(scaleFor(12)),
              border: Border.all(color: AppColor.borderLight),
            ),
            child: Column(
              children: [
                // Email Row
                if (showEmail)
                  _buildContactRow(
                    icon: Icons.mail_outline_rounded,
                    label: 'Email',
                    value: canShowContact ? member.email! : _maskEmail(member.email!),
                    actionIcon: Icons.send_rounded,
                    actionTooltip: 'Send Email',
                    onAction: () => _launchUrl('mailto:${member.email}'),
                    isLocked: !canShowContact,
                    scaleFor: scaleFor,
                  ),

                // Phone Row
                if (showPhone)
                  _buildContactRow(
                    icon: Icons.call_outlined,
                    label: 'Phone',
                    value: canShowContact ? member.phone! : _maskPhone(member.phone!),
                    actionIcon: Icons.call,
                    actionTooltip: 'Call Phone',
                    onAction: () => _launchUrl('tel:${member.phone}'),
                    isLocked: !canShowContact,
                    scaleFor: scaleFor,
                  ),

                // Location Row
                if (locationLabel != null)
                  _buildContactRow(
                    icon: Icons.location_on_outlined,
                    label: 'Location',
                    value: locationLabel,
                    scaleFor: scaleFor,
                  ),

                // Locked Banner if not allowed
                if (!canShowContact)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(scaleFor(12)),
                    decoration: BoxDecoration(
                      color: AppColor.primaryUltraLight,
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(scaleFor(11)),
                        bottomRight: Radius.circular(scaleFor(11)),
                      ),
                      border: Border(
                        top: BorderSide(color: AppColor.primary.withValues(alpha: 0.1)),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: scaleFor(16),
                          color: AppColor.primary,
                        ),
                        SizedBox(width: scaleFor(10)),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: scaleFor(11.5),
                                color: AppColor.primary,
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                                fontFamily: 'Manrope',
                              ),
                              children: [
                                TextSpan(
                                  text: visibility == 'circle_only'
                                      ? 'Join a common circle to view contact details. '
                                      : visibility == 'hidden'
                                          ? 'Contact details are private. '
                                          : 'Connect to view full contact details. ',
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                TextSpan(
                                  text: visibility == 'circle_only'
                                      ? 'Become part of the same circles to see the email and phone.'
                                      : visibility == 'hidden'
                                          ? 'The user has hidden their contact information.'
                                          : 'Email & phone are shared once ${member.firstName ?? member.fullName} accepts.',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactRow({
    required IconData icon,
    required String label,
    required String value,
    IconData? actionIcon,
    String? actionTooltip,
    VoidCallback? onAction,
    bool isLocked = false,
    required double Function(double) scaleFor,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: scaleFor(13), vertical: scaleFor(12)),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200, width: 0.8),
        ),
      ),
      child: Row(
        children: [
          // Icon Left
          Container(
            width: scaleFor(36),
            height: scaleFor(36),
            decoration: BoxDecoration(
              color: AppColor.primaryUltraLight,
              borderRadius: BorderRadius.circular(scaleFor(10)),
            ),
            child: Icon(icon, size: scaleFor(19), color: AppColor.primary),
          ),
          SizedBox(width: scaleFor(12)),

          // Content Center
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    fontSize: scaleFor(10.5),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: Colors.grey.shade400,
                  ),
                ),
                SizedBox(height: scaleFor(2)),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: scaleFor(14),
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade900,
                    fontFamily: isLocked ? 'Courier' : 'Manrope',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Action Button / Lock Icon Right
          if (isLocked)
            Icon(Icons.lock, size: scaleFor(18), color: Colors.grey.shade300)
          else if (actionIcon != null && onAction != null)
            GestureDetector(
              onTap: onAction,
              child: Container(
                width: scaleFor(36),
                height: scaleFor(36),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(scaleFor(10)),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                alignment: Alignment.center,
                child: Icon(actionIcon, size: scaleFor(18), color: AppColor.primary),
              ),
            ),
        ],
      ),
    );
  }

  String _maskEmail(String email) {
    if (email.isEmpty) return '';
    final parts = email.split('@');
    if (parts.length != 2) return email;
    final name = parts[0];
    if (name.length <= 2) return '***@${parts[1]}';
    return '${name.substring(0, 2)}•••••@${parts[1]}';
  }

  String _maskPhone(String phone) {
    if (phone.isEmpty || phone.length < 4) return '';
    final firstTwo = phone.substring(0, 2);
    final lastTwo = phone.substring(phone.length - 2);
    return '$firstTwo•••••$lastTwo';
  }

  String? _buildLocationLabel(bool isConnected) {
    if (isConnected) {
      final parts = [member.city, member.state, member.country]
          .where((s) => s != null && s.trim().isNotEmpty)
          .map((s) => s!.trim())
          .toList();
      if (parts.isNotEmpty) return parts.join(', ');
      return member.location;
    } else {
      final parts = [member.state, member.country]
          .where((s) => s != null && s.trim().isNotEmpty)
          .map((s) => s!.trim())
          .toList();
      if (parts.isNotEmpty) return parts.join(', ');
      return member.location;
    }
  }

  Future<void> _launchUrl(String urlString) async {
    final uri = Uri.parse(urlString);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        await launchUrl(uri);
      }
    } catch (_) {
      // Catch exceptions silently if launching fails (e.g. no mail application or dialer available)
    }
  }
}
