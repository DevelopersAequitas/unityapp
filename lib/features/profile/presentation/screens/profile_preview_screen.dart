import 'dart:io';

import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:url_launcher/url_launcher.dart';

/// Compact “card” profile preview — cover, membership, avatar, work, contact.
class ProfilePreviewScreen extends StatelessWidget {
  final UserProfile profile;
  final String? phone;
  final String? email;
  /// Newly picked cover file (not yet uploaded).
  final File? localCoverFile;
  /// Default cover URL while user selected a preset before save.
  final String? pendingCoverUrl;

  const ProfilePreviewScreen({
    super.key,
    required this.profile,
    this.phone,
    this.email,
    this.localCoverFile,
    this.pendingCoverUrl,
  });

  static const Color _initialsNavy = Color(0xFF2E3A8C);
  static const Color _badgeOrange = Color(0xFFFF5722);
  static const Color _whatsappGreen = Color(0xFF25D366);
  static const Color _mutedGrey = Color(0xFF808080);
  static const Color _workIconGrey = Color(0xFFE8E8E8);
  static const Color _briefcaseGrey = Color(0xFF424242);
  static const Color _avatarBorder = Color(0xFFE0E0E0);

  @override
  Widget build(BuildContext context) {
    final fullName = _displayFullName();
    final initials = _initials();
    final location = _locationLine();
    final bio = _bioLine(fullName);
    final designation = (profile.designation ?? '').trim();
    final company = (profile.companyName ?? '').trim();
    final membershipLabel = _membershipStatusDisplay();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.w),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: AppColor.black,
                        size: 20,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Text(
                      'Profile',
                      style: AppTypography.headingLarge.copyWith(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColor.black,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 1.h),
              _coverBanner(context),
              Padding(
                padding: EdgeInsets.fromLTRB(4.w, 1.2.h, 4.w, 4.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _membershipBadge(context, membershipLabel),
                    SizedBox(height: 1.5.h),
                    _avatar(initials),
                    SizedBox(height: 1.5.h),
                    Text(
                      fullName.toUpperCase(),
                      textAlign: TextAlign.left,
                      style: AppTypography.headingMedium.copyWith(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColor.black,
                        letterSpacing: 0.5,
                      ),
                    ),
                    if (location.isNotEmpty) ...[
                      SizedBox(height: 0.8.h),
                      Text(
                        location,
                        textAlign: TextAlign.left,
                        style: AppTypography.bodyMedium.copyWith(
                          color: _mutedGrey,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                    SizedBox(height: 1.h),
                    Text(
                      bio,
                      textAlign: TextAlign.left,
                      style: AppTypography.bodyMedium.copyWith(
                        color: _mutedGrey.withValues(alpha: 0.95),
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      'Work Details',
                      style: AppTypography.titleSmall.bold.copyWith(
                        color: AppColor.black,
                        fontSize: 14.sp,
                      ),
                    ),
                    SizedBox(height: 1.5.h),
                    _workRow(designation, company),
                    SizedBox(height: 3.h),
                    Text(
                      'Contact',
                      style: AppTypography.titleSmall.bold.copyWith(
                        color: AppColor.black,
                        fontSize: 14.sp,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    _contactRow(context),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const double _coverTopRadius = 16;
  /// Wide banner (~16:5.5) so less vertical crop; matches edit-profile cover crop.
  static const double _coverAspect = 16 / 5.5;

  Widget _coverBanner(BuildContext context) {
    final clip = const BorderRadius.vertical(
      top: Radius.circular(_coverTopRadius),
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      child: ClipRRect(
        borderRadius: clip,
        clipBehavior: Clip.antiAlias,
        child: AspectRatio(
          aspectRatio: _coverAspect,
          child: _coverImageContent(context),
        ),
      ),
    );
  }

  /// Fills the clipped banner; top-aligned cover so headlines stay visible.
  Widget _coverImageContent(BuildContext context) {
    if (localCoverFile != null) {
      return Image.file(
        localCoverFile!,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        filterQuality: FilterQuality.medium,
      );
    }

    final pending = pendingCoverUrl?.trim() ?? '';
    if (pending.isNotEmpty && pending.startsWith('http')) {
      return Image.network(
        pending,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => _coverPlaceholderFill(),
      );
    }

    final cover = profile.coverPhotoId?.trim() ?? '';
    if (cover.isNotEmpty) {
      if (cover.startsWith('http')) {
        return Image.network(
          cover,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => _coverPlaceholderFill(),
        );
      }
      return Image.asset(
        cover,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => _coverPlaceholderFill(),
      );
    }

    return _coverPlaceholderFill();
  }

  Widget _coverPlaceholderFill() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFFE8E4F5),
            Color(0xFFFFF4DC),
          ],
        ),
      ),
    );
  }

  Widget _avatar(String initialsText) {
    final url = profile.avatar.trim();
    final hasPhoto = url.isNotEmpty && url.startsWith('http');

    return Container(
      width: 28.w,
      height: 28.w,
      constraints: const BoxConstraints(maxWidth: 120, maxHeight: 120),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _avatarBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: hasPhoto
          ? Image.network(url, fit: BoxFit.cover)
          : Center(
              child: Text(
                initialsText,
                style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w800,
                  color: _initialsNavy,
                  height: 1,
                ),
              ),
            ),
    );
  }

  Widget _membershipBadge(BuildContext context, String label) {
    final maxW = MediaQuery.sizeOf(context).width - 8.w;
    final textStyle = AppTypography.caption.copyWith(
      color: Colors.white,
      fontWeight: FontWeight.w700,
      fontSize: 11.sp,
      height: 1.25,
    );

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _badgeOrange,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.75.h),
            child: Text.rich(
              TextSpan(
                style: textStyle,
                children: [
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Icon(
                      Icons.badge_outlined,
                      color: Colors.white,
                      size: 16.sp,
                    ),
                  ),
                  const TextSpan(text: ' '),
                  TextSpan(text: label),
                ],
              ),
              maxLines: 4,
              softWrap: true,
              overflow: TextOverflow.clip,
            ),
          ),
        ),
      ),
    );
  }

  Widget _workRow(String designation, String company) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 1.2.h, horizontal: 1.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _workIconGrey,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(Icons.work_rounded, color: _briefcaseGrey, size: 26),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  designation.isEmpty ? '—' : designation.toUpperCase(),
                  style: AppTypography.caption.copyWith(
                    color: _mutedGrey,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.6,
                  ),
                ),
                SizedBox(height: 0.4.h),
                Text(
                  company.isEmpty ? '—' : company.toUpperCase(),
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColor.black,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: Color(0xFFF0F0F0),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.arrow_forward_ios_rounded,
              size: 13,
              color: AppColor.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _contactRow(BuildContext context) {
    final p = _digitsOnly(phone);
    final em = (email ?? '').trim();

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _contactOrb(
          color: _initialsNavy,
          icon: Icons.phone_rounded,
          onTap: p.isEmpty ? () => _toast(context, 'No phone on profile') : () => _launchUri(Uri.parse('tel:$p')),
        ),
        _contactOrb(
          color: _whatsappGreen,
          icon: Icons.chat_rounded,
          onTap: p.isEmpty ? () => _toast(context, 'No phone for WhatsApp') : () => _launchUri(Uri.parse('https://wa.me/$p')),
        ),
        _contactOrb(
          color: _initialsNavy,
          icon: Icons.mail_rounded,
          onTap: em.isEmpty ? () => _toast(context, 'No email on profile') : () => _launchUri(Uri.parse('mailto:$em')),
        ),
      ],
    );
  }

  Widget _contactOrb({
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(40),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.35),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: Colors.white, size: 26),
        ),
      ),
    );
  }

  String _displayFullName() {
    final fn = (profile.firstName ?? '').trim();
    final ln = (profile.lastName ?? '').trim();
    if (fn.isNotEmpty || ln.isNotEmpty) {
      return '$fn $ln'.trim();
    }
    return profile.fullName.trim().isEmpty ? '—' : profile.fullName.trim();
  }

  String _initials() {
    final fn = (profile.firstName ?? '').trim();
    final ln = (profile.lastName ?? '').trim();
    if (fn.isNotEmpty && ln.isNotEmpty) {
      return '${fn[0]}${ln[0]}'.toUpperCase();
    }
    final full = profile.fullName.trim();
    if (full.length >= 2) {
      final parts = full.split(RegExp(r'\s+'));
      if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
        return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      }
      return full.substring(0, 2).toUpperCase();
    }
    if (full.length == 1) return full.toUpperCase();
    return '—';
  }

  String _locationLine() {
    final parts = [
      (profile.city ?? '').trim(),
      (profile.state ?? '').trim(),
      (profile.country ?? '').trim(),
    ].where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty && (profile.location ?? '').trim().isNotEmpty) {
      return profile.location!.trim();
    }
    return parts.join(', ');
  }

  String _bioLine(String name) {
    final about = (profile.about ?? '').trim();
    if (about.isNotEmpty) return about;
    if (name != '—') return 'Hello, I am $name.';
    return 'Hello, I am…';
  }

  /// Displays API `membership_status` (underscores → spaces; no Visitor/Member relabel).
  String _membershipStatusDisplay() {
    final raw = (profile.membershipStatus ?? '').trim();
    if (raw.isEmpty) return '—';
    return raw.replaceAll('_', ' ');
  }

  String _digitsOnly(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    return raw.replaceAll(RegExp(r'[^\d]'), '');
  }

  Future<void> _launchUri(Uri uri) async {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {}
  }

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}
