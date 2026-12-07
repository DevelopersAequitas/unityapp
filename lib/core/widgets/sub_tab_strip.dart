import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_color.dart';

/// One entry in a [SubTabStrip].
class SubTabItem {
  final int value;
  final String label;
  final IconData icon;
  final IconData? activeIcon;
  final int count;

  const SubTabItem({
    required this.value,
    required this.label,
    required this.icon,
    this.activeIcon,
    this.count = 0,
  });
}

/// Section tabs shown under the app bar (Peers and Circles), styled like a
/// bottom navigation bar: evenly spaced icon-over-label items, the selected
/// one in the brand gradient with an underline indicator.
class SubTabStrip extends StatelessWidget {
  final List<SubTabItem> items;
  final int selected;
  final ValueChanged<int> onSelected;

  /// True when the strip is the top of the screen (no app bar above it):
  /// it then also fills the status bar area and keeps its icons dark.
  final bool underStatusBar;

  const SubTabStrip({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
    this.underStatusBar = false,
  });

  static const Color _unselected = Color(0xFF64748B);

  static Widget _gradient(Widget child) => ShaderMask(
    blendMode: BlendMode.srcIn,
    shaderCallback: (bounds) => AppColor.brandGradient.createShader(
      Rect.fromLTWH(0, 0, bounds.width, bounds.height),
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final strip = _buildStrip();
    if (!underStatusBar) return strip;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: ColoredBox(
        color: AppColor.white,
        child: Padding(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
          child: strip,
        ),
      ),
    );
  }

  Widget _buildStrip() {
    return Container(
      height: 58,
      decoration: BoxDecoration(
        color: AppColor.white,
        border: const Border(bottom: BorderSide(color: AppColor.lightBorder)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: _Item(
                item: item,
                isSelected: item.value == selected,
                onTap: () {
                  if (item.value != selected) onSelected(item.value);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  final SubTabItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _Item({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      isSelected ? (item.activeIcon ?? item.icon) : item.icon,
      size: 21,
      color: isSelected ? Colors.white : SubTabStrip._unselected,
    );
    final label = Text(
      item.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 10,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        color: isSelected ? Colors.white : SubTabStrip._unselected,
      ),
    );

    return Semantics(
      selected: isSelected,
      button: true,
      label: item.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        isSelected ? SubTabStrip._gradient(icon) : icon,
                        if (item.count > 0)
                          Positioned(
                            top: -5,
                            right: -10,
                            child: _Badge(count: item.count),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    isSelected ? SubTabStrip._gradient(label) : label,
                  ],
                ),
              ),
            ),
            // Underline indicator for the selected tab.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  height: 3,
                  width: isSelected ? 32 : 0,
                  decoration: BoxDecoration(
                    gradient: AppColor.brandGradient,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final int count;
  const _Badge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 16),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: AppColor.primaryPink,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 9,
          height: 1.2,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Keeps a swipeable tab page (and its scroll position and loaded data)
/// alive when the user swipes away from it.
class KeepAlivePage extends StatefulWidget {
  final Widget child;
  const KeepAlivePage({super.key, required this.child});

  @override
  State<KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
