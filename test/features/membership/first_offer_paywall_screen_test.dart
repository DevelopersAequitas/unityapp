import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/membership/data/datasources/offers_remote_datasource.dart';
import 'package:unity_app/features/membership/domain/entities/offer_entities.dart';
import 'package:unity_app/features/membership/presentation/bloc/offers_bloc.dart';
import 'package:unity_app/features/membership/presentation/bloc/offers_event.dart';
import 'package:unity_app/features/membership/presentation/bloc/offers_state.dart';
import 'package:unity_app/features/membership/presentation/screens/membership_paywall_entry.dart';

class _FakeOffers implements OffersRemoteDataSource {
  var requestCount = 0;

  @override
  Future<List<OfferEntity>> getOffers() async => ++requestCount == 1
      ? []
      : [
          const OfferEntity(
            id: 'o1',
            name: '99',
            code: 'FIRST99',
            offerType: 'introductory_subscription',
            status: 'active',
            introductoryAmount: 1,
            introductoryAmountPaise: 100,
            currency: 'INR',
            introductoryDuration: 1,
            durationUnit: 'month',
            introductoryDurationLabel: '1 Month',
            defaultRecurringPlanId: 'p1',
            defaultRecurringAmount: 2.36,
            nextBillingAmount: 2.36,
            billingCycle: 'every month',
            nextBillingDate: '2027-01-07T13:44:55+05:30',
            eligiblePlans: [
              OfferEligiblePlanEntity(
                id: 'p1',
                name: '1-Month Subscription - Unity Global',
                recurringAmount: 2.36,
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

    final source = _FakeOffers();
    final bloc = OffersBloc(dataSource: source);
    addTearDown(bloc.close);
    bloc.add(const OffersLoadRequested());
    await tester.pump();
    expect(bloc.state.status, OffersStatus.ready);
    expect(bloc.state.offers, isEmpty);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: bloc,
          child: const MembershipPaywallEntry(),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(source.requestCount, 2);
    expect(find.text('Try 1 Month'), findsOneWidget);
    expect(find.textContaining('Peers Global Pro'), findsOneWidget);
    expect(find.textContaining('Claim Offer'), findsOneWidget);
    expect(find.text('Save 57%'), findsOneWidget);
    expect(find.text('WELCOME OFFER'), findsOneWidget);
    expect(find.text('Claim Offer · ₹1'), findsOneWidget);
    expect(find.textContaining('renews at ₹2.36/month'), findsOneWidget);
    final claim = tester.getRect(find.textContaining('Claim Offer'));
    expect(claim.height, greaterThan(0));
    expect(claim.bottom, lessThanOrEqualTo(2340 / 3));
    final title = tester.getRect(find.textContaining('Peers Global Pro'));
    // ignore: avoid_print
    print('title rect=$title claim rect=$claim');

    await tester.tap(find.textContaining('Claim Offer'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Choose your plan'), findsOneWidget);
    expect(find.text('Claim Offer · ₹1'), findsOneWidget);
    expect(find.text('Billed every month'), findsOneWidget);
    expect(find.text('Billed every 6 months'), findsOneWidget);
    await tester.tap(find.text('6-Month Plan'));
    await tester.pump();
    expect(bloc.state.selectedPlanId, 'p2');
    expect(tester.takeException(), isNull);
  });
}
