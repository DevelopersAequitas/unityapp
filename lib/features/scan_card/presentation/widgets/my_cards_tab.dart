import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../profile/domain/entities/profile_entity.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../bloc/my_cards_cubit.dart';
import '../utils/card_flow.dart';
import '../utils/peers_global_card.dart';
import 'my_card_entry.dart';

/// The cards the member gives out, each with its own QR code. The first is
/// always the Peers Global card, made from their Peers profile; the rest are
/// cards they made themselves.
class MyCardsTab extends StatelessWidget {
  const MyCardsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final cubit = context.read<MyCardsCubit>();
    final profile = context.select<ProfileBloc, ProfileEntity?>(
      (b) => b.state.profile,
    );
    final peers = PeersGlobalCard.from(profile);
    return BlocBuilder<MyCardsCubit, CardsState>(
      builder: (context, s) => RefreshIndicator(
        onRefresh: cubit.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            for (final card in [peers, ...s.cards])
              MyCardEntry(
                card: card,
                onTap: () => CardFlow.openMine(context, card),
              ),
            if (s.status == CardsStatus.failed)
              TextButton(
                onPressed: cubit.load,
                child: Text(
                  'Your other cards could not load. Try again',
                  style: AppTypography.bodySmall.copyWith(color: p.danger),
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => CardFlow.editMine(context),
                icon: Icon(Icons.add, size: 20, color: p.accent),
                label: Text(
                  'Make another card',
                  style: AppTypography.bodySmall.copyWith(color: p.accent),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
