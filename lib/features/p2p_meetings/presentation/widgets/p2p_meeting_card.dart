import 'package:unity/core/constants/api_endpoints.dart';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import '../../domain/entities/p2p_meeting.dart';

class P2PMeetingCard extends StatelessWidget {
  final P2PMeeting meeting;
  final int index;

  const P2PMeetingCard({super.key, required this.meeting, required this.index});

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (parts.isNotEmpty && parts[0].length >= 2) {
      return parts[0].substring(0, 2).toUpperCase();
    } else if (parts.isNotEmpty && parts[0].isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return '?';
  }

  @override
  Widget build(BuildContext context) {
    final avatar = meeting.peerAvatar ?? '';
    final isNetworkImage =
        avatar.isNotEmpty &&
        (avatar.startsWith('http://') || avatar.startsWith('https://'));

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 300 + (index * 50)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 15,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {},
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(    
                    children: [
                      GestureDetector(
                        onTap: () {
                          if (isNetworkImage && avatar.isNotEmpty) {
                            _showFullScreenImage(context, avatar);
                          }
                        },
                        child: CircleAvatar(
                          radius: AppAvatarSizes.large,
                          backgroundColor: AppColor.primaryUltraLight,
                          child: isNetworkImage
                              ? CircleAvatar(
                                  radius: AppAvatarSizes.medium,
                                  backgroundImage: NetworkImage(avatar),
                                )
                              : CircleAvatar(
                                  radius: AppAvatarSizes.medium,
                                  backgroundColor:
                                      AppColor.buttonbackgroundcolor,
                                  child: Text(
                                    _getInitials(meeting.displayName),
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: AppAvatarSizes.medium * 0.7,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Meeting with ${meeting.displayName}',
                              style: AppTypography.title.bold.withColor(
                                AppColor.textHeading,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.calendar_today,
                                  size: 14,
                                  color: AppColor.iconSecondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  meeting.formattedDate,
                                  style: AppTypography.bodyMedium.medium
                                      .withColor(AppColor.textSecondary),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Divider(color: AppColor.divider, height: 1),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 18,
                        color: AppColor.buttonbackgroundcolor,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          meeting.meetingPlace,
                          style: AppTypography.listTitle.withColor(
                            AppColor.textBody,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (meeting.remarks.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.comment_outlined,
                          size: 18,
                          color: AppColor.iconSecondary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            meeting.remarks,
                            style: AppTypography.body.withColor(
                              AppColor.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (meeting.media != null && meeting.media!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: meeting.media!.map((m) {
                        final mediaUrl =
                            m.url ??
                            '${ApiEndpoints.baseUrl}/files/${m.fileId}';
                        return GestureDetector(
                          onTap: () => _showFullScreenImage(context, mediaUrl),
                          child: Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                mediaUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                      color: Colors.grey.shade100,
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.broken_image,
                                        color: Colors.grey,
                                        size: 24,
                                      ),
                                    ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: SharedAppBar(backgroundColor: Colors.black, elevation: 0),
          body: SizedBox.expand(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Center(
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                            : null,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Colors.white,
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.broken_image_rounded,
                            size: 64,
                            color: Colors.white70,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Failed to load image',
                            style: AppTypography.body.withColor(Colors.white70),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
