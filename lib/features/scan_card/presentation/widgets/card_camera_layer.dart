import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../bloc/card_camera_cubit.dart';
import '../utils/card_camera.dart';
import 'card_camera_views.dart';
import 'card_viewfinder.dart';

/// What fills the card frame: the live camera, a spinner while it starts, or
/// a message with ways to carry on when it cannot be used.
class CardCameraLayer extends StatelessWidget {
  final CardCameraCubit camera;
  final Rect frame;
  final VoidCallback onGallery;

  const CardCameraLayer({
    super.key,
    required this.camera,
    required this.frame,
    required this.onGallery,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocBuilder<CardCameraCubit, CardCameraState>(
      builder: (context, cam) => switch (cam.status) {
        CardCameraStatus.ready => ClipPath(
          clipper: CardFrameClipper(frame),
          child: CardCameraPreview(camera: camera.camera),
        ),
        CardCameraStatus.starting => Center(
          child: CircularProgressIndicator(color: p.accent),
        ),
        CardCameraStatus.denied => CardCameraProblem(
          text:
              'Camera access is off. Allow it in Settings to scan a card, '
              'or choose a photo from your gallery.',
          primary: 'Open Settings',
          onPrimary: openAppSettings,
          onGallery: onGallery,
        ),
        CardCameraStatus.unavailable => CardCameraProblem(
          text: 'The camera could not start.',
          primary: 'Try again',
          onPrimary: camera.start,
          onGallery: onGallery,
        ),
      },
    );
  }
}
