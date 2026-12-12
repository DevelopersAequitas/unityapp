import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:unity_app/core/di/app_dependencies.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/widgets/app_snack_bar.dart';
import '../../../../../core/widgets/primary_pill_button.dart';
import '../../../../profile/domain/entities/profile_entity.dart';
import '../../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../../profile/presentation/bloc/profile_state.dart';
import '../../utils/speed_networking_summary_share_helper.dart';
import 'creative/congrats_creative_card.dart';
import 'speed_networking_summary_rewards_row.dart';

/// Celebration creative, its Share action and the session rewards. Stateful
/// only to own the capture [GlobalKey]; profile comes from [ProfileBloc].
class SpeedNetworkingSummaryShareSection extends StatefulWidget {
  final String eventId;
  final int meetingsCount;
  final int impactCount;
  final String formattedCoins;

  const SpeedNetworkingSummaryShareSection({
    super.key,
    this.eventId = '',
    required this.meetingsCount,
    required this.impactCount,
    required this.formattedCoins,
  });

  @override
  State<SpeedNetworkingSummaryShareSection> createState() =>
      _SpeedNetworkingSummaryShareSectionState();
}

class _SpeedNetworkingSummaryShareSectionState
    extends State<SpeedNetworkingSummaryShareSection> {
  final GlobalKey _cardKey = GlobalKey();
  bool _sharing = false;
  bool _creativeUploaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _uploadCreativeSilently();
    });
  }

  Future<void> _uploadCreativeSilently() async {
    if (!mounted || widget.meetingsCount <= 0 || _creativeUploaded || widget.eventId.trim().isEmpty) return;
    _creativeUploaded = true;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();

      final formData = FormData.fromMap({
        'creative_image': MultipartFile.fromBytes(
          bytes,
          filename: 'speed_networking_scorecard.png',
        ),
        'p2p_count': widget.meetingsCount,
      });

      final dioClient = context.read<AppDependencies>().dioClient;
      await dioClient.dio.post(
        '/speed-networking/events/${widget.eventId.trim()}/creative',
        data: formData,
      );
    } catch (_) {
      // Silent background upload; never block summary UI.
    }
  }

  /// Optional so the summary still renders where no provider exists (tests).
  ProfileBloc? get _profileBloc {
    try {
      return context.read<ProfileBloc>();
    } catch (_) {
      return null;
    }
  }

  Future<void> _share(ProfileEntity? profile) async {
    if (_sharing) return;
    _sharing = true;
    try {
      await SpeedNetworkingSummaryShareHelper.share(
        cardKey: _cardKey,
        profile: profile,
        meetingsCount: widget.meetingsCount,
      );
    } catch (_) {
      if (mounted) AppSnackBar.showError(context, 'Unable to share right now.');
    } finally {
      _sharing = false;
    }
  }

  Widget _content(ProfileEntity? profile) => Column(
    children: [
      if (widget.meetingsCount > 0) ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: FittedBox(
            fit: BoxFit.fitWidth,
            child: RepaintBoundary(
              key: _cardKey,
              child: CongratsCreativeCard(
                profile: profile,
                meetingsCount: widget.meetingsCount,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        PrimaryPillButton(
          label: 'Share',
          icon: const Icon(
            Icons.ios_share_outlined,
            size: 20,
            color: AppColor.white,
          ),
          height: 48,
          onPressed: () => _share(profile),
        ),
        const SizedBox(height: 12),
      ],
      SpeedNetworkingSummaryRewardsRow(
        impactCount: widget.impactCount,
        formattedCoins: widget.formattedCoins,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final bloc = _profileBloc;
    if (bloc == null) return _content(null);
    return BlocBuilder<ProfileBloc, ProfileState>(
      bloc: bloc,
      buildWhen: (a, b) => a.profile != b.profile,
      builder: (_, state) => _content(state.profile),
    );
  }
}
