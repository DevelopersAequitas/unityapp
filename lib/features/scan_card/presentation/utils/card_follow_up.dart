/// When to be reminded to follow up with a new contact.
enum CardFollowUp {
  none('None'),
  tomorrow('Tomorrow'),
  threeDays('In 3 days'),
  nextWeek('Next week');

  final String label;

  const CardFollowUp(this.label);

  /// The day to be reminded, counted from [now], or null for no reminder.
  DateTime? dueFrom(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return switch (this) {
      CardFollowUp.none => null,
      CardFollowUp.tomorrow => today.add(const Duration(days: 1)),
      CardFollowUp.threeDays => today.add(const Duration(days: 3)),
      CardFollowUp.nextWeek => today.add(const Duration(days: 7)),
    };
  }
}
