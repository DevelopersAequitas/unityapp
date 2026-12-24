import 'package:unity_app/core/widgets/activity_type_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/highlights/domain/utils/gratitude_script_filter_helper.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../chat/presentation/widgets/peer_profile_preview_sheet.dart';
import '../../../peers/domain/entities/peer_entity.dart';
import '../../../peers/presentation/bloc/peers_bloc.dart';
import '../../domain/entities/last_month_activity_entity.dart';

class ActivityBreakdownCard extends StatelessWidget {
  final LastMonthActivityEntity activity;

  const ActivityBreakdownCard({super.key, required this.activity});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final allPeers = context.watch<PeersBloc>().state.allPeers;

    PeerEntity? findMatchedPeer(String name) {
      final clean = name.trim().toLowerCase();
      if (clean.isEmpty || allPeers.isEmpty) return null;
      for (final p in allPeers) {
        if (p.displayName.trim().toLowerCase() == clean) return p;
      }
      for (final p in allPeers) {
        final full = '${p.firstName ?? ''} ${p.lastName ?? ''}'
            .trim()
            .toLowerCase();
        if (full.isNotEmpty && full == clean) return p;
      }
      for (final p in allPeers) {
        final pName = p.displayName.trim().toLowerCase();
        if (pName.isNotEmpty &&
            (pName.contains(clean) || clean.contains(pName))) {
          return p;
        }
      }
      return null;
    }

    final dealsRecAmt = (activity.dealsReceivedAmount ?? 0.0) > 0
        ? LastMonthActivityEntity.formatCurrency(
            activity.dealsReceivedAmount ?? 0.0,
          )
        : null;
    final dealsGivAmt = (activity.dealsGivenAmount ?? 0.0) > 0
        ? LastMonthActivityEntity.formatCurrency(
            activity.dealsGivenAmount ?? 0.0,
          )
        : null;

    final sections = [
      if (activity.p2pMeetings > 0 || activity.p2pDisplayText.isNotEmpty)
        {
          'key': 'p2p_meetings',
          'title': 'P2P Meetings',
          'unit': 'P2P',
          'pluralUnit': 'P2P',
          'count': activity.p2pMeetings,
          'rawText': activity.p2pDisplayText,
          'icon': 'p2p_meeting',
          'color': AppColor.primaryBlue,
          'amountBadge': null,
        },
      if (activity.dealsReceived > 0 ||
          activity.dealsReceivedDisplayText.isNotEmpty)
        {
          'key': 'business_deals_received',
          'title': 'Deals Received',
          'unit': 'Deal',
          'pluralUnit': 'Deals',
          'count': activity.dealsReceived,
          'rawText': activity.dealsReceivedDisplayText,
          'icon': 'business_deal',
          'color': AppColor.success,
          'amountBadge': dealsRecAmt,
        },
      if (activity.dealsGiven > 0 || activity.dealsGivenDisplayText.isNotEmpty)
        {
          'key': 'business_deals_given',
          'title': 'Deals Given',
          'unit': 'Deal',
          'pluralUnit': 'Deals',
          'count': activity.dealsGiven,
          'rawText': activity.dealsGivenDisplayText,
          'icon': 'business_deal',
          'color': const Color(0xFFF59E0B),
          'amountBadge': dealsGivAmt,
        },
      if (activity.referralsGiven > 0 ||
          activity.referralsGivenDisplayText.isNotEmpty)
        {
          'key': 'referrals_given',
          'title': 'Referrals Given',
          'unit': 'Referral',
          'pluralUnit': 'Referrals',
          'count': activity.referralsGiven,
          'rawText': activity.referralsGivenDisplayText,
          'icon': 'referral',
          'color': const Color(0xFF8B5CF6),
          'amountBadge': null,
        },
      if (activity.testimonials > 0 ||
          activity.testimonialsDisplayText.isNotEmpty)
        {
          'key': 'testimonials_given',
          'title': 'Testimonials Given',
          'unit': 'Testimonial',
          'pluralUnit': 'Testimonials',
          'count': activity.testimonials,
          'rawText': activity.testimonialsDisplayText,
          'icon': 'testimonial',
          'color': const Color(0xFFEC4899),
          'amountBadge': null,
        },
    ];

    if (sections.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : AppColor.lightSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.insights_rounded,
                size: 16,
                color: AppColor.primaryBlue,
              ),
              const SizedBox(width: 6),
              Text(
                'Recent Activity Details',
                style: AppTypography.titleSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: isDark
                      ? AppColor.darkTextPrimary
                      : AppColor.lightTextPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...sections.map((sec) {
            final key = sec['key'] as String;
            final color = sec['color'] as Color;
            final title = sec['title'] as String;
            final unit = sec['unit'] as String;
            final pluralUnit = sec['pluralUnit'] as String;
            final count = sec['count'] as int;
            final rawText = (sec['rawText'] ?? '') as String;
            final amountBadge = sec['amountBadge'] as String?;

            var rawPeerItems =
                (activity.activityPeers ?? const {})[key] ?? const [];
            if (rawPeerItems.isEmpty && rawText.isNotEmpty) {
              rawPeerItems = LastMonthActivityEntity.extractPeerFrequencies(
                rawText,
                authorName: activity.userName,
              );
            }

            final Map<String, PeerActivityItem> aggregatedMap = {};
            for (final p in rawPeerItems) {
              var cleanName = p.peerName
                  .trim()
                  .replaceFirst(RegExp(r'^[•\-\*]\s*'), '')
                  .replaceAll(
                    RegExp(
                      r'^(with\s+|to\s+|from\s+|and\s+)',
                      caseSensitive: false,
                    ),
                    '',
                  )
                  .replaceAll(RegExp(r'[,;•\n\r]+$'), '')
                  .trim();
              if (cleanName.isEmpty) continue;
              if (GratitudeScriptFilterHelper.isPlaceholderItem(cleanName)) {
                continue;
              }

              final matched = findMatchedPeer(cleanName);
              final aggKey = (matched != null && matched.id.trim().isNotEmpty)
                  ? 'peer_${matched.id.trim().toLowerCase()}'
                  : cleanName.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

              if (aggregatedMap.containsKey(aggKey)) {
                final existing = aggregatedMap[aggKey]!;
                aggregatedMap[aggKey] = existing.copyWith(
                  count: existing.count + p.count,
                  amount: existing.amount + p.amount,
                  peerId: existing.peerId.isNotEmpty
                      ? existing.peerId
                      : (p.peerId.isNotEmpty ? p.peerId : (matched?.id ?? '')),
                  photoUrl: existing.photoUrl.isNotEmpty
                      ? existing.photoUrl
                      : (p.photoUrl.isNotEmpty
                            ? p.photoUrl
                            : (matched?.profilePhotoUrl ?? '')),
                  company: existing.company.isNotEmpty
                      ? existing.company
                      : (p.company.isNotEmpty
                            ? p.company
                            : (matched?.companyName ?? '')),
                  designation: existing.designation.isNotEmpty
                      ? existing.designation
                      : (p.designation.isNotEmpty
                            ? p.designation
                            : (matched?.designation ?? '')),
                  city: existing.city.isNotEmpty
                      ? existing.city
                      : (p.city.isNotEmpty ? p.city : (matched?.city ?? '')),
                  category: existing.category.isNotEmpty
                      ? existing.category
                      : (p.category.isNotEmpty
                            ? p.category
                            : (matched?.category ?? '')),
                );
              } else {
                aggregatedMap[aggKey] = p.copyWith(
                  peerName: cleanName,
                  peerId: p.peerId.isNotEmpty ? p.peerId : (matched?.id ?? ''),
                  photoUrl: p.photoUrl.isNotEmpty
                      ? p.photoUrl
                      : (matched?.profilePhotoUrl ?? ''),
                  company: p.company.isNotEmpty
                      ? p.company
                      : (matched?.companyName ?? ''),
                  designation: p.designation.isNotEmpty
                      ? p.designation
                      : (matched?.designation ?? ''),
                  city: p.city.isNotEmpty ? p.city : (matched?.city ?? ''),
                  category: p.category.isNotEmpty
                      ? p.category
                      : (matched?.category ?? ''),
                );
              }
            }
            final peerItems = aggregatedMap.values.toList();

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColor.darkSurfaceSubtle
                      : AppColor.lightSurfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ActivityTypeIcon(sec['icon'] as String),
                        const SizedBox(width: 6),
                        Text(
                          title,
                          style: AppTypography.labelSmall.copyWith(
                            color: color,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                        if (count > 0) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '$count',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: color,
                              ),
                            ),
                          ),
                        ],
                        const Spacer(),
                        if (amountBadge != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              amountBadge,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: color,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (peerItems.isNotEmpty)
                      ...peerItems.map((peerItem) {
                        final matched = findMatchedPeer(peerItem.peerName);
                        final effectivePeerId = peerItem.peerId.isNotEmpty
                            ? peerItem.peerId
                            : (matched?.id ?? '');
                        final effectivePhoto = peerItem.photoUrl.isNotEmpty
                            ? peerItem.photoUrl
                            : (matched?.profilePhotoUrl ?? '');
                        final effectiveCompany = peerItem.company.isNotEmpty
                            ? peerItem.company
                            : (matched?.companyName ?? '');
                        final effectiveDesignation =
                            peerItem.designation.isNotEmpty
                            ? peerItem.designation
                            : (matched?.designation ?? '');
                        final effectiveCity = peerItem.city.trim().isNotEmpty
                            ? peerItem.city.trim()
                            : (matched?.city?.trim() ?? '');
                        final effectiveCategory =
                            peerItem.category.trim().isNotEmpty
                            ? peerItem.category.trim()
                            : (matched?.category?.trim() ?? '');

                        final subInfo = [
                          if (effectiveDesignation.isNotEmpty)
                            effectiveDesignation,
                          if (effectiveCompany.isNotEmpty) effectiveCompany,
                        ].join(' • ');

                        final frequencyLabel =
                            '${peerItem.count} ${peerItem.count == 1 ? unit : pluralUnit}';
                        final itemAmt = peerItem.amount > 0
                            ? LastMonthActivityEntity.formatCurrency(
                                peerItem.amount,
                              )
                            : '';

                        return Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              PeerProfilePreviewSheet.show(
                                context,
                                peerId: effectivePeerId,
                                displayName: peerItem.peerName,
                                photoUrl: effectivePhoto.isNotEmpty
                                    ? effectivePhoto
                                    : null,
                                designation: effectiveDesignation.isNotEmpty
                                    ? effectiveDesignation
                                    : null,
                                companyName: effectiveCompany.isNotEmpty
                                    ? effectiveCompany
                                    : null,
                                city: effectiveCity.isNotEmpty
                                    ? effectiveCity
                                    : null,
                                category: effectiveCategory.isNotEmpty
                                    ? effectiveCategory
                                    : null,
                              );
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              margin: const EdgeInsets.only(bottom: 6),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColor.darkCard
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isDark
                                      ? AppColor.darkBorder
                                      : AppColor.lightBorder,
                                  width: 0.7,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  AppAvatar(
                                    imageUrl: effectivePhoto,
                                    name: peerItem.peerName,
                                    size: 38,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          peerItem.peerName,
                                          style: AppTypography.titleSmall
                                              .copyWith(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13,
                                                color: isDark
                                                    ? AppColor.darkTextPrimary
                                                    : AppColor.lightTextPrimary,
                                              ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (subInfo.isNotEmpty) ...[
                                          const SizedBox(height: 1.5),
                                          Text(
                                            subInfo,
                                            style: AppTypography.bodySmall
                                                .copyWith(
                                                  fontSize: 10.5,
                                                  color: isDark
                                                      ? AppColor
                                                            .darkTextSecondary
                                                      : AppColor
                                                            .lightTextSecondary,
                                                  fontWeight: FontWeight.w400,
                                                ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                        if (effectiveCity.isNotEmpty ||
                                            effectiveCategory.isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 2,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              if (effectiveCity.isNotEmpty)
                                                Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons
                                                          .location_on_outlined,
                                                      size: 11,
                                                      color: isDark
                                                          ? AppColor
                                                                .darkTextSecondary
                                                          : AppColor
                                                                .lightTextSecondary,
                                                    ),
                                                    const SizedBox(width: 1.5),
                                                    Text(
                                                      effectiveCity,
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w400,
                                                        color: isDark
                                                            ? AppColor
                                                                  .darkTextSecondary
                                                            : AppColor
                                                                  .lightTextSecondary,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ],
                                                ),
                                              if (effectiveCategory.isNotEmpty)
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 5,
                                                        vertical: 1,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: color.withValues(
                                                      alpha: 0.08,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          4,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    effectiveCategory,
                                                    style: TextStyle(
                                                      fontSize: 9.5,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color: color,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: Text(
                                          frequencyLabel,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: color,
                                          ),
                                        ),
                                      ),
                                      if (itemAmt.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          itemAmt,
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w600,
                                            color: color,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 16,
                                    color: isDark
                                        ? AppColor.darkTextSecondary
                                        : AppColor.lightTextSecondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      })
                    else if (rawText.isNotEmpty &&
                        rawText.toLowerCase() != 'no' &&
                        !rawText.toLowerCase().startsWith('no '))
                      Text(
                        rawText,
                        style: AppTypography.bodySmall.copyWith(
                          color: isDark
                              ? AppColor.darkTextSecondary
                              : AppColor.lightTextSecondary,
                          fontSize: 10.5,
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
