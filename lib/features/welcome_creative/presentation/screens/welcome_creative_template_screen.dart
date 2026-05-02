import 'dart:math';
import 'dart:ui' as ui;
import 'dart:io';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:unity/features/welcome_creative/presentation/widgets/welcome_creative_card.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// WelcomeCreativeTemplateScreen — Shows the welcome creative for the
/// user's specific membership tier with a subtle celebration effect.
///
/// Accepts [membershipTier] so it displays only the relevant creative
/// (Unity Peer or Chartered Peer) — no tier toggle.
class WelcomeCreativeTemplateScreen extends StatefulWidget {
  final String membershipTier;
  final String memberName;
  final String? designation;
  final String? companyName;
  final String? avatarUrl;

  const WelcomeCreativeTemplateScreen({
    super.key,
    required this.membershipTier,
    required this.memberName,
    required this.designation,
    required this.companyName,
    this.avatarUrl,
  });

  @override
  State<WelcomeCreativeTemplateScreen> createState() =>
      _WelcomeCreativeTemplateScreenState();
}

class _WelcomeCreativeTemplateScreenState
    extends State<WelcomeCreativeTemplateScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  // Confetti — 3 gentle blast points
  late ConfettiController _topConfetti;
  late ConfettiController _bottomLeftConfetti;
  late ConfettiController _bottomRightConfetti;

  final GlobalKey _cardKey = GlobalKey();
  bool _isSharing = false;

  static const _confettiColors = [
    Color(0xFF0047AB),
    Color(0xFFD4AF37),
    Color(0xFF1E6BC7),
    Color(0xFFFFD700),
    Color(0xFF60A5FA),
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
        );
    _animController.forward();

    _topConfetti = ConfettiController(
      duration: const Duration(milliseconds: 1500),
    );
    _bottomLeftConfetti = ConfettiController(
      duration: const Duration(milliseconds: 1500),
    );
    _bottomRightConfetti = ConfettiController(
      duration: const Duration(milliseconds: 1500),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) => _fireConfetti());
  }

  void _fireConfetti() {
    _topConfetti.play();
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) _bottomLeftConfetti.play();
    });
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _bottomRightConfetti.play();
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    _topConfetti.dispose();
    _bottomLeftConfetti.dispose();
    _bottomRightConfetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(
        titleText: 'Welcome Creative',
        actions: [
          IconButton(
            onPressed: _isSharing ? null : _shareCreativeCard,
            icon: _isSharing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColor.primary,
                    ),
                  )
                : const Icon(Icons.share_outlined, color: AppColor.textPrimary),
          ),
        ],
      ),
      body: Stack(
        children: [
          // ── Scrollable content ──────────────────────
          SingleChildScrollView(
            // padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Column(
              // crossAxisAlignment: CrossAxisAlignment.center,
              // mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // const WelcomeCreativePreviewHeader(),
                const SizedBox(height: 8),
                FadeTransition(
                  opacity: _fadeAnim,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: RepaintBoundary(
                      key: _cardKey,
                      child: WelcomeCreativeCard(
                        memberName: widget.memberName,
                        membershipTier: widget.membershipTier,
                        designation: widget.designation,
                        companyName: widget.companyName,
                        avatarUrl: widget.avatarUrl,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                // _buildHowItWorksSection(),
              ],
            ),
          ),
          // ── Top-center confetti ─────────────────────
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _topConfetti,
              blastDirection: pi / 2,
              numberOfParticles: 20,
              maxBlastForce: 45,
              minBlastForce: 25,
              emissionFrequency: 0.1,
              gravity: 0.15,
              particleDrag: 0.05,
              shouldLoop: false,
              colors: _confettiColors,
            ),
          ),
          // ── Bottom-left confetti ────────────────────
          Align(
            alignment: Alignment.bottomLeft,
            child: ConfettiWidget(
              confettiController: _bottomLeftConfetti,
              blastDirection: -pi / 4,
              numberOfParticles: 10,
              maxBlastForce: 45,
              minBlastForce: 25,
              emissionFrequency: 0.1,
              gravity: 0.15,
              particleDrag: 0.05,
              shouldLoop: false,
              colors: _confettiColors,
            ),
          ),
          // ── Bottom-right confetti ───────────────────
          Align(
            alignment: Alignment.bottomRight,
            child: ConfettiWidget(
              confettiController: _bottomRightConfetti,
              blastDirection: -3 * pi / 4,
              numberOfParticles: 10,
              maxBlastForce: 45,
              minBlastForce: 25,
              emissionFrequency: 0.1,
              gravity: 0.15,
              particleDrag: 0.05,
              shouldLoop: false,
              colors: _confettiColors,
            ),
          ),
        ],
      ),
    );
  }

  // ── How it works ──────────────────────────────────────────────────

  Widget _buildHowItWorksSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.borderLight),
        boxShadow: [
          BoxShadow(
            color: AppColor.shadowLight,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: AppColor.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'How It Works',
                style: AppTypography.label.copyWith(
                  color: AppColor.textHeading,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildStep(
            '1',
            'New user signs up',
            'Gets a 3-day free trial as a Free Peer.',
          ),
          const SizedBox(height: 10),
          _buildStep(
            '2',
            'Trial ends',
            'User continues as a Free Peer with limited access.',
          ),
          const SizedBox(height: 10),
          _buildStep(
            '3',
            'User upgrades',
            'Purchases Unity Peer or Chartered Peer membership.',
          ),
          const SizedBox(height: 10),
          _buildStep(
            '4',
            'Welcome creative appears',
            'This card celebrates their upgrade in the community.',
          ),
        ],
      ),
    );
  }

  Widget _buildStep(String number, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: AppColor.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: AppTypography.captionSmall.copyWith(
              color: AppColor.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.labelMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColor.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTypography.captionSmall.copyWith(
                  color: AppColor.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Captures the WelcomeCreativeCard as an image and shares it.
  Future<void> _shareCreativeCard() async {
    if (_isSharing) return;

    setState(() => _isSharing = true);

    try {
      final RenderRepaintBoundary? boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;

      if (boundary == null) return;

      // Allow animations to finish or frame to stabilize
      await Future.delayed(const Duration(milliseconds: 100));

      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

      if (byteData == null) return;

      final buffer = byteData.buffer.asUint8List();

      final directory = await getTemporaryDirectory();
      final String fileName =
          'Welcome_Creative_${DateTime.now().millisecondsSinceEpoch}.png';
      final imagePath = '${directory.path}/$fileName';
      final imageFile = File(imagePath);

      await imageFile.writeAsBytes(buffer);

      if (!mounted) return;

      final storeLink = Platform.isAndroid
          ? 'https://play.google.com/store/apps/details?id=com.peers.peersunity&hl=en_IN'
          : 'https://apps.apple.com/us/app/peers-global-unity/id6739198477';

      await Share.shareXFiles(
        [XFile(imagePath)],
        text:
            'Excited to join the Global Peers community! 🚀\n\nDownload the app here: $storeLink\n\n#PeersGlobal #UnityPeer #Networking',
      );
    } catch (e) {
      debugPrint('Error sharing creative card: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to share creative card')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }
}
