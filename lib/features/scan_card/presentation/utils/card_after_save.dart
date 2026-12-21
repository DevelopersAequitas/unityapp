import '../../domain/entities/card_details.dart';
import 'card_follow_up.dart';

/// Creates the follow-up reminder, as a Peers Activity task.
typedef CardFollowUpTask =
    Future<void> Function(CardDetails card, String note, DateTime due);

/// Adds the contact to the phone's own contacts. True when it was added.
typedef CardPhoneSave = Future<bool> Function(CardDetails card);

/// Runs the optional steps after a contact is saved: the reminder and the
/// phone contact. The contact is already safe, so a failure here is only
/// reported. Returns what did not work, or null.
Future<String?> runCardAfterSave({
  required CardDetails details,
  required String note,
  required CardFollowUp followUp,
  required bool toPhone,
  required CardFollowUpTask followUpTask,
  required CardPhoneSave phoneSave,
}) async {
  final problems = <String>[];
  final due = followUp.dueFrom(DateTime.now());
  if (due != null) {
    try {
      await followUpTask(details, note, due);
    } catch (_) {
      problems.add('The follow-up reminder could not be created.');
    }
  }
  if (toPhone) {
    var ok = false;
    try {
      ok = await phoneSave(details);
    } catch (_) {
      ok = false;
    }
    if (!ok) problems.add('It was not added to your phone contacts.');
  }
  return problems.isEmpty ? null : problems.join(' ');
}
