/// A widget that can be put on the phone's home screen.
class HomeWidgetOption {
  /// What the Android side calls it: scan_card, record_meeting, todo or near_me.
  final String id;
  final String title;
  final String description;

  const HomeWidgetOption({
    required this.id,
    required this.title,
    required this.description,
  });

  /// The name of the widget with this id.
  static String titleOf(String id) =>
      all.firstWhere((o) => o.id == id, orElse: () => all.first).title;

  static const List<HomeWidgetOption> all = [
    HomeWidgetOption(
      id: 'scan_card',
      title: 'Scan Card',
      description: 'One tap to scan a QR code or a business card.',
    ),
    HomeWidgetOption(
      id: 'record_meeting',
      title: 'Record Meeting',
      description: 'One tap to start recording a meeting.',
    ),
    HomeWidgetOption(
      id: 'todo',
      title: 'To-do list',
      description: 'One tap to open your to-do list.',
    ),
    HomeWidgetOption(
      id: 'near_me',
      title: 'Near Me',
      description: 'One tap to find peers near you.',
    ),
  ];
}
