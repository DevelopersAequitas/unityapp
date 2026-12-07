import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/membership/data/datasources/offers_remote_datasource.dart';
import 'package:unity_app/features/membership/domain/entities/offer_entities.dart';
import 'package:unity_app/features/membership/presentation/bloc/offers_bloc.dart';
import 'package:unity_app/features/membership/presentation/bloc/offers_event.dart';
import 'package:unity_app/features/membership/presentation/screens/first_offer_paywall_screen.dart';

class _FakeOffers implements OffersRemoteDataSource {
  @override
  Future<List<OfferEntity>> getOffers() async => [
    const OfferEntity(
      id: 'o1',
      name: 'Special Introductory Offer',
      code: 'FIRST99',
      offerType: 'introductory_subscription',
      status: 'active',
      introductoryAmount: 99,
      introductoryAmountPaise: 9900,
      currency: 'INR',
      introductoryDuration: 1,
      durationUnit: 'month',
      introductoryDurationLabel: '1 Month',
      defaultRecurringPlanId: 'p1',
      defaultRecurringAmount: 399,
      billingCycle: 'every month',
      nextBillingDate: '2027-01-07T13:44:55+05:30',
      eligiblePlans: [
        OfferEligiblePlanEntity(
          id: 'p1',
          name: '1-Month Subscription - Unity Global',
          recurringAmount: 399,
          billingCycle: 'every month',
          isDefault: true,
        ),
        OfferEligiblePlanEntity(
          id: 'p2',
          name: '6 Months Unity Global',
          recurringAmount: 17700,
          billingCycle: 'every 6 months',
          isDefault: false,
        ),
      ],
    ),
  ];

  @override
  Future<MySubscriptionEntity> getMySubscription() async =>
      const MySubscriptionEntity();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('offer paywall intro and package steps render', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final bloc = OffersBloc(dataSource: _FakeOffers())
      ..add(const OffersLoadRequested());
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: bloc,
          child: const FirstOfferPaywallScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.textContaining('Peers Premium'), findsOneWidget);
    expect(find.textContaining('Claim Offer'), findsOneWidget);
    final claim = tester.getRect(find.textContaining('Claim Offer'));
    expect(claim.height, greaterThan(0));
    expect(claim.bottom, lessThanOrEqualTo(2340 / 3));
    final title = tester.getRect(find.textContaining('Peers Premium'));
    // ignore: avoid_print
    print('title rect=$title claim rect=$claim');

    await tester.tap(find.textContaining('Claim Offer'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Choose your package'), findsOneWidget);
    expect(find.textContaining('Start for'), findsOneWidget);
  });
}
