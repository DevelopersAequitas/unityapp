import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/scanned_card.dart';
import '../bloc/card_camera_cubit.dart';
import '../bloc/card_read_cubit.dart';
import '../utils/card_camera.dart';
import '../utils/card_photo_cropper.dart';
import '../utils/card_review_flow.dart';
import 'card_camera_layer.dart';
import 'card_scan_controls.dart';
import 'card_scan_flow.dart';
import 'card_scan_overlay.dart';
import 'card_viewfinder.dart';

/// Business Card mode of Smart Connect. The screen is plain and the camera
/// shows only inside the card frame; Capture keeps exactly that part of the
/// picture. Capture is always by the member's own press.
class CardScanPane extends StatefulWidget {
  /// Called when a contact was saved. Without it the screen closes instead.
  final VoidCallback? onSaved;

  const CardScanPane({super.key, this.onSaved});

  @override
  State<CardScanPane> createState() => _CardScanPaneState();
}

class _CardScanPaneState extends State<CardScanPane>
    with WidgetsBindingObserver {
  static const double _controls = 200;

  late final CardCameraCubit _camera;
  late final CardReadCubit _read;

  /// The photo being read, kept until it has been read, so a failed read can
  /// be tried again without taking the photo again.
  String? _pendingPath;

  /// Where the frame sits on screen, kept so Capture can crop to it.
  Size _pane = Size.zero;
  Rect _frame = Rect.zero;

  @override
  void initState() {
    super.initState();
    _camera = CardCameraCubit(DeviceCardCamera())..start();
    _read = CardReadCubit(
      context.read<AppDependencies>().scanCard.readCardPhoto,
    );
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // A screen covered by another one leaves the camera to the top screen.
      final onTop = ModalRoute.of(context)?.isCurrent ?? true;
      if (onTop && _camera.state.status == CardCameraStatus.starting) {
        _camera.start();
      }
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _camera.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera.close();
    _read.close();
    super.dispose();
  }

  /// Takes the photo and keeps only what was inside the frame.
  Future<void> _capture() async {
    final timer = Stopwatch()..start();
    final raw = await _camera.capture();
    if (raw == null || !mounted) return;
    final captureMs = timer.elapsedMilliseconds;
    try {
      final cropped = await CardPhotoCropper.crop(
        raw,
        frame: _frame,
        pane: _pane,
        preview: _camera.camera.previewSize,
      );
      if (cropped != raw) File(raw).delete().ignore();
      if (!mounted) return;
      debugPrint('[CardScan] Capture ${captureMs}ms, '
          'prepare ${timer.elapsedMilliseconds - captureMs}ms');
      await _process(cropped);
    } finally {
      if (mounted && _camera.state.isBusy) _camera.release();
    }
  }

  Future<void> _gallery() async {
    final path = await CardScanFlow.pickFromGallery();
    if (mounted && path != null) await _process(path);
  }

  /// Reads a photo, then opens the review. A problem stays on this screen with
  /// ways to recover.
  Future<void> _process(String path) async {
    _pendingPath = path;
    final timer = Stopwatch()..start();
    final scanned = await _read.read(path);
    debugPrint('[CardScan] Read ${timer.elapsedMilliseconds}ms');
    if (!mounted) return;
    if (scanned == null) {
      _camera.release();
      return;
    }
    await _openReview(path, scanned);
  }

  /// Back to a live camera, for another photo.
  void _retake() {
    _read.reset();
    _camera.release();
  }

  Future<void> _openReview(String? path, ScannedCard scanned) async {
    final CardReviewResult? result;
    try {
      result = await CardScanFlow.review(context, path, scanned);
    } catch (error, stack) {
      debugPrint('[CardScan] Could not open review: $error\n$stack');
      if (mounted) {
        _retake();
        AppSnackBar.showError(context, 'Could not open card review. Try again.');
      }
      return;
    }
    if (!mounted) return;
    // Back to a clean camera, in the same mode, for the next card.
    _retake();
    if (result != null) {
      CardScanFlow.leave(context, result, onSaved: widget.onSaved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _camera),
        BlocProvider.value(value: _read),
      ],
      child: LayoutBuilder(
        builder: (context, c) {
          _pane = Size(c.maxWidth, c.maxHeight);
          _frame = CardViewfinder.frameFor(
            _pane,
            topInset: 8,
            bottomInset: _controls,
          );
          return ColoredBox(
            color: p.background,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CardCameraLayer(
                  camera: _camera,
                  frame: _frame,
                  onGallery: _gallery,
                ),
                CardViewfinder(topInset: 8, bottomInset: _controls),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: CardScanControls(
                    onCapture: _capture,
                    onGallery: _gallery,
                  ),
                ),
                BlocBuilder<CardReadCubit, CardReadState>(
                  builder: (context, s) => CardScanOverlay(
                    state: s,
                    imagePath: _pendingPath,
                    onTryAgain: () {
                      final path = _pendingPath;
                      // The same photo is read again.
                      if (path != null) _process(path);
                    },
                    onRetake: _retake,
                    onTypeIn: () {
                      _retake();
                      _openReview(null, ScannedCard.empty);
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
