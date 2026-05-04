import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:unity/features/welcome_creative/presentation/screens/welcome_creative_template_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// WelcomeCreativeDialog — A compact, celebration-style popup that
/// greets a user after upgrading from Free Peer to a paid tier.
///
/// Keeps the dialog intentionally small: welcome text, name, tier
/// badge, and a "View" CTA — nothing more.
///
/// Usage:
///   WelcomeCreativeDialog.show(context, memberName: '...', tier: '...');
class WelcomeCreativeDialog extends StatefulWidget {
  final String memberName;
  final String membershipTier;
  final String? designation;
  final String? companyName;
  final String? avatarUrl;

  const WelcomeCreativeDialog({
    super.key,
    required this.memberName,
    required this.membershipTier,
    this.designation,
    this.companyName,
    this.avatarUrl,
  });

  /// Convenience method to show the dialog from anywhere.
  static Future<void> show(
    BuildContext context, {
    required String memberName,
    String membershipTier = 'Unity Peer',
    String? designation,
    String? companyName,
    String? avatarUrl,
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Welcome Creative',
      barrierColor: Colors.black.withValues(alpha: 0.55),
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (ctx, anim1, anim2) {
        return WelcomeCreativeDialog(
          memberName: memberName,
          membershipTier: membershipTier,
          designation: designation,
          companyName: companyName,
          avatarUrl: avatarUrl,
        );
      },
      transitionBuilder: (ctx, anim1, anim2, child) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: anim1, curve: Curves.easeOutBack),
          child: FadeTransition(opacity: anim1, child: child),
        );
      },
    );
  }

  @override
  State<WelcomeCreativeDialog> createState() => _WelcomeCreativeDialogState();
}

class _WelcomeCreativeDialogState extends State<WelcomeCreativeDialog> {
  late ConfettiController _confettiController;

  bool get _isChartered =>
      widget.membershipTier.toLowerCase().contains('chartered');

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 2),
    );
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _confettiController.play();
    });
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // ── Compact dialog ──────────────────────────────
        Center(
          child: Container(
            width: 78.w,
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: _isChartered
                    ? const [Color(0xFF1A1A2E), Color(0xFF0F3460)]
                    : const [Color(0xFF0D3157), Color(0xFF0047AB)],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColor.primary.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Emoji
                  Text(
                    _isChartered ? '🏆' : '🎉',
                    style: TextStyle(fontSize: 16.sp),
                  ),
                  const SizedBox(height: 10),
                  // Welcome headline
                  Text(
                    'Welcome!',
                    style: AppTypography.headingMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Member name
                  Text(
                    widget.memberName,
                    textAlign: TextAlign.center,
                    style: AppTypography.body.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  // Membership badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (_isChartered
                                  ? const Color(0xFFD4AF37)
                                  : Colors.white)
                              .withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color:
                            (_isChartered
                                    ? const Color(0xFFD4AF37)
                                    : Colors.white)
                                .withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified_rounded,
                          size: 14,
                          color: _isChartered
                              ? const Color(0xFFD4AF37)
                              : const Color(0xFF60A5FA),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          widget.membershipTier,
                          style: AppTypography.captionSmall.copyWith(
                            color: _isChartered
                                ? const Color(0xFFD4AF37)
                                : Colors.white,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Action row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // View button
                      GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => WelcomeCreativeTemplateScreen(
                                membershipTier: widget.membershipTier,
                                memberName: widget.memberName,
                                designation: widget.designation,
                                companyName: widget.companyName,
                                avatarUrl: widget.avatarUrl,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'View Creative',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColor.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Close
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            'Dismiss',
                            style: AppTypography.labelSmall.copyWith(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        // ── Confetti — gentle centre burst ──────────────
        Align(
          alignment: Alignment.center,
          child: ConfettiWidget(
            confettiController: _confettiController,
            blastDirectionality: BlastDirectionality.explosive,
            numberOfParticles: 20,
            maxBlastForce: 25,
            minBlastForce: 10,
            emissionFrequency: 0.08,
            gravity: 0.15,
            particleDrag: 0.05,
            shouldLoop: false,
            colors: const [
              Color(0xFF0047AB),
              Color(0xFFD4AF37),
              Color(0xFF60A5FA),
              Color(0xFFFFD700),
              Colors.white,
            ],
          ),
        ),
      ],
    );
  }
}
