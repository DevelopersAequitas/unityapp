import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../utils/card_camera.dart';

enum CardCameraStatus { starting, ready, denied, unavailable }

class CardCameraState extends Equatable {
  final CardCameraStatus status;
  final bool torchOn;

  /// True while a photo is being taken or read. A second one cannot start.
  final bool isBusy;

  const CardCameraState({
    this.status = CardCameraStatus.starting,
    this.torchOn = false,
    this.isBusy = false,
  });

  CardCameraState copyWith({
    CardCameraStatus? status,
    bool? torchOn,
    bool? isBusy,
  }) => CardCameraState(
    status: status ?? this.status,
    torchOn: torchOn ?? this.torchOn,
    isBusy: isBusy ?? this.isBusy,
  );

  @override
  List<Object?> get props => [status, torchOn, isBusy];
}

/// Starts the camera, switches the torch and takes one photo at a time.
class CardCameraCubit extends Cubit<CardCameraState> {
  final CardCamera camera;

  CardCameraCubit(this.camera) : super(const CardCameraState());

  Future<void>? _starting;

  /// Starts the camera. A second call while one is running joins it, because
  /// two starts at once make the phone refuse both. That happens when the app
  /// is opened from a widget: the screen starts the camera and, a moment
  /// later, the app reports that it is in the foreground.
  Future<void> start() =>
      _starting ??= _start().whenComplete(() => _starting = null);

  Future<void> _start() async {
    emit(const CardCameraState());
    final result = await camera.start();
    if (isClosed) return;
    emit(
      CardCameraState(
        status: switch (result) {
          CardCameraStart.started => CardCameraStatus.ready,
          CardCameraStart.denied => CardCameraStatus.denied,
          CardCameraStart.unavailable => CardCameraStatus.unavailable,
        },
      ),
    );
  }

  Future<void> toggleTorch() async {
    if (state.status != CardCameraStatus.ready) return;
    final next = !state.torchOn;
    try {
      await camera.setTorch(next);
      emit(state.copyWith(torchOn: next));
    } catch (_) {
      // A camera with no torch simply stays off.
    }
  }

  /// Takes a photo and returns its path, or null if one is already being
  /// taken or the camera failed. Call [release] when the photo has been read.
  Future<String?> capture() async {
    if (state.status != CardCameraStatus.ready || state.isBusy) return null;
    emit(state.copyWith(isBusy: true));
    try {
      return await camera.takePicture();
    } catch (_) {
      if (!isClosed) emit(state.copyWith(isBusy: false));
      return null;
    }
  }

  /// Frees the camera while the app is in the background.
  Future<void> pause() async {
    if (state.status != CardCameraStatus.ready) return;
    await camera.dispose();
    if (!isClosed) emit(const CardCameraState());
  }

  /// Lets the next photo be taken.
  void release() {
    if (!isClosed) emit(state.copyWith(isBusy: false));
  }

  @override
  Future<void> close() async {
    await camera.dispose();
    return super.close();
  }
}
