import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_gradient_background.dart';
import '../../data/models/timeline_cards_config_model.dart';
import '../utils/timeline_feed_composer.dart';

/// Renders the same feed-card widgets used by the home timeline, with the
/// current admin configuration and data available in the app.
class TimelineWidgetPreviewScreen extends StatefulWidget {
  const TimelineWidgetPreviewScreen({super.key});

  @override
  State<TimelineWidgetPreviewScreen> createState() =>
      _TimelineWidgetPreviewScreenState();
}

class _TimelineWidgetPreviewScreenState
    extends State<TimelineWidgetPreviewScreen> {
  @override
  void initState() {
    super.initState();
    TimelineCardsConfigService.instance.fetchConfig(forceRefresh: true);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TimelineCardsConfig>(
      valueListenable: TimelineCardsConfigService.instance.configNotifier,
      builder: (context, config, _) {
        final cards = TimelineFeedComposer().composeFeedFromContext(
          context,
          posts: const [],
          config: config,
          previewAllCards: true,
        );
        return AppGradientBackground(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppCommonBar(
              title: 'Timeline Widget Preview',
              showBack: Navigator.canPop(context),
              onBackTap: Navigator.canPop(context) ? () => Navigator.pop(context) : null,
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColor.primaryBlue.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'Preview uses the same timeline cards as Home. Enable cards in the Admin Panel; changes to a card’s shared widget are reflected here and in the timeline.',
                    style: AppTypography.bodySmall,
                  ),
                ),
                const SizedBox(height: 14),
                if (cards.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      'No enabled timeline widgets are eligible with the data currently available. Check Admin Panel toggles and app data, then return here.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium,
                    ),
                  )
                else
                  ...cards.map((slot) => Padding(
                        key: ValueKey(slot.uniqueKey),
                        padding: const EdgeInsets.only(bottom: 14),
                        child: slot.customWidget ?? const SizedBox.shrink(),
                      )),
              ],
            ),
          ),
        );
      },
    );
  }
}
