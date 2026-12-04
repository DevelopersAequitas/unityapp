import 'dart:async';
import 'package:flutter/material.dart';
import '../cache/app_cache_keys.dart';
import '../cache/hive_cache_store.dart';
import '../theme/app_color.dart';
import '../theme/app_typography.dart';

enum SavedTipType { post, peer }

/// Lightweight, reusable floating tip bar shown the first time a user
/// bookmarks a post or a peer, telling them where to find their saved items.
class SavedDiscoveryTip {
  const SavedDiscoveryTip._();

  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;

  static Future<void> showIfFirstTime(
    BuildContext context, {
    required SavedTipType type,
    VoidCallback? onViewTap,
  }) async {
    final key = type == SavedTipType.post
        ? 'seen_first_post_bookmark_tip'
        : 'seen_first_peer_bookmark_tip';

    final store = HiveCacheStore();
    try {
      final seen = await store.get<bool>(AppCacheBoxes.appCacheBox, key);
      if (seen == true) return;
      await store.set(AppCacheBoxes.appCacheBox, key, true);
    } catch (_) {}

    if (!context.mounted) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _dismissTimer?.cancel();
    _activeEntry?.remove();
    _activeEntry = null;

    final message = type == SavedTipType.post
        ? 'Post saved! Find it anytime in Profile → Saved Posts.'
        : 'Peer bookmarked! Find them anytime in Menu → Bookmarked Peers.';

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => _SavedTipToast(
        message: message,
        onViewTap: onViewTap != null
            ? () {
                _dismiss();
                onViewTap();
              }
            : null,
        onDismiss: _dismiss,
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
    _dismissTimer = Timer(const Duration(seconds: 4), _dismiss);
  }

  static void _dismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _activeEntry?.remove();
    _activeEntry = null;
  }
}

class _SavedTipToast extends StatefulWidget {
  final String message;
  final VoidCallback? onViewTap;
  final VoidCallback onDismiss;

  const _SavedTipToast({
    required this.message,
    this.onViewTap,
    required this.onDismiss,
  });

  @override
  State<_SavedTipToast> createState() => _SavedTipToastState();
}

class _SavedTipToastState extends State<_SavedTipToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return Positioned(
      left: 16,
      right: 16,
      bottom: bottomPadding + 84,
      child: Material(
        color: Colors.transparent,
        child: FadeTransition(
          opacity: _fade,
          child: SlideTransition(
            position: _slide,
            child: GestureDetector(
              onTap: widget.onDismiss,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColor.primaryBlue.withValues(alpha: 0.22),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.bookmark_rounded,
                        color: Colors.white,
                        size: 17,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.message,
                        style: AppTypography.bodySmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                    ),
                    if (widget.onViewTap != null) ...[
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: widget.onViewTap,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          backgroundColor: AppColor.primaryBlue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text(
                          'View',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
