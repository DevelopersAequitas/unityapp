import 'dart:math';
import 'dart:ui' as ui;
import 'dart:io';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:unity/features/welcome_creative/presentation/widgets/welcome_creative_card.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/custom_button.dart';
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
  bool _isSaving = false;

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
      appBar: const SharedAppBar(
        titleText: 'Welcome Creative',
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
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: CustomButton(
                          text: 'Save',
                          icon: Icons.file_download_outlined,
                          isLoading: _isSaving,
                          onPressed: _isSharing ? null : _saveCreativeCard,
                          backgroundColor: AppColor.buttonSecondary,
                          textColor: AppColor.buttonSecondaryText,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: CustomButton(
                          text: 'Share',
                          icon: Icons.share_outlined,
                          isLoading: _isSharing,
                          onPressed: _isSaving ? null : _shareCreativeCard,
                          backgroundColor: AppColor.buttonPrimary,
                          textColor: AppColor.textOnPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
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

  /// Captures the WelcomeCreativeCard as an image and saves it to the gallery.
  Future<void> _saveCreativeCard() async {
    if (_isSaving) return;

    setState(() => _isSaving = true);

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

      // Check and request gallery permission using gal library
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        await Gal.requestAccess();
      }

      await Gal.putImage(imagePath);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Creative saved to gallery successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      debugPrint('Error saving creative card: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save creative: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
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

      const String websiteLink = 'https://peersunity.com';

      await Share.shareXFiles(
        [XFile(imagePath)],
        text:
            'Excited to join the Global Peers community! 🚀\n\nConnect with us: $websiteLink\n\n#PeersGlobal #UnityPeer #Networking',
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
