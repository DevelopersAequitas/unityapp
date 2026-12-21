import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/router/app_router.dart';
import '../../domain/entities/business_card_entity.dart';
import '../bloc/my_cards_cubit.dart';
import '../bloc/saved_cards_cubit.dart';
import '../screens/card_editor_screen.dart';

/// The moves between the Cards screens, each reloading what it changed.
class CardFlow {
  const CardFlow._();

  /// Connect with People is the first tab of the Cards screen.
  static void scan(BuildContext context) =>
      DefaultTabController.of(context).animateTo(0);

  /// A card typed in by hand, from someone the member met.
  static Future<void> addContact(BuildContext context) async {
    final saved = context.read<SavedCardsCubit>();
    final done = await Navigator.pushNamed<bool>(
      context,
      AppRoutes.scanCardEditor,
      arguments: const CardEditorArgs(isMine: false),
    );
    if (done == true) saved.load(query: '');
  }

  /// The member's own card, new or changed.
  static Future<void> editMine(
    BuildContext context, [
    BusinessCardEntity? card,
  ]) async {
    final mine = context.read<MyCardsCubit>();
    final done = await Navigator.pushNamed<bool>(
      context,
      AppRoutes.scanCardEditor,
      arguments: CardEditorArgs(isMine: true, card: card),
    );
    if (done == true) mine.load();
  }

  static Future<void> openMine(
    BuildContext context,
    BusinessCardEntity card,
  ) async {
    final mine = context.read<MyCardsCubit>();
    final changed = await Navigator.pushNamed<bool>(
      context,
      AppRoutes.scanCardMine,
      arguments: card,
    );
    if (changed == true) mine.load();
  }

  static Future<void> openSaved(
    BuildContext context,
    BusinessCardEntity card,
  ) async {
    final saved = context.read<SavedCardsCubit>();
    final changed = await Navigator.pushNamed<bool>(
      context,
      AppRoutes.scanCardDetail,
      arguments: card,
    );
    if (changed == true) saved.load();
  }
}
