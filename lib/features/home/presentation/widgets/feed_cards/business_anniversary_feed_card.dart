import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/home/presentation/widgets/feed_cards/theme/timeline_card_theme.dart';

/// Wave 2 - Widget 09: Business Anniversary (`L8 Celebration`)
/// Celebrates a peer's company founding milestone with an Ivory & Gold foil design,
/// anniversary seal, 1-tap congratulation counter, and profile connection actions.
class BusinessAnniversaryFeedCard extends StatefulWidget {
  final String peerId;
  final String peerName;
  final String? peerPhotoUrl;
  final String companyName;
  final int yearsCompleted;
  final int foundedYear;
  final String city;
  final String category;
  final String milestoneQuote;
  final int initialCongratsCount;
  final VoidCallback? onCongratulate;

  const BusinessAnniversaryFeedCard({
    super.key,
    required this.peerId,
    required this.peerName,
    this.peerPhotoUrl,
    required this.companyName,
    this.yearsCompleted = 3,
    this.foundedYear = 2023,
    this.city = '',
    this.category = 'Business Enterprise',
    this.milestoneQuote =
        'Celebrating business growth and peer collaboration milestones in PeersGlobal Unity.',
    this.initialCongratsCount = 0,
    this.onCongratulate,
  });

  @override
  State<BusinessAnniversaryFeedCard> createState() =>
      _BusinessAnniversaryFeedCardState();
}

class _BusinessAnniversaryFeedCardState
    extends State<BusinessAnniversaryFeedCard> {
  late int _congratsCount;
  bool _hasCongratulated = false;

  @override
  void initState() {
    super.initState();
    _congratsCount = widget.initialCongratsCount;
  }

  void _handleCongratulate() {
    if (_hasCongratulated) return;
    setState(() {
      _hasCongratulated = true;
      _congratsCount += 1;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '🎉 Congratulations sent to ${widget.peerName} for ${widget.companyName}!',
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: TimelineCardTheme.navy,
      ),
    );

    if (widget.onCongratulate != null) {
      widget.onCongratulate!();
    }
  }

  void _shareAnniversary() {
    final text =
        'Celebrating ${widget.yearsCompleted} Years of ${widget.companyName}!\n'
        'Hearty congratulations to ${widget.peerName} on their milestone business anniversary on PeersGlobal Unity.';
    SharePlus.instance.share(ShareParams(text: text));
  }

  void _openChat(BuildContext context) {
    if (widget.peerId.isNotEmpty) {
      Navigator.pushNamed(
        context,
        AppRoutes.directChat,
        arguments: {
          'peerId': widget.peerId,
          'peerName': widget.peerName,
          'initial_message':
              'Congratulations on ${widget.yearsCompleted} incredible years of ${widget.companyName}, ${widget.peerName}! Wishing you continued growth on PeersGlobal.',
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.peerId.isEmpty || widget.companyName.isEmpty) {
      return const SizedBox.shrink();
    }
    final resolvedPhoto = widget.peerPhotoUrl != null
        ? MediaUrlUtils.resolve(widget.peerPhotoUrl!)
        : null;

    return Container(
      margin: TimelineCardTheme.cardMargin,
      decoration: BoxDecoration(
        color: const Color(0xFFFDFAF3), // Ivory celebration background
        borderRadius: BorderRadius.circular(TimelineCardTheme.cardRadius),
        border: Border.all(color: TimelineCardTheme.gold, width: 1.5),
        boxShadow: TimelineCardTheme.standardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Subtle Gold Foil Top Line
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 4,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFFDFB76C),
                    TimelineCardTheme.gold,
                    Color(0xFFF7E1A0),
                    TimelineCardTheme.gold,
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              children: [
                // Founder Avatar with Gold Ring
                Container(
                  padding: const EdgeInsets.all(3.5),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFFE4B24C),
                        Color(0xFFF7E1A0),
                        Color(0xFFC8932A),
                      ],
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 32,
                    backgroundColor: Colors.white,
                    backgroundImage: resolvedPhoto != null
                        ? CachedNetworkImageProvider(resolvedPhoto)
                        : null,
                    child: resolvedPhoto == null
                        ? Text(
                            widget.peerName.isNotEmpty
                                ? widget.peerName[0].toUpperCase()
                                : 'P',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: TimelineCardTheme.navy,
                            ),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),

                // Company Name & Milestone Title
                Text(
                  widget.companyName,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: TimelineCardTheme.navy,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  'Founded in ${widget.foundedYear} by ${widget.peerName} · ${widget.city}',
                  style: TimelineCardTheme.captionStyle.copyWith(
                    fontSize: 12.5,
                    color: TimelineCardTheme.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 2),
                Text(
                  widget.category,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: TimelineCardTheme.actionBlue,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),

                // Milestone Pull-quote
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: TimelineCardTheme.gold.withOpacity(0.4),
                    ),
                  ),
                  child: Text(
                    '"${widget.milestoneQuote}"',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      fontStyle: FontStyle.italic,
                      color: TimelineCardTheme.navy,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 16),

                // 1-Tap Congratulate Button
                SizedBox(
                  width: double.infinity,
                  height: TimelineCardTheme.buttonHeight,
                  child: ElevatedButton.icon(
                    onPressed: _handleCongratulate,
                    icon: Icon(
                      _hasCongratulated
                          ? Icons.celebration
                          : Icons.celebration_outlined,
                      size: 20,
                      color: Colors.white,
                    ),
                    label: Text(
                      _hasCongratulated
                          ? 'Congratulated! (🎉 $_congratsCount)'
                          : 'Congratulate ${widget.peerName.split(' ').first} (🎉 $_congratsCount)',
                      style: TimelineCardTheme.buttonText,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TimelineCardTheme.navy,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          TimelineCardTheme.buttonRadius,
                        ),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Secondary CTA: Chat / Send Card
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: () => _openChat(context),
                    icon: const Icon(
                      Icons.send_rounded,
                      size: 16,
                      color: TimelineCardTheme.actionBlue,
                    ),
                    label: const Text(
                      'Send Wishes & Connect',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: TimelineCardTheme.actionBlue,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
