import 'package:flutter/material.dart';

class WelcomeCreativeCard extends StatelessWidget {
  final String memberName;
  final String membershipTier;
  final String? avatarUrl;
  final String? designation;
  final String? companyName;
  final String? companyCategory;

  const WelcomeCreativeCard({
    super.key,
    required this.memberName,
    required this.membershipTier,
    this.avatarUrl,
    this.designation,
    this.companyName,
    this.companyCategory,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: AspectRatio(
        aspectRatio:
            1122 /
            1402, // Exact natural aspect ratio of welcome.jpeg (1122x1402)
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double cardWidth = constraints.maxWidth;
            final double cardHeight = cardWidth * 1402 / 1122;

            // Responsive coordinates calculated from the welcome.jpeg template
            final double avatarDiameter = cardWidth * 0.392;
            final double avatarLeft = cardWidth * 0.503 - (avatarDiameter / 2);
            final double avatarTop = cardHeight * 0.5133 - (avatarDiameter / 2);

            return Stack(
              children: [
                // 1. Template Background Image
                Positioned.fill(
                  child: Image.network(
                    'https://peersunity.com/storage/uploads/2026/05/27/d806d2e9-05ae-427a-9359-026ea10d7f64.webp',
                    fit: BoxFit.fitWidth,
                    errorBuilder: (context, error, stackTrace) =>
                        Image.asset('', fit: BoxFit.fitWidth),
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        color: Colors.white,
                        alignment: Alignment.center,
                        child: const CircularProgressIndicator(
                          color: Color(0xFF0038A8),
                        ),
                      );
                    },
                  ),
                ),

                // 2. Peers Global Logo Overlay at Top Right
                Positioned(
                  top: -cardHeight * 0.055,
                  right: cardWidth * 0.025,
                  child: Image.asset(
                    'assets/creative-app-logo.png',
                    width: cardWidth * 0.26,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                ),

                // 3. User Avatar Overlay perfectly placed in pre-drawn ring
                Positioned(
                  left: avatarLeft,
                  top: avatarTop,
                  width: avatarDiameter,
                  height: avatarDiameter,
                  child: Container(
                    decoration: const BoxDecoration(shape: BoxShape.circle),
                    child: ClipOval(
                      child:
                          (avatarUrl != null && avatarUrl!.startsWith('http'))
                          ? Image.network(
                              avatarUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  _buildFallbackAvatar(cardWidth),
                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return const Center(
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    );
                                  },
                            )
                          : _buildFallbackAvatar(cardWidth),
                    ),
                  ),
                ),

                // 4. User Details Overlay Column
                Positioned(
                  left: cardWidth * 0.08,
                  right: cardWidth * 0.08,
                  top: cardHeight * 0.71,
                  bottom:
                      cardHeight * 0.12, // Fits nicely before the bottom wave
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: cardWidth * 0.84,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Member Name (navy blue, uppercase, bold)
                            Text(
                              _formatWithHyphenation(
                                memberName.toUpperCase(),
                                maxCharsPerLine: 16,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: cardWidth * 0.048,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF002F6C),
                                letterSpacing: 0.5,
                                height: 1.15,
                              ),
                            ),
                            SizedBox(height: cardHeight * 0.004),

                            // Designation (gray, medium)
                            if (designation != null && designation!.isNotEmpty)
                              Text(
                                _formatWithHyphenation(
                                  designation!,
                                  maxCharsPerLine: 20,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: cardWidth * 0.032,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey.shade700,
                                  height: 1.15,
                                ),
                              ),
                            SizedBox(height: cardHeight * 0.010),

                            // Premium Split Brand Divider
                            _buildDivider(cardWidth),
                            SizedBox(height: cardHeight * 0.010),

                            // Company Name (Dynamic blue/red styling)
                            if (companyName != null && companyName!.isNotEmpty)
                              _buildDualColorCompanyName(
                                companyName!,
                                cardWidth,
                              ),
                            SizedBox(height: cardHeight * 0.004),

                            // Company Category / Industry (gray, medium)
                            if (companyCategory != null &&
                                companyCategory!.isNotEmpty)
                              Text(
                                _formatWithHyphenation(
                                  companyCategory!,
                                  maxCharsPerLine: 22,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: cardWidth * 0.030,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  String _formatWithHyphenation(String text, {int maxCharsPerLine = 16}) {
    if (text.trim().isEmpty) return text;
    final words = text.trim().split(RegExp(r'\s+'));
    final List<String> lines = [];
    String currentLine = '';

    for (var word in words) {
      if (word.length > maxCharsPerLine) {
        if (currentLine.isNotEmpty) {
          lines.add(currentLine);
          currentLine = '';
        }
        int startIndex = 0;
        while (startIndex < word.length) {
          int endIndex = startIndex + (maxCharsPerLine - 1);
          if (endIndex >= word.length) {
            lines.add(word.substring(startIndex));
            break;
          } else {
            lines.add('${word.substring(startIndex, endIndex)}-');
            startIndex = endIndex;
          }
        }
        continue;
      }

      if (currentLine.isEmpty) {
        currentLine = word;
      } else if ((currentLine.length + 1 + word.length) <= maxCharsPerLine) {
        currentLine += ' $word';
      } else {
        lines.add(currentLine);
        currentLine = word;
      }
    }
    if (currentLine.isNotEmpty) {
      lines.add(currentLine);
    }
    return lines.join('\n');
  }

  Widget _buildFallbackAvatar(double cardWidth) {
    final String letter = memberName.isNotEmpty
        ? memberName[0].toUpperCase()
        : '';
    return Container(
      color: const Color(0xFF002F6C),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          color: Colors.white,
          fontSize: cardWidth * 0.16,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _buildDivider(double cardWidth) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Left gradient line (Transparent to Navy Blue)
        Container(
          width: cardWidth * 0.15,
          height: 1.5,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.transparent, Color(0xFF002F6C)],
            ),
          ),
        ),
        // Middle Brand Dot (Red)
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 6),
          width: 5,
          height: 5,
          decoration: const BoxDecoration(
            color: Color(0xFFB22222),
            shape: BoxShape.circle,
          ),
        ),
        // Right gradient line (Red to Transparent)
        Container(
          width: cardWidth * 0.15,
          height: 1.5,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFB22222), Colors.transparent],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDualColorCompanyName(String name, double cardWidth) {
    final formattedName = _formatWithHyphenation(name, maxCharsPerLine: 18);
    final words = formattedName.trim().split(RegExp(r'\s+'));
    if (words.length >= 2) {
      final firstPart = words.sublist(0, words.length - 1).join(' ');
      final lastPart = words.last;
      return RichText(
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        text: TextSpan(
          style: TextStyle(
            fontSize: cardWidth * 0.038,
            fontWeight: FontWeight.bold,
            fontFamily: 'Libre_Franklin',
            height: 1.15,
          ),
          children: [
            TextSpan(
              text: '$firstPart ',
              style: const TextStyle(color: Color(0xFF002F6C)),
            ),
            TextSpan(
              text: lastPart,
              style: const TextStyle(color: Color(0xFFB22222)),
            ),
          ],
        ),
      );
    } else {
      return Text(
        formattedName,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: cardWidth * 0.038,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF002F6C),
          height: 1.15,
        ),
      );
    }
  }
}
