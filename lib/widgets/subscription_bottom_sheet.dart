import 'package:flutter/material.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';

Future<void> showSubscriptionBottomSheet(
  BuildContext context, {
  void Function(String planCode)? onPurchased,
}) async {
  await Navigator.push(context, SubscriptionScreen.route());
}
