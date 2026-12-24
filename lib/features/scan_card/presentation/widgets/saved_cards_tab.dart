import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../activity_planner/presentation/widgets/planner_empty_state.dart';
import '../../../activity_planner/presentation/widgets/planner_skeleton_list.dart';
import '../bloc/saved_cards_cubit.dart';
import '../utils/card_flow.dart';
import 'card_list_tile.dart';

/// Cards collected from other people: search, the list, and a way to add one
/// by hand.
class SavedCardsTab extends StatelessWidget {
  final VoidCallback onScanCard;

  const SavedCardsTab({super.key, required this.onScanCard});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final cubit = context.read<SavedCardsCubit>();
    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(top: 4, right: 8),
            child: TextButton.icon(
              onPressed: () => CardFlow.addContact(context),
              icon: Icon(Icons.edit_outlined, size: 20, color: p.accent),
              label: Text(
                'Add a card by hand',
                style: AppTypography.bodySmall.copyWith(color: p.accent),
              ),
            ),
          ),
        ),
        Expanded(
          child: BlocBuilder<SavedCardsCubit, CardsState>(
            builder: (context, s) {
              if (s.status == CardsStatus.loading) {
                return const PlannerSkeletonList();
              }
              if (s.status == CardsStatus.failed) {
                return AppErrorView(
                  message: s.error,
                  screenName: 'Scan Card saved cards',
                  onRetry: cubit.load,
                );
              }
              if (s.cards.isEmpty) {
                return PlannerEmptyState(
                  icon: Icons.contacts_outlined,
                  message: s.query.isEmpty
                      ? 'No cards yet. Scan a card to keep it here.'
                      : 'No cards match your search.',
                  actionLabel: 'Scan a card',
                  onAction: onScanCard,
                );
              }
              return RefreshIndicator(
                onRefresh: cubit.load,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  itemCount: s.cards.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) => CardListTile(
                    card: s.cards[i],
                    onTap: () => CardFlow.openSaved(context, s.cards[i]),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
