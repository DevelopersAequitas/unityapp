import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../activity_planner/presentation/utils/planner_surfaces.dart';
import '../../../activity_planner/presentation/widgets/editor/planner_section_card.dart';
import '../../domain/entities/business_card_entity.dart';
import '../bloc/card_actions_cubit.dart';
import '../utils/card_actions.dart';
import '../utils/card_confirm.dart';
import '../utils/card_image_capture.dart';
import '../widgets/business_card_view.dart';
import '../widgets/card_note_pad.dart';
import '../widgets/card_action_bar.dart';

/// A card saved from someone else: how to reach them, a private note, and
/// removal. Pops with true when the card was deleted or its note changed.
class CardDetailScreen extends StatefulWidget {
  final BusinessCardEntity card;

  const CardDetailScreen({super.key, required this.card});

  @override
  State<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends State<CardDetailScreen> {
  late final TextEditingController _note;
  final CardImageController _picture = CardImageController();
  bool _noteChanged = false;

  @override
  void initState() {
    super.initState();
    _note = TextEditingController(text: widget.card.note);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _delete(BuildContext context) async {
    final cubit = context.read<CardActionsCubit>();
    final ok = await CardConfirm.delete(
      context,
      body:
          'It is removed from your Saved list. Your phone contacts are not touched.',
    );
    if (ok) cubit.deleteSaved(widget.card.id);
  }

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>().scanCard;
    final p = PlannerPalette.of(context);
    final card = widget.card;
    return BlocProvider(
      create: (_) => CardActionsCubit(
        deleteMine: deps.deleteMyCard,
        deleteSaved: deps.deleteSaved,
        updateNote: deps.updateNote,
      ),
      child: BlocConsumer<CardActionsCubit, CardActionState>(
        listener: (context, s) {
          if (s.deleted) Navigator.pop(context, true);
          if (s.message != null) {
            _noteChanged = true;
            AppSnackBar.showSuccess(context, s.message!);
          }
          if (s.error != null) AppSnackBar.showError(context, s.error!);
        },
        builder: (context, s) => PopScope<bool>(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) Navigator.pop(context, _noteChanged);
          },
          child: PlannerBackdrop(
            child: Scaffold(
              backgroundColor: AppColor.transparent,
              appBar: AppCommonBar(title: 'Card', showBack: true),
              body: ResponsiveContainer(
                maxWidth: 640,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    CardImageBoundary(
                      controller: _picture,
                      child: BusinessCardView(details: card.details),
                    ),
                    CardActionBar(card: card),
                    CardNotePad(
                      controller: _note,
                      isBusy: s.isBusy,
                      onSave: () => context.read<CardActionsCubit>().saveNote(
                        card.id,
                        _note.text,
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          CardActions.shareWithPicture(card, _picture),
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      child: Text(
                        'Share this card',
                        style: AppTypography.bodyLarge.copyWith(
                          color: p.accent,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _delete(context),
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      child: Text(
                        'Delete card',
                        style: AppTypography.bodyLarge.copyWith(
                          color: p.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
