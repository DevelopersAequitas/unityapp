import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_person_entity.dart';
import '../../bloc/planner_manual_person_cubit.dart';
import '../../utils/planner_palette.dart';
import '../planner_primary_button.dart';
import 'planner_field_label.dart';
import 'planner_text_inputs.dart';

/// Name, phone and company typed by hand. Only the name is required.
class PlannerManualPersonSheet extends StatelessWidget {
  const PlannerManualPersonSheet({super.key});

  static Future<PlannerPersonEntity?> show(BuildContext context) {
    return showModalBottomSheet<PlannerPersonEntity>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => BlocProvider(
        create: (_) => PlannerManualPersonCubit(),
        child: const PlannerManualPersonSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final cubit = context.read<PlannerManualPersonCubit>();
    final style = AppTypography.bodyLarge.copyWith(color: p.textPrimary);
    return BlocBuilder<PlannerManualPersonCubit, PlannerManualPersonState>(
      buildWhen: (a, b) => a.showError != b.showError,
      builder: (context, s) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Add a person',
              style: style.copyWith(fontWeight: FontWeight.w500),
            ),
            const PlannerFieldLabel('Name *'),
            TextField(
              style: style,
              textCapitalization: TextCapitalization.words,
              decoration: plannerInputDecoration(
                p,
                hint: 'Rajesh Patel',
                error: s.showError ? 'Add a name' : null,
              ),
              onChanged: cubit.nameChanged,
            ),
            const PlannerFieldLabel('Phone'),
            TextField(
              style: style,
              keyboardType: TextInputType.phone,
              decoration: plannerInputDecoration(p, hint: 'Optional'),
              onChanged: cubit.phoneChanged,
            ),
            const PlannerFieldLabel('Business'),
            TextField(
              style: style,
              textCapitalization: TextCapitalization.words,
              decoration: plannerInputDecoration(p, hint: 'ABC Industries'),
              onChanged: cubit.companyChanged,
            ),
            const SizedBox(height: 16),
            PlannerPrimaryButton(
              label: 'Link person',
              onPressed: () {
                final person = cubit.submit();
                if (person != null) Navigator.pop(context, person);
              },
            ),
          ],
        ),
      ),
    );
  }
}
