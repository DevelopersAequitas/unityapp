import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/razorpay_service.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../profile/presentation/bloc/profile_event.dart';
import '../../domain/entities/offer_entities.dart';
import '../bloc/autopay_bloc.dart';
import '../bloc/autopay_event.dart';
import '../bloc/offers_bloc.dart';
import '../bloc/offers_event.dart';
import '../bloc/offers_state.dart';

enum _OfferStep { intro, choosePlan, success }

/// One-time paywall shown to a brand-new user right after registration.
///
/// Flow: intro ("Try 1 month premium at ₹X") -> choose package (the offer's
/// eligible plans) -> Razorpay AutoPay authorization -> success. Everything
/// shown comes from `GET /offers`; nothing is hardcoded.
class FirstOfferPaywallScreen extends StatefulWidget {
  const FirstOfferPaywallScreen({super.key});

  /// Loads offers and returns true when there is an eligible offer to show.
  static Future<bool> hasEligibleOffer(BuildContext context) async {
    final bloc = context.read<OffersBloc>();
    bloc.add(const OffersLoadRequested(silent: true));
    try {
      await bloc.stream
          .firstWhere(
            (s) =>
                s.status == OffersStatus.ready ||
                s.status == OffersStatus.error,
          )
          .timeout(const Duration(seconds: 6));
    } catch (_) {}
    final s = bloc.state;
    final offer = s.primaryOffer;
    return offer != null &&
        offer.isEligible &&
        offer.eligiblePlans.isNotEmpty &&
        s.mySubscription?.hasLiveSubscription != true;
  }

  @override
  State<FirstOfferPaywallScreen> createState() =>
      _FirstOfferPaywallScreenState();
}

class _FirstOfferPaywallScreenState extends State<FirstOfferPaywallScreen> {
  _OfferStep _step = _OfferStep.intro;
  String? _openedSubId;

  String _money(num amount, String currency) {
    final symbol = currency.toUpperCase() == 'INR' ? '₹' : '$currency ';
    final f = amount == amount.roundToDouble()
        ? NumberFormat('#,##0', 'en_IN').format(amount.toInt())
        : NumberFormat('#,##0.##', 'en_IN').format(amount);
    return '$symbol$f';
  }

  String? _date(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final dt = DateTime.tryParse(iso)?.toLocal();
    return dt == null ? null : DateFormat('d MMM yyyy').format(dt);
  }

  void _openCheckout(OfferClaimSessionEntity session) {
    if (_openedSubId == session.razorpaySubscriptionId) return;
    _openedSubId = session.razorpaySubscriptionId;
    final intro = _money(session.introductoryAmount, session.currency);
    final recur = _money(session.recurringAmount, session.currency);
    RazorpayService.instance.openSubscriptionCheckout(
      key: session.razorpayKeyId,
      subscriptionId: session.razorpaySubscriptionId,
      name: 'Peers Global Unity',
      description: 'Today $intro, then $recur (${session.billingInterval})',
      allowedMethods: session.allowedMethods,
      prefillName: session.prefillName,
      prefillEmail: session.prefillEmail,
      prefillContact: session.prefillContact,
      onSuccess: (r) {
        _openedSubId = null;
        if (!mounted) return;
        context.read<OffersBloc>().add(
          OfferAuthorizationVerified(
            subscriptionId: session.subscriptionId,
            razorpayPaymentId: r.paymentId ?? '',
            razorpaySubscriptionId: session.razorpaySubscriptionId,
            razorpaySignature: r.signature ?? '',
          ),
        );
      },
      onError: (r) {
        _openedSubId = null;
        if (!mounted) return;
        context.read<OffersBloc>().add(
          OfferAuthorizationFailed(message: r.message),
        );
      },
    );
  }

  void _onState(BuildContext context, OffersState state) {
    if (state.claimSession != null) _openCheckout(state.claimSession!);

    if (state.justActivated) {
      try {
        context.read<ProfileBloc>().add(const ProfileRefreshRequested());
      } catch (_) {}
      try {
        context.read<AutoPayBloc>().add(
          const AutoPayLoadRequested(silent: true),
        );
      } catch (_) {}
      setState(() => _step = _OfferStep.success);
      context.read<OffersBloc>().add(const OfferTransientCleared());
      return;
    }
    if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
      AppSnackBar.showError(context, state.errorMessage!);
      context.read<OffersBloc>().add(const OfferTransientCleared());
    } else if (state.infoMessage != null && state.infoMessage!.isNotEmpty) {
      AppSnackBar.showInfo(context, state.infoMessage!);
      context.read<OffersBloc>().add(const OfferTransientCleared());
    }
  }

  void _goTo(_OfferStep s) {
    HapticFeedback.selectionClick();
    setState(() => _step = s);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PopScope(
      canPop: _step != _OfferStep.choosePlan,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step == _OfferStep.choosePlan) {
          setState(() => _step = _OfferStep.intro);
        }
      },
      child: Scaffold(
        backgroundColor: isDark ? AppColor.darkBackground : AppColor.white,
        body: BlocConsumer<OffersBloc, OffersState>(
          listener: _onState,
          builder: (context, state) {
            final offer = state.primaryOffer;
            final busy =
                state.status == OffersStatus.busy || state.isConfirmingPayment;
            return Stack(
              children: [
                SafeArea(
                  child: offer == null && _step != _OfferStep.success
                      ? const Center(child: CircularProgressIndicator())
                      : AnimatedSwitcher(
                          duration: const Duration(milliseconds: 260),
                          child: KeyedSubtree(
                            key: ValueKey(_step),
                            child: switch (_step) {
                              _OfferStep.intro => _buildIntro(
                                context,
                                offer!,
                                isDark,
                              ),
                              _OfferStep.choosePlan => _buildChoosePlan(
                                context,
                                state,
                                offer!,
                                busy,
                                isDark,
                              ),
                              _OfferStep.success => _buildSuccess(
                                context,
                                state,
                                isDark,
                              ),
                            },
                          ),
                        ),
                ),
                if (busy) _buildBusyOverlay(state, isDark),
              ],
            );
          },
        ),
      ),
    );
  }

  // ───────────────────────── Step 1: intro ─────────────────────────

  Widget _buildIntro(BuildContext context, OfferEntity offer, bool isDark) {
    final textPri = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSec = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final intro = _money(offer.introductoryAmount, offer.currency);
    final recurring = _money(offer.defaultRecurringAmount, offer.currency);

    return Column(
      children: [
        _stepBar(
          step: 1,
          isDark: isDark,
          leading: const SizedBox(width: 48),
          trailing: IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: c.maxHeight),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppColor.brandGradient,
                          boxShadow: [
                            BoxShadow(
                              color: AppColor.primaryBlue.withValues(
                                alpha: 0.3,
                              ),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.workspace_premium_rounded,
                          color: Colors.white,
                          size: 42,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          gradient: AppColor.brandGradient,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          offer.code.isNotEmpty ? offer.code : 'WELCOME OFFER',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColor.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Try ${offer.introductoryDurationLabel}\nPeers Premium',
                        textAlign: TextAlign.center,
                        style: AppTypography.displaySmall.copyWith(
                          color: textPri,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColor.primaryBlue.withValues(alpha: 0.45),
                            width: 1.4,
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColor.primaryBlue.withValues(
                                alpha: isDark ? 0.16 : 0.07,
                              ),
                              AppColor.primaryPink.withValues(
                                alpha: isDark ? 0.10 : 0.04,
                              ),
                            ],
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              intro,
                              style: const TextStyle(
                                fontSize: 48,
                                fontWeight: FontWeight.w800,
                                color: AppColor.primaryBlue,
                                height: 1.1,
                              ),
                            ),
                            Text(
                              'for ${offer.introductoryDurationLabel}',
                              style: AppTypography.titleSmall.copyWith(
                                color: textPri,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'then from $recurring ${offer.billingCycle}',
                              style: AppTypography.bodySmall.copyWith(
                                color: textSec,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (offer.description != null &&
                          offer.description!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          offer.description!,
                          textAlign: TextAlign.center,
                          style: AppTypography.bodySmall.copyWith(
                            color: textSec,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      const SizedBox(height: 6),
                      _benefitList(textPri),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Column(
            children: [
              _PrimaryButton(
                label: 'Claim Offer · $intro',
                onPressed: () => _goTo(_OfferStep.choosePlan),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pushReplacementNamed(
                  AppRoutes.membershipPaywall,
                  arguments: {'skipOffer': true},
                ),
                child: Text(
                  'See all membership plans',
                  style: AppTypography.labelMedium.copyWith(color: textSec),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─────────────────────── Step 2: choose package ───────────────────────

  Widget _buildChoosePlan(
    BuildContext context,
    OffersState state,
    OfferEntity offer,
    bool busy,
    bool isDark,
  ) {
    final textPri = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSec = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final border = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    final surface = isDark ? AppColor.darkSurface : AppColor.white;
    final intro = _money(offer.introductoryAmount, offer.currency);
    final selected = state.selectedPlan;
    final nextDate = _date(offer.nextBillingDate);

    return Column(
      children: [
        _stepBar(
          step: 2,
          isDark: isDark,
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: busy ? null : () => _goTo(_OfferStep.intro),
          ),
          trailing: const SizedBox(width: 48),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Choose your package',
                  style: AppTypography.displaySmall.copyWith(
                    color: textPri,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pay $intro today for ${offer.introductoryDurationLabel}. '
                  'After that your selected package continues with AutoPay.',
                  style: AppTypography.bodySmall.copyWith(
                    color: textSec,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                for (final plan in offer.eligiblePlans)
                  _planTile(
                    context,
                    plan,
                    offer,
                    isSelected: selected?.id == plan.id,
                    busy: busy,
                    textPri: textPri,
                    textSec: textSec,
                    border: border,
                    surface: surface,
                  ),
                const SizedBox(height: 6),
                const SizedBox(height: 10),
                if (selected != null)
                  _timeline(
                    today: intro,
                    thenLabel: nextDate != null
                        ? 'On $nextDate · ${_monthly(selected, offer.currency)}/month'
                        : 'Then ${_monthly(selected, offer.currency)}/month',
                    textPri: textPri,
                    textSec: textSec,
                    border: border,
                  ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Column(
            children: [
              _PrimaryButton(
                label: 'Start for $intro',
                onPressed: (busy || selected == null)
                    ? null
                    : () => context.read<OffersBloc>().add(
                        OfferClaimRequested(
                          offerId: offer.id,
                          selectedPlanId: selected.id,
                        ),
                      ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_outline_rounded, size: 12, color: textSec),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      offer.termsText?.isNotEmpty == true
                          ? offer.termsText!
                          : 'Secure payment via Razorpay AutoPay',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        color: textSec,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stepBar({
    required int step,
    required bool isDark,
    required Widget leading,
    required Widget trailing,
  }) {
    final idle = (isDark ? AppColor.darkBorder : AppColor.lightBorder);
    Widget dot(bool active) => AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(horizontal: 3),
      width: active ? 22 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: active ? AppColor.primaryBlue : idle,
        borderRadius: BorderRadius.circular(4),
      ),
    );
    return Row(
      children: [
        leading,
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [dot(step == 1), dot(step == 2)],
              ),
              const SizedBox(height: 4),
              Text(
                'Step $step of 2',
                style: AppTypography.labelSmall.copyWith(
                  color: isDark
                      ? AppColor.darkTextSecondary
                      : AppColor.lightTextSecondary,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
        trailing,
      ],
    );
  }

  /// Percent saved per month versus the shortest plan, or null.
  int? _savings(
    OfferEligiblePlanEntity plan,
    List<OfferEligiblePlanEntity> all,
  ) {
    final m = _cycleMonths(plan);
    if (m == null || m <= 1) return null;
    num? base;
    for (final p in all) {
      if (_cycleMonths(p) == 1) base = p.recurringAmount;
    }
    if (base == null || base <= 0) return null;
    final pct = ((1 - (plan.recurringAmount / m) / base) * 100).round();
    return pct >= 1 ? pct : null;
  }

  String _billedLine(OfferEligiblePlanEntity plan, String currency) {
    final m = _cycleMonths(plan);
    final amount = _money(plan.recurringAmount, currency);
    if (m == null) {
      final c = plan.billingCycle.toLowerCase().trim();
      final n =
          int.tryParse(RegExp(r'(\d+)').firstMatch(c)?.group(1) ?? '') ?? 1;
      final unit = c.contains('week')
          ? 'week'
          : (c.contains('day') ? 'day' : null);
      if (unit == null) return 'Billed $amount ${plan.billingCycle}';
      return 'Billed $amount every ${n == 1 ? unit : '$n ${unit}s'}';
    }
    if (m == 1) return 'Billed $amount every month';
    return 'Billed $amount every ${m % 12 == 0 ? (m == 12 ? 'year' : '${m ~/ 12} years') : '$m months'}';
  }

  static const List<String> _benefits = [
    'Direct 1-on-1 chat with verified peers',
    'Join exclusive peer circles',
    'Online & offline global events',
    'Post requirements & find business leads',
    'Pro recognition badge across the network',
  ];

  Widget _benefitList(Color textPri) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final b in _benefits)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: Color(0xFF10B981),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    b,
                    style: AppTypography.bodyMedium.copyWith(
                      color: textPri,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// "How it works" timeline: today -> first renewal -> cancel anytime.
  Widget _timeline({
    required String today,
    required String thenLabel,
    required Color textPri,
    required Color textSec,
    required Color border,
  }) {
    Widget row(
      IconData icon,
      Color color,
      String title,
      String subtitle, {
      bool last = false,
    }) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 28,
              child: Column(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: 0.14),
                    ),
                    child: Icon(icon, size: 15, color: color),
                  ),
                  if (!last)
                    Expanded(child: Container(width: 1.5, color: border)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: last ? 0 : 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.titleSmall.copyWith(
                        color: textPri,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTypography.bodySmall.copyWith(
                        color: textSec,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'How it works',
          style: AppTypography.titleSmall.copyWith(
            color: textPri,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        row(
          Icons.lock_open_rounded,
          AppColor.primaryBlue,
          'Today · $today',
          'Premium access starts right away.',
        ),
        row(
          Icons.autorenew_rounded,
          const Color(0xFF7C3AED),
          thenLabel,
          'AutoPay starts for your selected package.',
        ),
        row(
          Icons.cancel_outlined,
          const Color(0xFF10B981),
          'Cancel anytime',
          'Stop AutoPay from your membership settings before the renewal date.',
          last: true,
        ),
      ],
    );
  }

  /// Months covered by one billing cycle, parsed from text such as
  /// "every month", "every 6 months", "every year".
  int? _cycleMonths(OfferEligiblePlanEntity plan) {
    final c = plan.billingCycle.toLowerCase();
    final n = int.tryParse(RegExp(r'(\d+)').firstMatch(c)?.group(1) ?? '') ?? 1;
    if (c.contains('year')) return n * 12;
    if (c.contains('month')) return n;
    if (c.contains('week') || c.contains('day')) return null;
    return null;
  }

  String _monthly(OfferEligiblePlanEntity plan, String currency) {
    final m = _cycleMonths(plan);
    final value = m == null || m < 1
        ? plan.recurringAmount
        : plan.recurringAmount / m;
    return _money(
      value >= 100 ? value.round() : double.parse(value.toStringAsFixed(2)),
      currency,
    );
  }

  String _planTitle(OfferEligiblePlanEntity plan) {
    final m = _cycleMonths(plan);
    if (m == null) return plan.name;
    if (m == 1) return '1 Month';
    if (m == 12) return '1 Year';
    if (m % 12 == 0) return '${m ~/ 12} Years';
    return '$m Months';
  }

  Widget _planTile(
    BuildContext context,
    OfferEligiblePlanEntity plan,
    OfferEntity offer, {
    required bool isSelected,
    required bool busy,
    required Color textPri,
    required Color textSec,
    required Color border,
    required Color surface,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: busy
          ? null
          : () {
              HapticFeedback.selectionClick();
              context.read<OffersBloc>().add(OfferPlanSelected(plan.id));
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColor.primaryBlue.withValues(alpha: 0.06)
              : surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColor.primaryBlue : border,
            width: isSelected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? AppColor.white : Colors.transparent,
                border: Border.all(
                  color: isSelected
                      ? AppColor.primaryBlue
                      : textSec.withValues(alpha: 0.6),
                  width: isSelected ? 5 : 1.5,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          _planTitle(plan),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleSmall.copyWith(
                            color: textPri,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (_savings(plan, offer.eligiblePlans) != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF059669,
                            ).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Save ${_savings(plan, offer.eligiblePlans)}%',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF059669),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 160),
                    alignment: Alignment.topLeft,
                    child: isSelected
                        ? Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              _billedLine(plan, offer.currency),
                              style: AppTypography.bodySmall.copyWith(
                                color: textSec,
                                fontSize: 11,
                              ),
                            ),
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text.rich(
              TextSpan(
                text: _monthly(plan, offer.currency),
                style: AppTypography.titleSmall.copyWith(
                  color: textPri,
                  fontWeight: FontWeight.w800,
                ),
                children: [
                  TextSpan(
                    text: '/mo',
                    style: AppTypography.bodySmall.copyWith(
                      color: textSec,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── Step 3: success ─────────────────────────

  Widget _buildSuccess(BuildContext context, OffersState state, bool isDark) {
    final textPri = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSec = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final next = _date(state.mySubscription?.nextBillingDate);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Spacer(),
          Container(
            width: 84,
            height: 84,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFF10B981),
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 48,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            "You're in! Welcome to Premium",
            textAlign: TextAlign.center,
            style: AppTypography.displaySmall.copyWith(
              color: textPri,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            next != null
                ? 'Your AutoPay is set up. Next payment on $next.'
                : 'Your AutoPay is set up and your membership is active.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.copyWith(color: textSec),
          ),
          const Spacer(),
          _PrimaryButton(
            label: 'Start exploring',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }

  Widget _buildBusyOverlay(OffersState state, bool isDark) {
    final confirming = state.isConfirmingPayment;
    return Container(
      color: Colors.black.withValues(alpha: 0.55),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? AppColor.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(strokeWidth: 3),
              const SizedBox(height: 16),
              Text(
                confirming ? 'Confirming your payment…' : 'Preparing checkout…',
                style: AppTypography.titleSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppColor.darkTextPrimary
                      : AppColor.lightTextPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColor.primaryBlue,
          foregroundColor: AppColor.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
        ),
      ),
    );
  }
}
