import 'package:flutter/material.dart';
import 'package:unity/features/requirements/domain/entities/requirement.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/constants/app_assets.dart';
import 'package:unity/core/constants/app_environment.dart';

class RequirementShareCard extends StatelessWidget {
  final Requirement requirement;

  const RequirementShareCard({
    super.key,
    required this.requirement,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 380,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
        border: Border.all(color: Colors.grey.withValues(alpha: 0.1), width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Header Section: Cover Placeholder + Subject (overlapping feel)
            _buildHeader(),

            // 2. Content Section
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Description
                  _buildSectionHeader('DESCRIPTION', Iconsax.document_text),
                  const SizedBox(height: 12),
                  Text(
                    requirement.description,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.textSecondary,
                      height: 1.5,
                      fontSize: 12,
                    ),
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.0),
                    child: Divider(height: 1, color: Color(0xFFF0F0F0)),
                  ),

                  // Info Grid (Category & Location)
                  _buildInfoGrid(),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.0),
                    child: Divider(height: 1, color: Color(0xFFF0F0F0)),
                  ),

                  // Owner Info
                  if (requirement.user != null) ...[
                    _buildSectionHeader('SUBMITTED BY', Iconsax.user),
                    const SizedBox(height: 12),
                    _buildUserRow(),
                    const SizedBox(height: 24),
                  ],

                  // Footer: Branding Only
                  _buildFooter(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Cover Placeholder
        Container(
          height: 100,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColor.primary.withValues(alpha: 0.1),
                AppColor.primary.withValues(alpha: 0.02),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Center(
            child: Icon(
              Iconsax.document_code,
              color: AppColor.primary.withValues(alpha: 0.2),
              size: 40,
            ),
          ),
        ),

        // Floating Title Bar
        Positioned(
          bottom: -40,
          left: 20,
          right: 20,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
              border: Border.all(color: AppColor.primary.withValues(alpha: 0.05)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        requirement.subject.toUpperCase(),
                        style: AppTypography.titleSmall.bold.copyWith(
                          color: AppColor.textHeading,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    _buildStatusBadge(),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Requirement ID: #${requirement.id.substring(0, min(8, requirement.id.length))}',
                  style: AppTypography.caption.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge() {
    final isOpen = requirement.status.toLowerCase() == 'open';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isOpen 
            ? AppColor.success.withValues(alpha: 0.1) 
            : Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        requirement.status.toUpperCase(),
        style: TextStyle(
          color: isOpen ? AppColor.success : Colors.grey,
          fontSize: 8,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColor.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: AppTypography.caption.copyWith(
            color: AppColor.textSecondary.withValues(alpha: 0.6),
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoGrid() {
    return Column(
      children: [
        if (requirement.category != null)
          _buildInfoItem(
            Iconsax.category,
            'Category',
            requirement.category!,
          ),
        if (requirement.category != null && requirement.cityName != null)
          const SizedBox(height: 12),
        if (requirement.cityName != null)
          _buildInfoItem(
            Iconsax.location,
            'Location',
            requirement.cityName!,
          ),
      ],
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColor.primary.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 16, color: AppColor.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  color: AppColor.textSecondary.withValues(alpha: 0.5),
                  fontSize: 7,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                value,
                style: AppTypography.bodySmall.bold.copyWith(
                  color: AppColor.textHeading,
                  fontSize: 11,
                  height: 1.2,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUserRow() {
    final user = requirement.user!;
    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: AppColor.primary.withValues(alpha: 0.1),
          backgroundImage: user.avatar != null && user.avatar!.startsWith('http')
              ? NetworkImage(user.avatar!)
              : null,
          child: user.avatar == null || !user.avatar!.startsWith('http')
              ? Text(
                  user.fullName[0].toUpperCase(),
                  style: TextStyle(color: AppColor.primary, fontWeight: FontWeight.bold, fontSize: 12),
                )
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.fullName,
                style: AppTypography.bodySmall.bold.copyWith(color: AppColor.textHeading),
              ),
              Text(
                AppEnvironment.product == Product.fampreneur
                    ? 'Member of Fempreneur'
                    : (AppEnvironment.product == Product.greenpreneur
                        ? 'Member of Greenpreneur'
                        : 'Peer of Peers Global'),
                style: AppTypography.caption.copyWith(fontSize: 10),
              ),
            ],
          ),
        ),
        Icon(Iconsax.verify, color: AppColor.primary, size: 16),
      ],
    );
  }

  Widget _buildFooter() {
    return Row(
      children: [
        // Branding
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppEnvironment.product == Product.fampreneur
                    ? 'Fempreneur'
                    : (AppEnvironment.product == Product.greenpreneur
                        ? 'Greenpreneur'
                        : 'Peers Global'),
                style: AppTypography.h3.copyWith(
                  color: AppColor.primary,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              Text(
                'Connect & Collaborate',
                style: AppTypography.caption.copyWith(
                  color: AppColor.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
        // Logo
        Opacity(
          opacity: 0.8,
           child: AppAssets.getDynamicLogo(
             height: 35,
           ),
        ),
      ],
    );
  }
  
  int min(int a, int b) => a < b ? a : b;
}
