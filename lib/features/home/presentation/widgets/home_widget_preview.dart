import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import 'home_scan_card_icon.dart';

/// A small picture of a widget as it looks on the home screen.
class HomeWidgetPreview extends StatelessWidget {
  final String id;

  const HomeWidgetPreview({super.key, required this.id});

  static const _tiles = {
    'scan_card': 'Scan Card',
    'record_meeting': 'Record Meeting',
    'todo': 'To-do list',
    'near_me': 'Near Me',
  };

  static const _subtitles = {
    'scan_card': 'Scan a QR or card',
    'record_meeting': 'Start recording',
    'todo': 'Open your list',
    'near_me': 'Find peers nearby',
  };

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Container(
      height: 96,
      width: 96,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColor.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: p.subtle,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // The Peers Global logo, faint, behind the icon and words.
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: Opacity(
                      opacity: 0.12,
                      child: Image.asset(
                        'assets/images/icon-bg.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  // The icon top left, the name and what it does bottom left.
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _icon(id),
                        const Spacer(),
                        Text(
                          _tiles[id] ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColor.lightTextPrimary,
                          ),
                        ),
                        Text(
                          _subtitles[id] ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColor.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _icon(String t) => switch (t) {
    'scan_card' => const HomeScanCardIcon(
      size: 20,
      color: AppColor.primaryBlue,
    ),
    'record_meeting' => const Icon(
      Icons.mic_none_outlined,
      size: 20,
      color: AppColor.primaryBlue,
    ),
    'near_me' => const Icon(
      Icons.near_me_outlined,
      size: 20,
      color: AppColor.primaryBlue,
    ),
    _ => const Icon(
      Icons.checklist_outlined,
      size: 20,
      color: AppColor.primaryBlue,
    ),
  };
}
