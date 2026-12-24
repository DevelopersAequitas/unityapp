part of '../live_rooms.dart';

Route<void>? _roomsRoute, _stageRoute;

/// Goes back to [open] when it is still there, so a double tap, a notification
/// or the mini player never puts a second copy on top.
bool _returnTo(NavigatorState nav, Route<void>? open) {
  if (open == null || !open.isActive || open.navigator != nav) return false;
  nav.popUntil((route) => route == open);
  return true;
}

/// Opens the list of discussions, or brings back the one already open and shows
/// what [screen] was asked to show.
void openLiveRooms(NavigatorState nav, LiveRooms screen) {
  if (_returnTo(nav, _roomsRoute)) {
    _LiveRoomsState.current?.show(screen);
    return;
  }
  final route = MaterialPageRoute<void>(builder: (_) => screen);
  _roomsRoute = route;
  nav.push(route);
}

void openLiveRoom(
  NavigatorState nav,
  TalkSession talk,
  RaisedHandsBloc handsBloc,
) {
  if (talk.room == null) return;
  final open = _stageRoute;
  // A stage left over from an earlier discussion is not the same screen.
  if (_LiveStageState.openSession == talk.session && _returnTo(nav, open)) {
    talk.minimize(false);
    return;
  }
  talk.minimize(false);
  final route = MaterialPageRoute<void>(
    builder: (_) => _LiveStage(talk, handsBloc),
  );
  _stageRoute = route;
  _LiveStageState.openSession = talk.session;
  nav.push(route);
}

String _message(Object e) =>
    e is TalkError ? e.message : 'That didn’t work. Try again.';
