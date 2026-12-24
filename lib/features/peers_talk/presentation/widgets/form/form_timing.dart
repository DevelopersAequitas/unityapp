import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/discussion_form_bloc.dart';
import '../../bloc/discussion_form_event.dart';
import '../../bloc/discussion_form_state.dart';
import '../../discussion_sheet.dart';
import 'duration_sheet.dart';
import 'timing_button.dart';

class FormTiming extends StatelessWidget {
  const FormTiming(this.state, {super.key});
  final DiscussionFormState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<DiscussionFormBloc>();
    final date = state.draft.startsAt;
    final minutes = state.draft.durationMinutes;
    return Column(
      children: [
        const SizedBox(height: 8),
        TimingButton(
          icon: Icons.timer_outlined,
          label: 'How long?',
          value: durationLabel(minutes),
          trailing: Icons.expand_more_rounded,
          onPressed: () async {
            final choice = await showDurationSheet(context, minutes);
            if (choice != null && !bloc.isClosed) {
              bloc.add(FormDurationSelected(choice.minutes));
            }
          },
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TimingButton(
                icon: Icons.schedule_rounded,
                label: 'Plan for later',
                value: date == null
                    ? 'Choose date and time'
                    : '${MaterialLocalizations.of(context).formatMediumDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}',
                trailing: Icons.chevron_right_rounded,
                onPressed: () async {
                  final choice = await discussionSchedule(context, date);
                  if (choice != null && !bloc.isClosed) {
                    bloc.add(FormDateSelected(choice));
                  }
                },
              ),
            ),
            if (date != null) ...[
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Clear scheduled time',
                onPressed: () => bloc.add(const FormDateSelected(null)),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
