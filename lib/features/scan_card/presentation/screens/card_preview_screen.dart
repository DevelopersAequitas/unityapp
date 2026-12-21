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
import '../../../activity_planner/presentation/widgets/planner_empty_state.dart';
import '../../../activity_planner/presentation/widgets/planner_floating_save.dart';
import '../../domain/entities/business_card_entity.dart';
import '../bloc/card_preview_cubit.dart';
import '../widgets/business_card_view.dart';
import '../widgets/card_duplicate_dialog.dart';

/// What a scanned code holds, before it is saved. Pops with true once saved.
/// [raw] is the text of the QR code, or a link the member opened.
class CardPreviewScreen extends StatelessWidget {
  final String raw;

  const CardPreviewScreen({super.key, required this.raw});

  /// The card repeats one already saved: keep both, replace it, or cancel.
  Future<void> _askAboutDuplicate(
    BuildContext context,
    BusinessCardEntity existing,
  ) async {
    final cubit = context.read<CardPreviewCubit>();
    final choice = await CardDuplicateDialog.show(context, existing);
    switch (choice) {
      case CardDuplicateChoice.keepBoth:
        cubit
          ..dismissDuplicate()
          ..save(force: true);
      case CardDuplicateChoice.replace:
        cubit
          ..dismissDuplicate()
          ..replace();
      case null:
        cubit.dismissDuplicate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>().scanCard;
    final p = PlannerPalette.of(context);
    return BlocProvider(
      create: (_) => CardPreviewCubit(
        resolveCard: deps.resolveCard,
        saveScanned: deps.saveScanned,
        saveManual: deps.saveManual,
        findDuplicate: deps.findDuplicate,
        deleteSaved: deps.deleteSaved,
      )..start(raw),
      child: BlocConsumer<CardPreviewCubit, CardPreviewState>(
        listenWhen: (a, b) => a.status != b.status || a.error != b.error,
        listener: (context, s) {
          if (s.status == CardPreviewStatus.saved) {
            AppSnackBar.showSuccess(context, 'Card saved');
            Navigator.pop(context, true);
          } else if (s.status == CardPreviewStatus.ready && s.error != null) {
            AppSnackBar.showError(context, s.error!);
          } else if (s.status == CardPreviewStatus.duplicate) {
            _askAboutDuplicate(context, s.existing!);
          }
        },
        builder: (context, s) {
          final card = s.card;
          return PlannerBackdrop(
            child: Scaffold(
              backgroundColor: AppColor.transparent,
              appBar: AppCommonBar(title: 'Scanned card', showBack: true),
              floatingActionButtonLocation:
                  FloatingActionButtonLocation.centerFloat,
              floatingActionButton: card == null
                  ? null
                  : PlannerFloatingSave(
                      label: card.isMine ? 'This is your card' : 'Save card',
                      isLoading: s.status == CardPreviewStatus.saving,
                      onPressed: card.isMine
                          ? null
                          : context.read<CardPreviewCubit>().save,
                    ),
              body: ResponsiveContainer(
                maxWidth: 640,
                child: switch (s.status) {
                  CardPreviewStatus.loading => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  CardPreviewStatus.failed => PlannerEmptyState(
                    icon: Icons.qr_code_scanner,
                    message: s.error ?? 'This code could not be read.',
                    actionLabel: 'Scan again',
                    onAction: () => Navigator.pop(context),
                  ),
                  _ => ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
                    children: [
                      BusinessCardView(details: card!.details),
                      const SizedBox(height: 16),
                      Text(
                        card.isMine
                            ? 'This is one of your own cards.'
                            : 'Saving adds this card to your Saved list. You '
                                  'can add it to your phone contacts from there.',
                        style: AppTypography.bodySmall.copyWith(
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
