part of '../live_rooms.dart';

void openLiveRoom(
  NavigatorState nav,
  TalkSession talk,
  RaisedHandsBloc handsBloc,
) {
  if (talk.room == null) return;
  talk.minimize(false);
  nav.push(
    MaterialPageRoute<void>(builder: (_) => _LiveStage(talk, handsBloc)),
  );
}

String _message(Object e) =>
    e is TalkError ? e.message : 'That didn’t work. Try again.';
