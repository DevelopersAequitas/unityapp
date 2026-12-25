import 'package:flutter/material.dart';
import 'package:unity_app/features/profile/domain/entities/contact_visibility.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/widgets/app_snack_bar.dart';
import 'package:unity_app/features/profile/domain/entities/profile_entity.dart';

class PeerProfileBusinessCard extends StatelessWidget {
  final ProfileEntity profile;

  const PeerProfileBusinessCard({super.key, required this.profile});

  String? _getFormattedAddress() {
    if (!profile.connectedToViewer) {
      final region = [profile.businessState ?? profile.state,
        profile.businessCountry ?? profile.country]
          .whereType<String>().where((part) => part.trim().isNotEmpty).join(', ');
      return region.isEmpty ? null : region;
    }
    final street = (profile.businessAddress != null &&
            profile.businessAddress!.trim().isNotEmpty)
        ? profile.businessAddress!.trim()
        : (profile.address != null && profile.address!.trim().isNotEmpty)
            ? profile.address!.trim()
            : null;

    final city = (profile.businessCity != null &&
            profile.businessCity!.trim().isNotEmpty)
        ? profile.businessCity!.trim()
        : (profile.city?.name != null &&
                profile.city!.name.trim().isNotEmpty)
            ? profile.city!.name.trim()
            : null;

    final state = (profile.businessState != null &&
            profile.businessState!.trim().isNotEmpty)
        ? profile.businessState!.trim()
        : (profile.state != null && profile.state!.trim().isNotEmpty)
            ? profile.state!.trim()
            : null;

    final pincode = (profile.businessPincode != null &&
            profile.businessPincode!.trim().isNotEmpty)
        ? profile.businessPincode!.trim()
        : (profile.pincode != null && profile.pincode!.trim().isNotEmpty)
            ? profile.pincode!.trim()
            : null;

    final country = (profile.businessCountry != null &&
            profile.businessCountry!.trim().isNotEmpty)
        ? profile.businessCountry!.trim()
        : (profile.country != null && profile.country!.trim().isNotEmpty)
            ? profile.country!.trim()
            : null;

    final parts = <String>[];
    if (street != null) parts.add(street);
    if (city != null &&
        (street == null || !street.toLowerCase().contains(city.toLowerCase()))) {
      parts.add(city);
    }
    if (state != null &&
        (street == null ||
            !street.toLowerCase().contains(state.toLowerCase()))) {
      parts.add(state);
    }
    if (pincode != null && (street == null || !street.contains(pincode))) {
      parts.add(pincode);
    }
    if (country != null &&
        (street == null ||
            !street.toLowerCase().contains(country.toLowerCase()))) {
      parts.add(country);
    }

    if (parts.isEmpty) return null;
    return parts.join(', ');
  }

  String? _getWebsite() {
    final w = (profile.businessWebsite != null &&
            profile.businessWebsite!.trim().isNotEmpty)
        ? profile.businessWebsite!.trim()
        : (profile.socialLinks?.website != null &&
                profile.socialLinks!.website!.trim().isNotEmpty)
            ? profile.socialLinks!.website!.trim()
            : (profile.socialLinks?.otherWebsite != null &&
                    profile.socialLinks!.otherWebsite!.trim().isNotEmpty)
                ? profile.socialLinks!.otherWebsite!.trim()
                : null;
    return w;
  }

  Future<void> _launchWebsite(BuildContext context, String rawUrl) async {
    String finalUrl = rawUrl.trim();
    if (!finalUrl.startsWith('http://') && !finalUrl.startsWith('https://')) {
      finalUrl = 'https://$finalUrl';
    }
    final uri = Uri.tryParse(finalUrl);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        AppSnackBar.showError(context, 'Could not open website URL');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final company = (profile.companyName != null &&
            profile.companyName!.trim().isNotEmpty)
        ? profile.companyName!.trim()
        : null;
    final address = _getFormattedAddress();
    final website = _getWebsite();

    // If company, address and website are all missing, hide the card
    if (company == null && address == null && website == null) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColor.lightSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.business_center_rounded,
                size: 16,
                color: AppColor.primaryBlue,
              ),
              SizedBox(width: 6),
              Text(
                'Business Information',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColor.lightTextPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _BusinessInfoRow(
            icon: Icons.domain_outlined,
            title: 'Company',
            value: company ?? 'N/A',
          ),
          if (address != null && address.isNotEmpty) ...[
            const SizedBox(height: 8),
            _BusinessInfoRow(
              icon: Icons.location_on_outlined,
              title: 'Address',
              value: address,
              maxLines: 3,
            ),
          ],
          if (website != null && website.isNotEmpty) ...[
            const SizedBox(height: 8),
            _BusinessInfoRow(
              icon: Icons.language_rounded,
              title: 'Website',
              value: website,
              isLink: true,
              onTap: () => _launchWebsite(context, website),
            ),
          ],
        ],
      ),
    );
  }
}

class _BusinessInfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final int maxLines;
  final bool isLink;
  final VoidCallback? onTap;

  const _BusinessInfoRow({
    required this.icon,
    required this.title,
    required this.value,
    this.maxLines = 1,
    this.isLink = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final valueWidget = Text(
      value,
      textAlign: TextAlign.right,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: isLink ? AppColor.primaryBlue : AppColor.lightTextPrimary,
        decoration: isLink ? TextDecoration.underline : null,
        decorationColor: isLink ? AppColor.primaryBlue : null,
      ),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );

    return Row(
      crossAxisAlignment:
          maxLines > 1 ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 16, color: AppColor.lightTextSecondary),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: AppColor.lightTextSecondary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: isLink && onTap != null
              ? InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(4),
                  child: valueWidget,
                )
              : valueWidget,
        ),
      ],
    );
  }
}
