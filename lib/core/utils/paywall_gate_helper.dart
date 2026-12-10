import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../router/app_router.dart';
import '../../features/membership/presentation/widgets/offer_promotion.dart';
import '../../features/profile/presentation/bloc/profile_bloc.dart';

class PaywallGateHelper {
  PaywallGateHelper._();

  static final _pendingPrompts = <NavigatorState>{};

  static bool isPro(BuildContext context) {
    try {
      return context.read<ProfileBloc>().state.profile?.isPro ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the upgrade flow for a locked feature and returns whether it is unlocked.
  static bool checkPro(BuildContext context, {String? message}) {
    if (isPro(context)) return true;
    _showUpgrade(context, message);
    return false;
  }

  static Future<void> _showUpgrade(
    BuildContext context,
    String? message,
  ) async {
    final navigator = Navigator.of(context);
    if (!_pendingPrompts.add(navigator)) return;

    try {
      final route = ModalRoute.of(context);
      final offer = await loadPromotableOffer(context);
      if (!context.mounted || !navigator.mounted || route?.isCurrent == false) {
        return;
      }
      if (isPro(context)) return;

      if (offer == null) {
        await navigator.pushNamed(
          AppRoutes.membershipPaywall,
          arguments: const {'skipOffer': true},
        );
        return;
      }

      final price = formatOfferPrice(offer);
      final viewOffer = await showModalBottomSheet<bool>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Unlock with Peers Global Pro',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                if (message?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 6),
                  Text(message!.trim()),
                ],
                const SizedBox(height: 14),
                Text(
                  'Your offer: Try ${offer.introductoryDurationLabel} for $price',
                  style: Theme.of(sheetContext).textTheme.titleSmall,
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                  child: Text('Try for $price'),
                ),
              ],
            ),
          ),
        ),
      );
      if (viewOffer == true && context.mounted && navigator.mounted) {
        await navigator.pushNamed(AppRoutes.membershipPaywall);
      }
    } finally {
      _pendingPrompts.remove(navigator);
    }
  }
}
