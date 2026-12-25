part of '../live_rooms.dart';

/// What was just said in the chat, over the controls.
class _StageMessages extends StatelessWidget {
  const _StageMessages(this.talk);
  final TalkSession talk;

  @override
  Widget build(BuildContext context) {
    final fits = MediaQuery.sizeOf(context).height < 480 ? 1 : 2;
    // Newest at the bottom, like the chat itself.
    final shown = talk.latestMessages.take(fits).toList().reversed;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    return AnimatedSize(
      duration: duration,
      curve: Curves.easeInOut,
      alignment: Alignment.bottomCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: double.infinity),
          for (final message in shown)
            TweenAnimationBuilder<double>(
              key: ValueKey(message['id']),
              tween: Tween(begin: 0, end: 1),
              duration: duration,
              curve: Curves.easeInOut,
              builder: (_, value, child) => Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, 16 * (1 - value)),
                  child: child,
                ),
              ),
              child: _line(message),
            ),
        ],
      ),
    );
  }

  Widget _line(Json message) {
    final user = message['user'];
    final sender = user is Json ? user : const <String, dynamic>{};
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ChatLine(
        author: talk.isMine(message)
            ? 'You'
            : sender['display_name']?.toString() ?? 'Peer',
        photoUrl: sender['profile_photo_url']?.toString(),
        text: message['content']?.toString() ?? '',
        maxLines: 2,
      ),
    );
  }
}
