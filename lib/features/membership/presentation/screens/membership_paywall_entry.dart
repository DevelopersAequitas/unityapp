import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_color.dart';
import '../bloc/offers_bloc.dart';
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
    try {
      // Wait for the authoritative offer response. A short UI timeout here
      // could incorrectly send an eligible user to the regular paywall while
      // the offer request is still completing.
      return await context.read<OffersBloc>().refreshEligibility();
    } catch (_) {
      return false;
    }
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
