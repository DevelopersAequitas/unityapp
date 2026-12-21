import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../activity_planner/presentation/utils/planner_surfaces.dart';
import '../bloc/widget_pin_cubit.dart';
import '../models/home_widget_option.dart';
import '../widgets/widget_option_card.dart';
import '../widgets/widget_steps_card.dart';

/// Home widgets: Scan Card, Record Meeting and To-do list, each its own
/// widget with its own Add button. Where the phone allows it, Add puts the
/// widget on the home screen straight from here. On an iPhone, which does not
/// allow that, the steps are shown instead.
class HomeWidgetsScreen extends StatelessWidget {
  const HomeWidgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocProvider(
      create: (_) => WidgetPinCubit()..load(),
      child: BlocConsumer<WidgetPinCubit, WidgetPinState>(
        listenWhen: (a, b) => b.notice != null && a.notice != b.notice,
        listener: (context, s) => AppSnackBar.showInfo(context, s.notice!),
        builder: (context, s) {
          final cubit = context.read<WidgetPinCubit>();
          return PlannerBackdrop(
            child: Scaffold(
              backgroundColor: AppColor.transparent,
              appBar: AppCommonBar(title: 'Home widgets', showBack: true),
              body: ResponsiveContainer(
                maxWidth: 640,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      'Tap Add under a widget to put it on your home screen.',
                      style: AppTypography.bodyLarge.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    for (final o in HomeWidgetOption.all)
                      WidgetOptionCard(option: o, onAdd: () => cubit.add(o.id)),
                    // Shown when the phone cannot add it from here.
                    if (s.canPin != true) const WidgetStepsCard(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
