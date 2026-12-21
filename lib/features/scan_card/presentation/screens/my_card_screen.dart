import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../activity_planner/presentation/utils/planner_surfaces.dart';
import '../../domain/entities/business_card_entity.dart';
import '../bloc/card_actions_cubit.dart';
import '../utils/card_confirm.dart';
import '../utils/card_image_capture.dart';
import '../utils/peers_global_card.dart';
import '../widgets/business_card_view.dart';
import '../widgets/my_card_share_buttons.dart';
import '../widgets/card_qr.dart';
import 'card_editor_screen.dart';

/// One of the member's own cards, ready to hand out: the QR code, a link to
/// share, and editing. Pops with true when the card changed or was deleted.
class MyCardScreen extends StatefulWidget {
  final BusinessCardEntity card;

  const MyCardScreen({super.key, required this.card});

  @override
  State<MyCardScreen> createState() => _MyCardScreenState();
}

class _MyCardScreenState extends State<MyCardScreen> {
  final CardImageController _picture = CardImageController();
  final CardImageController _qrPicture = CardImageController();

  BusinessCardEntity get card => widget.card;
  bool get _isPeers => PeersGlobalCard.isPeers(card);

  Future<void> _edit(BuildContext context) async {
    final done = await Navigator.pushNamed<bool>(
      context,
      AppRoutes.scanCardEditor,
      arguments: CardEditorArgs(isMine: true, card: card),
    );
    if (done == true && context.mounted) Navigator.pop(context, true);
  }

  Future<void> _delete(BuildContext context) async {
    final cubit = context.read<CardActionsCubit>();
    final ok = await CardConfirm.delete(
      context,
      body: 'The QR code on this card stops working.',
    );
    if (ok) cubit.deleteMine(card.id);
  }

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>().scanCard;
    final p = PlannerPalette.of(context);
    return BlocProvider(
      create: (_) => CardActionsCubit(
        deleteMine: deps.deleteMyCard,
        deleteSaved: deps.deleteSaved,
        updateNote: deps.updateNote,
      ),
      child: BlocConsumer<CardActionsCubit, CardActionState>(
        listener: (context, s) {
          if (s.deleted) Navigator.pop(context, true);
          if (s.error != null) AppSnackBar.showError(context, s.error!);
        },
        builder: (context, s) => PlannerBackdrop(
          child: Scaffold(
            backgroundColor: AppColor.transparent,
            appBar: AppCommonBar(
              title: _isPeers ? 'Peers Global card' : 'My card',
              showBack: true,
            ),
            body: ResponsiveContainer(
              maxWidth: 640,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  CardImageBoundary(
                    controller: _picture,
                    child: BusinessCardView(
                      details: card.details,
                      qrData: card.shareUrl,
                      qrCode: PeersGlobalCard.codeOf(card),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: CardImageBoundary(
                      controller: _qrPicture,
                      child: CardQr(data: card.shareUrl),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isPeers
                        ? 'Let someone scan this in Peers, or with their '
                              'phone camera. They join Peers through your '
                              'invite and can save your card.'
                        : 'Let someone scan this with their phone camera. '
                              'They see your card and can save it, even '
                              'without the app.',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySmall.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  MyCardShareButtons(
                    card: card,
                    cardPicture: _picture,
                    qrPicture: _qrPicture,
                    isBusy: s.isBusy,
                  ),
                  const SizedBox(height: 8),
                  _Link(
                    label: 'Copy link',
                    color: p.accent,
                    onTap: () async {
                      await Clipboard.setData(
                        ClipboardData(text: card.shareUrl),
                      );
                      if (context.mounted) {
                        AppSnackBar.showSuccess(context, 'Link copied');
                      }
                    },
                  ),
                  if (!_isPeers) ...[
                    _Link(
                      label: 'Edit card',
                      color: p.accent,
                      onTap: () => _edit(context),
                    ),
                    _Link(
                      label: 'Delete card',
                      color: p.danger,
                      onTap: () => _delete(context),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _Link({required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(minimumSize: const Size.fromHeight(44)),
      child: Text(label, style: AppTypography.bodyLarge.copyWith(color: color)),
    );
  }
}
