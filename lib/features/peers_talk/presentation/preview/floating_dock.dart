part of '../peers_talk.dart';

extension _FloatingDock on _SessionState {
  Widget floatingDock() => ListenableBuilder(
    listenable: live ?? model,
    builder: (context, _) {
      final roomName = live?.name ?? model.active?.name;
      if (!(live?.mini ?? model.mini) ||
          roomName == null ||
          MediaQuery.viewInsetsOf(context).bottom > 0) {
        return const SizedBox.shrink();
      }
      return SafeArea(
        minimum: const EdgeInsets.all(8),
        child: LayoutBuilder(
          builder: (context, box) {
            final width = math.min(
              _Dock.widthFor(context, hasMic: live?.canSpeak == true),
              box.maxWidth,
            );
            final height = _Dock.heightFor(context, roomName);
            final dx = math.max(0.0, box.maxWidth - width);
            final dy = math.max(0.0, box.maxHeight - height);
            return ValueListenableBuilder<Offset?>(
              valueListenable: position,
              builder: (context, value, _) {
                // Starts on the left, clear of Create a Post on Home.
                final x = (value?.dx ?? 0).clamp(0.0, dx).toDouble();
                final y = (value?.dy ?? dy - 92).clamp(0.0, dy).toDouble();
                return Stack(
                  children: [
                    Positioned(
                      left: x,
                      top: y,
                      width: width,
                      height: height,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanUpdate: (event) {
                          final current = position.value ?? Offset(x, y);
                          position.value = Offset(
                            (current.dx.clamp(0.0, dx) + event.delta.dx)
                                .clamp(0.0, dx)
                                .toDouble(),
                            (current.dy.clamp(0.0, dy) + event.delta.dy)
                                .clamp(0.0, dy)
                                .toDouble(),
                          );
                        },
                        child: _Dock(
                          model,
                          navigator: widget.navigator,
                          live: live,
                          handsBloc: raisedHands,
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      );
    },
  );
}
