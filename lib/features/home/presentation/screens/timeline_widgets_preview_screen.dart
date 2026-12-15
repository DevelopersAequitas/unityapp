import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_gradient_background.dart';
import '../../../events/presentation/bloc/events_bloc.dart';
import '../../../events/presentation/bloc/events_state.dart';
import '../../data/models/timeline_cards_config_model.dart';
import '../utils/timeline_feed_composer.dart';

/// Shows the timeline cards enabled by the Admin Panel, together in feed order.
class TimelineWidgetsPreviewScreen extends StatefulWidget {
  const TimelineWidgetsPreviewScreen({super.key});

  @override
  State<TimelineWidgetsPreviewScreen> createState() =>
      _TimelineWidgetsPreviewScreenState();
}

class _TimelineWidgetsPreviewScreenState
    extends State<TimelineWidgetsPreviewScreen> {
  final TimelineFeedComposer _composer = TimelineFeedComposer(seed: 1);

  Future<void> _refresh() async {
    await TimelineCardsConfigService.instance.fetchConfig(forceRefresh: true);
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    TimelineCardsConfigService.instance.fetchConfig();
  }

  @override
  Widget build(BuildContext context) => AppGradientBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: const AppCommonBar(title: 'Timeline widget preview', showBack: true),
      body: ValueListenableBuilder<TimelineCardsConfig>(
        valueListenable: TimelineCardsConfigService.instance.configNotifier,
        builder: (context, config, _) => BlocBuilder<EventsBloc, EventsState>(
          builder: (context, _) {
            final cards = _composer.composeFeedFromContext(
              context,
              posts: const [],
              config: config,
              previewAllCards: true,
            );
            return RefreshIndicator(
              color: AppColor.primaryBlue,
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  Text(
                    'Enabled widgets',
                    style: AppTypography.titleMedium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Previewing ${cards.length} widgets currently enabled in the Admin Panel. Pull down to refresh after changing SDEV settings.',
                    style: AppTypography.bodySmall.copyWith(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColor.darkTextSecondary
                          : AppColor.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (cards.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(
                        child: Text('No eligible enabled widgets to preview yet.'),
                      ),
                    ),
                  for (final card in cards)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: card.customWidget ?? const SizedBox.shrink(),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}
