import 'package:flutter/material.dart';
import 'package:unity/widgets/animated_rank_avatar.dart';

class ProfileHeader extends StatelessWidget {
  final String? coverUrl;
  final String avatarUrl;
  final String fullName;
  final int completionPercentage;
  final String? medalRank;
  final double horizontalPadding;
  final double Function(double) scaleFor;

  const ProfileHeader({
    super.key,
    this.coverUrl,
    required this.avatarUrl,
    required this.fullName,
    required this.completionPercentage,
    this.medalRank,
    required this.horizontalPadding,
    required this.scaleFor,
  });

  double get _coverBandHeight => scaleFor(120);

  @override
  Widget build(BuildContext context) {
    final double r = scaleFor(40);
    final double ringStroke = scaleFor(4);
    final double ringPad = scaleFor(3);
    final double outerR = r + ringPad + ringStroke;
    final double stackH = _coverBandHeight + outerR;

    return SizedBox(
      width: double.infinity,
      height: stackH,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: _coverBandHeight,
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
              child: _buildCoverLayer(),
            ),
          ),
          Positioned(
            top: _coverBandHeight - outerR,
            left: horizontalPadding,
            child: AnimatedRankAvatar(
              avatarUrl: avatarUrl,
              userName: fullName,
              completionPercentage: completionPercentage,
              medalRank: medalRank,
              size: outerR * 2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoverLayer() {
    if (coverUrl != null && coverUrl!.isNotEmpty) {
      if (coverUrl!.startsWith('http')) {
        return Image.network(
          coverUrl!,
          fit: BoxFit.fitWidth,
          alignment: Alignment.center,
          width: double.infinity,
          height: _coverBandHeight,
          errorBuilder: (_, __, ___) => _buildPlaceholder(),
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              height: _coverBandHeight,
              color: Colors.grey.shade200,
              child: const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          },
        );
      } else {
        return Image.asset(
          coverUrl!,
          fit: BoxFit.fitWidth,
          alignment: Alignment.center,
          width: double.infinity,
          height: _coverBandHeight,
          errorBuilder: (_, __, ___) => _buildPlaceholder(),
        );
      }
    }
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    return Container(
      height: _coverBandHeight,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.blue.shade100,
            Colors.purple.shade100,
            Colors.orange.shade100,
            Colors.green.shade100,
          ],
        ),
      ),
      child: Opacity(
        opacity: 0.3,
        child: Image.asset(
          'assets/circlelogo.png', // Using an existing pattern if available or just the gradient
          repeat: ImageRepeat.repeat,
          scale: 4,
          errorBuilder: (_, __, ___) => const SizedBox(),
        ),
      ),
    );
  }
}
