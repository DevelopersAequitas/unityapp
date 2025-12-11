import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/models/profile_model.dart';

class BadgesScreen extends StatelessWidget {
  final List<BadgeModel> badges;

  const BadgesScreen({super.key, required this.badges});

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;
    final height = size.height;
    final isTablet = width >= 600;
    final isLargeTablet = width >= 900;
    final isSmallPhone = width < 360;
    final orientation = mediaQuery.orientation;

    // Responsive scaling function
    double scaleFor(double base) {
      if (isSmallPhone) {
        return base * 0.85;
      } else if (isLargeTablet) {
        return base * 1.2;
      } else if (isTablet) {
        return base * 1.1;
      }
      return base;
    }

    final double padding = scaleFor(16);
    final double titleFontSize = scaleFor(18);
    final double iconSize = scaleFor(60);
    final double iconInnerSize = scaleFor(32);

    // Responsive grid columns - adjust based on screen size and orientation
    int crossAxisCount;
    double childAspectRatio;
    double spacing;

    if (orientation == Orientation.landscape) {
      // Landscape mode
      if (isLargeTablet) {
        crossAxisCount = 6;
        childAspectRatio = 0.75;
      } else if (isTablet) {
        crossAxisCount = 4;
        childAspectRatio = 0.8;
      } else {
        crossAxisCount = 3;
        childAspectRatio = 0.85;
      }
    } else {
      // Portrait mode
      if (isLargeTablet) {
        crossAxisCount = 4;
        childAspectRatio = 0.9;
      } else if (isTablet) {
        crossAxisCount = 3;
        childAspectRatio = 0.95;
      } else {
        crossAxisCount = 2;
        childAspectRatio = 1.0;
      }
    }

    spacing = scaleFor(12);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'My Achievements',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: titleFontSize,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.black),
            onPressed: () {},
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return GridView.builder(
            padding: EdgeInsets.all(padding),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
              childAspectRatio: childAspectRatio,
            ),
            itemCount: badges.length,
            itemBuilder: (context, index) {
              final badge = badges[index];
              return _buildBadgeCard(
                badge,
                scaleFor,
                iconSize,
                iconInnerSize,
                constraints.maxWidth,
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildBadgeCard(
    BadgeModel badge,
    double Function(double) scaleFor,
    double iconSize,
    double iconInnerSize,
    double maxWidth,
  ) {
    final double cardPadding = scaleFor(12);
    final double titleFontSize = scaleFor(14);
    final double descriptionFontSize = scaleFor(12);
    final double spacing = scaleFor(8);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(scaleFor(12)),
        side: BorderSide(color: Colors.grey.shade200, width: 1),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(scaleFor(12)),
          color: badge.isUnlocked ? Colors.white : Colors.grey.shade50,
        ),
        padding: EdgeInsets.all(cardPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon Container
            if (badge.isUnlocked)
              Container(
                width: iconSize,
                height: iconSize,
                constraints: BoxConstraints(
                  maxWidth: maxWidth * 0.3,
                  maxHeight: maxWidth * 0.3,
                ),
                decoration: BoxDecoration(
                  color: badge.color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _getIcon(badge.icon),
                  color: badge.color,
                  size: iconInnerSize,
                ),
              )
            else
              Container(
                width: iconSize,
                height: iconSize,
                constraints: BoxConstraints(
                  maxWidth: maxWidth * 0.3,
                  maxHeight: maxWidth * 0.3,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.lock,
                  color: Colors.grey.shade400,
                  size: iconInnerSize,
                ),
              ),
            SizedBox(height: spacing),
            // Title
            Flexible(
              child: Text(
                badge.title,
                style: TextStyle(
                  fontSize: titleFontSize,
                  fontWeight: FontWeight.w600,
                  color: badge.isUnlocked ? Colors.black : Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(height: scaleFor(4)),
            // Description
            Flexible(
              child: Text(
                badge.description,
                style: TextStyle(
                  fontSize: descriptionFontSize,
                  color: badge.isUnlocked ? Colors.grey.shade600 : Colors.grey.shade400,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIcon(String iconName) {
    switch (iconName.toLowerCase()) {
      case 'people':
        return Icons.people;
      case 'wave':
        return Icons.waving_hand;
      case 'pencil':
        return Icons.edit;
      case 'share':
        return Icons.share;
      case 'flame':
        return Icons.local_fire_department;
      case 'comment':
        return Icons.comment;
      case 'calendar':
        return Icons.calendar_today;
      case 'star':
        return Icons.star;
      default:
        return Icons.emoji_events;
    }
  }
}
