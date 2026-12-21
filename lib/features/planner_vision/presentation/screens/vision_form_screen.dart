import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:unity_app/features/activity_planner/presentation/utils/planner_surfaces.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_floating_save.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../bloc/vision_form_bloc.dart';
import '../utils/vision_form_spec.dart';
import '../widgets/vision_field_input.dart';

/// Everything a form needs: the questions, current answers and how to save.
class VisionFormArgs {
  final VisionFormSpec spec;
  final Map<String, String> initial;
  final VisionSaver save;

  const VisionFormArgs({
    required this.spec,
    required this.save,
    this.initial = const {},
  });
}

/// Pops with `true` once saved. Leaving without saving keeps nothing, and
/// every question can be skipped.
class VisionFormScreen extends StatelessWidget {
  final VisionFormArgs args;

  const VisionFormScreen({super.key, required this.args});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocProvider(
      create: (_) => VisionFormBloc(
        spec: args.spec,
        save: args.save,
        initial: args.initial,
      ),
      child: BlocConsumer<VisionFormBloc, VisionFormState>(
        listenWhen: (a, b) => a.status != b.status,
        listener: (context, s) {
          if (s.status == VisionFormStatus.saved) Navigator.pop(context, true);
          if (s.status == VisionFormStatus.failure) {
            AppSnackBar.showError(context, s.errorMessage ?? 'Try again');
          }
        },
        builder: (context, s) => PlannerBackdrop(
          child: Scaffold(
            backgroundColor: AppColor.transparent,
            appBar: AppCommonBar(title: args.spec.title, showBack: true),
            body: ResponsiveContainer(
              maxWidth: 640,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
                children: [
                  PlannerSectionCard(
                    title: 'Your answers',
                    icon: Icons.edit_note_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (args.spec.intro.isNotEmpty)
                          Text(
                            args.spec.intro,
                            style: AppTypography.bodySmall.copyWith(
                              color: p.textSecondary,
                            ),
                          ),
                        for (final f in args.spec.fields)
                          VisionFieldInput(
                            key: ValueKey(f.key),
                            field: f,
                            value: s.values[f.key] ?? '',
                            showError: s.showErrors,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            floatingActionButton: PlannerFloatingSave(
              label: args.spec.saveLabel,
              isLoading: s.status == VisionFormStatus.saving,
              onPressed: () => context.read<VisionFormBloc>().add(
                const VisionFormSubmitted(),
              ),
            ),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerFloat,
          ),
        ),
      ),
    );
  }
}
