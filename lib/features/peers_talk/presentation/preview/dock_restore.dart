part of '../peers_talk.dart';

extension _DockRestore on _Dock {
  void restore(BuildContext context, _Room? room) {
    final nav = navigator == null
        ? Navigator.of(context)
        : navigator!.currentState;
    if (nav != null && live != null) {
      openLiveRoom(nav, live!, handsBloc!);
      return;
    }
    if (nav != null && room != null && model.active == room) {
      _open(nav, model, room);
    }
  }
}
