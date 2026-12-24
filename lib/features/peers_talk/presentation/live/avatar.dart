part of '../live_rooms.dart';

class _Avatar extends StatelessWidget {
  const _Avatar(this.user, {this.radius = 24});
  final double radius;
  final Json user;
  @override
  Widget build(BuildContext context) {
    final url = Uri.tryParse(user['profile_photo_url']?.toString() ?? '');
    final name = user['display_name']?.toString().trim() ?? '';
    return CircleAvatar(
      radius: radius,
      foregroundImage: url?.scheme == 'https'
          ? NetworkImage(url.toString())
          : null,
      child: Text(name.isEmpty ? '?' : name.characters.first),
    );
  }
}

class _RoomCountdown extends StatefulWidget {
  const _RoomCountdown(this.end);
  final DateTime end;
  @override
  State<_RoomCountdown> createState() => _RoomCountdownState();
}

class _RoomCountdownState extends State<_RoomCountdown> {
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds =
        (widget.end.difference(DateTime.now()).inMilliseconds / 1000).ceil();
    final warning = seconds <= 300;
    String two(int n) => n.toString().padLeft(2, '0');
    final clock = [
      if (seconds >= 3600) two(seconds ~/ 3600),
      two(seconds ~/ 60 % 60),
      two(seconds % 60),
    ].join(':');
    return Text(
      seconds <= 0
          ? 'GD ending…'
          : warning
          ? 'Ending soon · $clock left'
          : '$clock left',
      style: TextStyle(
        color: warning ? AppColor.primaryPink : null,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
