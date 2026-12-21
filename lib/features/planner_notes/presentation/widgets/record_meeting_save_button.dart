import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/voice/voice_recorder_cubit.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../bloc/meeting_draft_cubit.dart';
import '../bloc/planner_note_editor_bloc.dart';
import '../bloc/planner_note_editor_event.dart';
import '../bloc/planner_note_editor_state.dart';
import '../utils/meeting_draft_sync.dart';

/// Save, in the app bar. Recordings still on the phone are uploaded first,
/// then the meeting is saved to Notes. If anything fails, the draft stays.
class RecordMeetingSaveButton extends StatefulWidget {
  const RecordMeetingSaveButton({super.key});

  @override
  State<RecordMeetingSaveButton> createState() =>
      _RecordMeetingSaveButtonState();
}

class _RecordMeetingSaveButtonState extends State<RecordMeetingSaveButton> {
  final ValueNotifier<bool> _uploading = ValueNotifier(false);

  @override
  void dispose() {
    _uploading.dispose();
    super.dispose();
  }

  Future<void> _save(BuildContext context) async {
    final bloc = context.read<PlannerNoteEditorBloc>();
    final draft = context.read<MeetingDraftCubit>();
    _uploading.value = true;
    final bool sent;
    try {
      sent = await draft.uploadPending();
    } finally {
      _uploading.value = false;
    }
    if (!sent) {
      if (context.mounted) {
        AppSnackBar.showError(
          context,
          'Could not upload the recording. Your draft is safe. Try again.',
        );
      }
      return;
    }
    // The note gets every uploaded recording before it is saved.
    MeetingDraftSync.apply(bloc, draft.state);
    await Future<void>.delayed(Duration.zero);
    bloc.add(const PlannerNoteSubmitted());
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final recording = context.select<VoiceRecorderCubit, bool>(
      (c) => c.state.isActive,
    );
    return BlocBuilder<PlannerNoteEditorBloc, PlannerNoteEditorState>(
      buildWhen: (a, b) =>
          a.status != b.status || a.isUploading != b.isUploading,
      builder: (context, s) => ValueListenableBuilder<bool>(
        valueListenable: _uploading,
        builder: (context, uploading, _) {
          final busy =
              uploading ||
              s.isUploading ||
              s.status == PlannerNoteEditorStatus.saving;
          if (busy) {
            return SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: p.accent,
                  ),
                ),
              ),
            );
          }
          return TextButton(
            // Stop the recording first, so nothing is left running.
            onPressed: recording ? null : () => _save(context),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text(
              'Save',
              style: AppTypography.bodyLarge.copyWith(
                color: recording ? p.textDisabled : p.accent,
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        },
      ),
    );
  }
}
