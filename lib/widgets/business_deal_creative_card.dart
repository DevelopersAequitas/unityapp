import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// BusinessDealCreativeCard — A highly customizable dynamic card for completed
/// business deals, overlaying two users side by side over the background assets
/// along with the dynamic deal value.
class BusinessDealCreativeCard extends StatelessWidget {
  final String myName;
  final String? myDesignation;
  final String? myCompanyName;
  final String? myCategory;
  final String? myAvatarUrl;

  final String peerName;
  final String? peerDesignation;
  final String? peerCompanyName;
  final String? peerCategory;
  final String? peerAvatarUrl;

  final double dealAmount;
  final bool showLogo;

  const BusinessDealCreativeCard({
    super.key,
    required this.myName,
    this.myDesignation,
    this.myCompanyName,
    this.myCategory,
    this.myAvatarUrl,
    required this.peerName,
    this.peerDesignation,
    this.peerCompanyName,
    this.peerCategory,
    this.peerAvatarUrl,
    required this.dealAmount,
    this.showLogo = false,
  });

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (parts.isNotEmpty && parts[0].length >= 2) {
      return parts[0].substring(0, 2).toUpperCase();
    } else if (parts.isNotEmpty && parts[0].isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return '';
  }

  String _formatWithHyphenation(String text, {int maxCharsPerLine = 11}) {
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

  String _formatAmount(double amount) {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹ ',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }

  Widget _buildFallback(String name, double diameter, Color bgColor) {
    return Container(
      width: diameter,
      height: diameter,
      color: bgColor,
      alignment: Alignment.center,
      child: Text(
        _getInitials(name),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: diameter * 0.35,
        ),
      ),
    );
  }

  Widget _buildAvatar({
    required String? imageUrl,
    required String name,
    required double diameter,
    required Color fallbackBg,
  }) {
    final isNetworkImage =
        imageUrl != null &&
        imageUrl.isNotEmpty &&
        (imageUrl.startsWith('http://') || imageUrl.startsWith('https://'));

    return Container(
      width: diameter,
      height: diameter,
      decoration: const BoxDecoration(
        shape: BoxShape.rectangle,
        borderRadius: BorderRadius.all(Radius.circular(1000)),
      ),
      child: ClipOval(
        child: isNetworkImage
            ? Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _buildFallback(name, diameter, fallbackBg),
              )
            : (imageUrl != null &&
                      imageUrl.isNotEmpty &&
                      File(imageUrl).existsSync()
                  ? Image.file(
                      File(imageUrl),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _buildFallback(name, diameter, fallbackBg),
                    )
                  : _buildFallback(name, diameter, fallbackBg)),
      ),
    );
  }

  Widget _buildDetailsColumn({
    required String name,
    required String? designation,
    required String? companyName,
    required String? category,
    required double cardWidth,
    required double cardHeight,
    required bool isLeft,
  }) {
    final titleColor = isLeft
        ? const Color(0xFF0038A8)
        : const Color(0xFFB90E0A);

    final formattedName = _formatWithHyphenation(name.toUpperCase(), maxCharsPerLine: 11);
    final formattedDesignation = designation != null && designation.isNotEmpty
        ? _formatWithHyphenation(designation, maxCharsPerLine: 13)
        : '';
    final formattedCompany = companyName != null && companyName.isNotEmpty
        ? _formatWithHyphenation(companyName, maxCharsPerLine: 13)
        : 'Independent';
    final formattedCategory = category != null && category.isNotEmpty
        ? _formatWithHyphenation(category, maxCharsPerLine: 13)
        : '';

    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Name
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            formattedName,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: titleColor,
              fontWeight: FontWeight.w500,
              fontSize: cardWidth * 0.036,
              letterSpacing: 0.2,
              height: 1.1,
            ),
          ),
        ),
        SizedBox(height: cardHeight * 0.004),
        // Designation
        if (formattedDesignation.isNotEmpty) ...[
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formattedDesignation,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: const Color(0xFF333333),
                fontWeight: FontWeight.w500,
                fontSize: cardWidth * 0.025,
                height: 1.1,
              ),
            ),
          ),
          SizedBox(height: cardHeight * 0.004),
        ],
        // Company Name
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            formattedCompany,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: titleColor,
              fontWeight: FontWeight.w500,
              fontSize: cardWidth * 0.023,
              height: 1.1,
            ),
          ),
        ),
        if (formattedCategory.isNotEmpty) ...[
          SizedBox(height: cardHeight * 0.004),
          // Category / Industry
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formattedCategory,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: const Color(0xFF666666),
                fontWeight: FontWeight.w500,
                fontSize: cardWidth * 0.022,
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1080 / 1350,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cardWidth = constraints.maxWidth;
          final cardHeight = constraints.maxHeight;

          // Left circle coordinate percentages
          final leftCenterX = cardWidth * 0.2010;
          final leftCenterY = cardHeight * 0.4866;
          final leftDiameter = cardWidth * 0.2450;

          // Right circle coordinate percentages
          final rightCenterX = cardWidth * 0.7865;
          final rightCenterY = cardHeight * 0.4866;
          final rightDiameter = cardWidth * 0.2450;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Background High-Fidelity template
              Positioned.fill(
                child: Image.network(
                  'https://peersunity.com/storage/uploads/2026/05/28/85310b33-7a02-489f-8caa-f53dec2cf97d.webp',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      Container(color: Colors.white),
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

              if (showLogo)
                Positioned(
                  top: -cardHeight * 0.035,
                  right: cardWidth * 0.015,
                  height: cardHeight * 0.16,
                  child: Image.network(
                    'https://peersunity.com/storage/uploads/2026/05/28/d9a76e27-b177-4df6-b6b3-09fce7881111.webp',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                ),

              // Left User Avatar
              Positioned(
                left: leftCenterX - (leftDiameter / 2),
                top: leftCenterY - (leftDiameter * 1.2 / 2),
                width: leftDiameter * 1.02,
                height: leftDiameter * 1.15,
                child: _buildAvatar(
                  imageUrl: myAvatarUrl,
                  name: myName,
                  diameter: leftDiameter,
                  fallbackBg: const Color(0xFF0038A8),
                ),
              ),

              // Right User Avatar
              Positioned(
                left: rightCenterX - (rightDiameter / 2),
                top: rightCenterY - (rightDiameter * 1.2 / 2),
                width: leftDiameter * 1.02,
                height: rightDiameter * 1.15,
                child: _buildAvatar(
                  imageUrl: peerAvatarUrl,
                  name: peerName,
                  diameter: rightDiameter,
                  fallbackBg: const Color(0xFFB90E0A),
                ),
              ),

              // Left User Details
              Positioned(
                left: cardWidth * 0.02,
                width: cardWidth * 0.44,
                top: cardHeight * 0.67,
                height: cardHeight * 0.20,
                child: _buildDetailsColumn(
                  name: myName,
                  designation: myDesignation,
                  companyName: myCompanyName,
                  category: myCategory,
                  cardWidth: cardWidth,
                  cardHeight: cardHeight,
                  isLeft: true,
                ),
              ),

              // Right User Details
              Positioned(
                left: cardWidth * 0.54,
                width: cardWidth * 0.44,
                top: cardHeight * 0.67,
                height: cardHeight * 0.20,
                child: _buildDetailsColumn(
                  name: peerName,
                  designation: peerDesignation,
                  companyName: peerCompanyName,
                  category: peerCategory,
                  cardWidth: cardWidth,
                  cardHeight: cardHeight,
                  isLeft: false,
                ),
              ),
              // Amount overlay
              Positioned(
                bottom: cardHeight * 0.200,
                left: 0,
                right: 0,
                child: Center(
                  child: Text(
                    _formatAmount(dealAmount),
                    style: TextStyle(
                      color: Color(0xFFB90E0A),
                      fontWeight: FontWeight.bold,
                      fontSize: cardWidth * 0.03,
                      // shadows: [
                      //   Shadow(
                      //     offset: Offset(0, 0),
                      //     blurRadius: 4,
                      //     color: Colors.black54,
                      //   ),
                      // ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
