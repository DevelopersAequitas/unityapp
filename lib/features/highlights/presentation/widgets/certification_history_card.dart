import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/features/highlights/presentation/widgets/certificate_viewer_dialog.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/media_url_utils.dart';

class CertificationHistoryCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final String defaultType;

  const CertificationHistoryCard({
    super.key,
    required this.item,
    this.defaultType = 'entrepreneur',
  });

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    try {
      final dt = DateTime.parse(iso);
      return DateFormat('MMM d, y • h:mm a').format(dt);
    } catch (_) {
      return iso;
    }
  }

  String? _extractCertificateUrl(dynamic data) {
    if (data == null) return null;
    if (data is Map) {
      const directKeys = [
        'certificate_url',
        'certificate_path',
        'certificate_file',
        'pdf_url',
        'certificate',
      ];
      for (final key in directKeys) {
        final value = data[key];
        if (value != null && value.toString().trim().isNotEmpty) {
          return _normalizeUrl(value.toString());
        }
      }
    } else if (data is String && data.trim().isNotEmpty) {
      return _normalizeUrl(data);
    }
    return null;
  }

  String _normalizeUrl(String url) {
    var raw = url.trim();
    if (raw.isEmpty) return '';
    if (raw.startsWith('http://')) {
      raw = raw.replaceFirst('http://', 'https://');
    }
    if (raw.startsWith('https://')) return raw;
    final isLocal = raw.startsWith('file://') ||
        raw.startsWith('/data/') ||
        raw.startsWith('/var/') ||
        raw.startsWith('/private/') ||
        raw.startsWith('/storage/emulated/') ||
        raw.startsWith('/storage/self/');
    if (isLocal) return raw;
    final baseUrl = MediaUrlUtils.baseUrl;
    return raw.startsWith('/') ? '$baseUrl$raw' : '$baseUrl/$raw';
  }

  Future<void> _shareCertificate(
    BuildContext context,
    String certUrl,
    String title,
    String? certNo,
  ) async {
    try {
      final certNoText =
          certNo != null && certNo.isNotEmpty ? '\nCertificate No: $certNo' : '';
      final shareText =
          'Check out my official $title from Peers Global!$certNoText\n$certUrl';

      final file = await DefaultCacheManager().getSingleFile(certUrl);
      await SharePlus.instance.share(
        ShareParams(
          text: shareText,
          subject: title,
          files: [XFile(file.path)],
        ),
      );
    } catch (e) {
      try {
        final certNoText =
            certNo != null && certNo.isNotEmpty ? '\nCertificate No: $certNo' : '';
        await SharePlus.instance.share(
          ShareParams(
            text:
                'Check out my official $title from Peers Global!$certNoText\n$certUrl',
            subject: title,
          ),
        );
      } catch (err) {
        if (context.mounted) {
          AppSnackBar.showError(context, 'Failed to share certificate: $err');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final type =
        (item['certification_type'] ?? defaultType).toString().toLowerCase();
    final isEntrepreneur = type == 'entrepreneur';
    final typeTitle = isEntrepreneur
        ? 'Entrepreneur Certificate'
        : 'Leadership Certificate';

    final fullName = item['full_name']?.toString() ?? '—';
    final email = item['email']?.toString() ?? '—';
    final certNo = item['certificate_number']?.toString();
    final rawStatus = (item['status'] ?? 'new').toString().toLowerCase();
    final certUrl = _extractCertificateUrl(item);
    final isApproved = rawStatus == 'approved' ||
        rawStatus == 'passed' ||
        rawStatus == 'completed' ||
        rawStatus == 'active' ||
        (certUrl != null && certUrl.isNotEmpty);

    final score = item['total_score']?.toString();
    final percentage = item['percentage']?.toString();
    final dateStr = _formatDate(item['created_at']?.toString());
    final approvedDateStr = _formatDate(item['approved_at']?.toString());

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      color: AppColor.cardBackground,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColor.borderLight, width: 1),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: isApproved,
          iconColor: AppColor.primary,
          collapsedIconColor: AppColor.textSecondary,
          title: Row(
            children: [
              Expanded(
                child: Text(
                  typeTitle,
                  style: AppTypography.body.semiBold
                      .withColor(AppColor.textHeading),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              _buildStatusBadge(rawStatus, isApproved),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      size: 13,
                      color: AppColor.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      fullName,
                      style: AppTypography.captionSmall.medium
                          .withColor(AppColor.textPrimary),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 13,
                      color: AppColor.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      dateStr,
                      style: AppTypography.captionSmall
                          .withColor(AppColor.textSecondary),
                    ),
                  ],
                ),
                if (certNo != null && certNo.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4AF37).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: const Color(0xFFD4AF37).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      certNo,
                      style: AppTypography.captionSmall.semiBold
                          .withColor(const Color(0xFFB8860B)),
                    ),
                  ),
              ],
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Divider(height: 16),
                  if (score != null || percentage != null) ...[
                    Row(
                      children: [
                        if (score != null)
                          _scoreBadge('Score', '$score / 100', AppColor.primary),
                        if (score != null && percentage != null)
                          const SizedBox(width: 10),
                        if (percentage != null)
                          _scoreBadge(
                            'Accuracy',
                            '$percentage%',
                            const Color(0xFF1B7A45),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  _infoRow('Applicant', fullName),
                  if (email != '—') _infoRow('Email', email),
                  if (certNo != null && certNo.isNotEmpty)
                    _infoRow('Certificate No', certNo),
                  if (approvedDateStr != '—' && isApproved)
                    _infoRow('Approved On', approvedDateStr),
                  const SizedBox(height: 14),
                  if (isApproved && certUrl != null && certUrl.isNotEmpty)
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              CertificateViewerDialog.show(
                                context,
                                certificateUrl: certUrl,
                                certificateNumber: certNo,
                                title: typeTitle,
                                subtitle: 'Awarded to $fullName',
                              );
                            },
                            icon: const Icon(
                              Icons.workspace_premium_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            label: Text(
                              'View Certificate',
                              style: AppTypography.caption.semiBold
                                  .withColor(Colors.white),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFD4AF37),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              elevation: 0,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: OutlinedButton.icon(
                            onPressed: () => _shareCertificate(
                              context,
                              certUrl,
                              typeTitle,
                              certNo,
                            ),
                            icon: Icon(
                              Icons.share_rounded,
                              size: 16,
                              color: AppColor.primary,
                            ),
                            label: Text(
                              'Share',
                              style: AppTypography.caption.semiBold
                                  .withColor(AppColor.primary),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColor.primary,
                              side: BorderSide(color: AppColor.primary),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  else if (!isApproved && !rawStatus.contains('reject'))
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColor.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColor.primary.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: AppColor.primary,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Certificate application is under review by the administrator.',
                              style: AppTypography.caption.medium
                                  .withColor(AppColor.textPrimary),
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
      ),
    );
  }

  Widget _buildStatusBadge(String status, bool isApproved) {
    Color badgeColor;
    String label;
    if (isApproved) {
      badgeColor = const Color(0xFF1B7A45);
      label = 'Approved';
    } else if (status.contains('reject')) {
      badgeColor = AppColor.error;
      label = 'Rejected';
    } else if (status.contains('review')) {
      badgeColor = const Color(0xFF1565C0);
      label = 'Under Review';
    } else {
      badgeColor = const Color(0xFFE65100);
      label = 'Pending';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: badgeColor.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: AppTypography.captionSmall.semiBold.withColor(badgeColor),
      ),
    );
  }

  Widget _scoreBadge(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: AppTypography.caption.semiBold.withColor(color),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTypography.captionSmall
                  .withColor(AppColor.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 95,
            child: Text(
              label,
              style: AppTypography.caption.withColor(AppColor.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.caption.medium
                  .withColor(AppColor.textHeading),
            ),
          ),
        ],
      ),
    );
  }
}
