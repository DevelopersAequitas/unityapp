part of '../peers_talk.dart';

extension _StagePeerView on _StageState {
  Widget peer(int i) {
    final who = role(i);
    final speaking = i == _me ? m.mic : i == r.host && !r.muted.contains(i);
    return InkWell(
      onTap: i == _me ? null : () => profile(i),
      child: SizedBox(
        width: 94,
        child: Column(
          children: [
            Stack(
              children: [
                _Face(i, size: 64, active: speaking),
                if (who != _Role.listener)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor: speaking
                          ? AppColor.success
                          : AppColor.lightTextSecondary,
                      child: Icon(
                        speaking ? Icons.graphic_eq : Icons.mic_off_outlined,
                        size: 20,
                        color: AppColor.white,
                      ),
                    ),
                  ),
              ],
            ),
            Text(
              _people[i].$1,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            Text(
              r.hands.contains(i)
                  ? 'Hand raised'
                  : switch (who) {
                      _Role.host => 'Host',
                      _Role.moderator => 'Moderator',
                      _Role.speaker => 'Speaker',
                      _Role.listener => i == _me ? 'Muted' : '',
                    },
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}
