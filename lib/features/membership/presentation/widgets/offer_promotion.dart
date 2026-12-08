import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/offer_entities.dart';
import '../bloc/offers_bloc.dart';

Future<OfferEntity?> loadPromotableOffer(BuildContext context) async {
  final bloc = context.read<OffersBloc?>();
  if (bloc == null) return null;
  try {
    final eligible = await bloc.refreshEligibility().timeout(
      const Duration(seconds: 8),
      onTimeout: () => false,
    );
    return eligible && bloc.state.offersConfirmed && bloc.state.hasClaimableOffer
        ? bloc.state.primaryOffer
        : null;
  } catch (_) {
    return null;
  }
}

String formatOfferPrice(OfferEntity offer, {bool recurring = false}) {
  final currency = offer.currency.toUpperCase();
  final prefix = currency == 'INR' ? '\u20b9' : '$currency ';
  final value = recurring
      ? offer.defaultRecurringAmount
      : offer.introductoryAmount;
  final amount = value
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'\.?0+$'), '');
  return '$prefix$amount';
}
