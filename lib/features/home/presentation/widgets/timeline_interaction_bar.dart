import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';

class TimelineInteractionBar extends StatefulWidget {
  final int likesCount;
  final int commentsCount;
  final int savesCount;
  final bool isLiked;
  final bool isSaved;
  final VoidCallback? onLikeTap;
  final VoidCallback? onLikesCountTap;
  final VoidCallback? onCommentTap;
  final VoidCallback? onSaveTap;
  final VoidCallback? onShareTap;

  const TimelineInteractionBar({
    super.key,
    required this.likesCount,
    required this.commentsCount,
    required this.savesCount,
    required this.isLiked,
    required this.isSaved,
    this.onLikeTap,
    this.onLikesCountTap,
    this.onCommentTap,
    this.onSaveTap,
    this.onShareTap,
  });

  @override
  State<TimelineInteractionBar> createState() => _TimelineInteractionBarState();
}

class _TimelineInteractionBarState extends State<TimelineInteractionBar> {
  late bool _isLiked;
  late int _likesCount;
  late bool _isSaved;
  late int _savesCount;
  late int _commentsCount;

  @override
  void initState() {
    super.initState();
    _isLiked = widget.isLiked;
    _likesCount = widget.likesCount;
    _isSaved = widget.isSaved;
    _savesCount = widget.savesCount;
    _commentsCount = widget.commentsCount;
  }

  @override
  void didUpdateWidget(covariant TimelineInteractionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isLiked != widget.isLiked ||
        oldWidget.likesCount != widget.likesCount ||
        _isLiked != widget.isLiked ||
        _likesCount != widget.likesCount) {
      _isLiked = widget.isLiked;
      _likesCount = widget.likesCount;
    }
    if (oldWidget.isSaved != widget.isSaved ||
        oldWidget.savesCount != widget.savesCount ||
        _isSaved != widget.isSaved ||
        _savesCount != widget.savesCount) {
      _isSaved = widget.isSaved;
      _savesCount = widget.savesCount;
    }
    if (oldWidget.commentsCount != widget.commentsCount ||
        _commentsCount != widget.commentsCount) {
      _commentsCount = widget.commentsCount;
    }
  }

  void _handleLikeTap() {
    setState(() {
      _isLiked = !_isLiked;
      _likesCount = (_likesCount + (_isLiked ? 1 : -1)).clamp(0, 9999999);
    });
    widget.onLikeTap?.call();
  }

  void _handleSaveTap() {
    setState(() {
      _isSaved = !_isSaved;
      _savesCount = (_savesCount + (_isSaved ? 1 : -1)).clamp(0, 9999999);
    });
    widget.onSaveTap?.call();
  }

  void _handleCommentTap() {
    widget.onCommentTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultColor = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final circleBg = isDark
        ? AppColor.darkSurfaceSubtle
        : const Color(0xFFF1F5F9);
    final dividerColor = isDark
        ? AppColor.darkBorder.withValues(alpha: 0.6)
        : AppColor.lightBorder.withValues(alpha: 0.7);

    return Container(
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: dividerColor, width: 0.8)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _InteractionButton(
            icon: _isLiked
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            count: _likesCount,
            activeColor: AppColor.primaryPink,
            defaultColor: defaultColor,
            circleBg: circleBg,
            isActive: _isLiked,
            iconSize: 20,
            onTap: _handleLikeTap,
            onCountTap: widget.onLikesCountTap ?? _handleLikeTap,
          ),
          const SizedBox(width: 12),
          _InteractionButton(
            icon: Icons.chat_bubble_outline_rounded,
            count: _commentsCount,
            activeColor: AppColor.primaryBlue,
            defaultColor: defaultColor,
            circleBg: circleBg,
            isActive: false,
            iconSize: 20,
            onTap: _handleCommentTap,
          ),
          const Spacer(),
          _InteractionButton(
            icon: _isSaved
                ? Icons.bookmark_rounded
                : Icons.bookmark_border_rounded,
            count: _savesCount,
            activeColor: AppColor.primaryBlue,
            defaultColor: defaultColor,
            circleBg: circleBg,
            isActive: _isSaved,
            iconSize: 20,
            onTap: _handleSaveTap,
          ),
          const SizedBox(width: 10),
          InkWell(
            onTap: widget.onShareTap,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: circleBg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(Icons.share_outlined, size: 20, color: defaultColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _InteractionButton extends StatelessWidget {
  final IconData icon;
  final int? count;
  final Color activeColor;
  final Color defaultColor;
  final Color circleBg;
  final bool isActive;
  final double iconSize;
  final VoidCallback? onTap;
  final VoidCallback? onCountTap;

  const _InteractionButton({
    required this.icon,
    this.count,
    required this.activeColor,
    required this.defaultColor,
    required this.circleBg,
    required this.isActive,
    this.iconSize = 20,
    this.onTap,
    this.onCountTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? activeColor : defaultColor;
    final bgColor =
        isActive ? activeColor.withValues(alpha: 0.12) : circleBg;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Icon(
                icon,
                key: ValueKey<bool>(isActive),
                size: iconSize,
                color: color,
              ),
            ),
          ),
        ),
        if (count != null && count! > 0)
          InkWell(
            onTap: onCountTap ?? onTap,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 4, 6),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, animation) =>
                    FadeTransition(opacity: animation, child: child),
                child: Text(
                  count.toString(),
                  key: ValueKey<int>(count!),
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w500,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
