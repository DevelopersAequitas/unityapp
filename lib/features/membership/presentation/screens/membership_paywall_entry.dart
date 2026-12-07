import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_color.dart';
import '../bloc/offers_bloc.dart';
import '../bloc/offers_event.dart';
import '../bloc/offers_state.dart';
import 'first_offer_paywall_screen.dart';
import 'membership_paywall_screen.dart';

/// Single entry point for every "buy membership" action in the app.
///
/// If an offer is currently available to this user it opens the offer flow
/// (claim -> choose package -> AutoPay); otherwise the regular plans paywall.
/// [skipOffer] lets the offer screen hand over to the regular plans.
class MembershipPaywallEntry extends StatefulWidget {
  const MembershipPaywallEntry({super.key, this.skipOffer = false});

  final bool skipOffer;

  @override
  State<MembershipPaywallEntry> createState() => _MembershipPaywallEntryState();
}

class _MembershipPaywallEntryState extends State<MembershipPaywallEntry> {
  late final Future<bool> _hasOffer;

  @override
  void initState() {
    super.initState();
    _hasOffer = widget.skipOffer ? Future.value(false) : _resolve();
  }

  Future<bool> _resolve() async {
    final bloc = context.read<OffersBloc>();
    // Already loaded: decide immediately, refresh quietly in the background.
    if (bloc.state.status == OffersStatus.ready) {
      bloc.add(const OffersLoadRequested(silent: true));
      return _eligible(bloc.state);
    }
    return FirstOfferPaywallScreen.hasEligibleOffer(context);
  }

  bool _eligible(OffersState s) {
    final offer = s.primaryOffer;
    return offer != null &&
        offer.isEligible &&
        offer.eligiblePlans.isNotEmpty &&
        s.mySubscription?.hasLiveSubscription != true;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _hasOffer,
      builder: (context, snap) {
        if (!snap.hasData) {
          return Scaffold(
            backgroundColor: Theme.of(context).brightness == Brightness.dark
                ? AppColor.darkBackground
                : AppColor.white,
            body: const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColor.primaryBlue,
              ),
            ),
          );
        }
        return snap.data == true
            ? const FirstOfferPaywallScreen()
            : const MembershipPaywallScreen();
      },
    );
  }
}
