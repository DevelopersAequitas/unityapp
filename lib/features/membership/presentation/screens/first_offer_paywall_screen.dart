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
    const blue = Color(0xFF0752F5);
    const pink = Color(0xFFE90053);
    const gradient = LinearGradient(colors: [blue, Color(0xFF6524B4), pink]);
    final ink = isDark ? AppColor.darkTextPrimary : const Color(0xFF101943);
    final muted = isDark ? AppColor.darkTextSecondary : const Color(0xFF535F75);
    final link = isDark ? const Color(0xFF91B2FF) : blue;
    final intro = _money(offer.introductoryAmount, offer.currency);
    final duration = offer.introductoryDurationLabel;
    final plan = offer.findPlan(offer.defaultRecurringPlanId);
    final regularAmount = offer.defaultRecurringAmount > 0
        ? offer.defaultRecurringAmount
        : plan?.recurringAmount;
    final months = _monthsInCycle(offer.billingCycle);
    final monthly = regularAmount != null && months != null && months > 0
        ? regularAmount / months
        : null;
    final renewal = offer.nextBillingAmount ?? regularAmount;
    final renewalPrice = renewal == null
        ? null
        : _money(renewal, offer.currency);
    final renewalCopy = renewalPrice != null && months == 1
        ? 'The default plan renews at $renewalPrice/month. '
              'You can choose another plan in the next step.'
        : 'After that, your selected plan renews automatically at its regular price.';
    final savings = _introSavings(offer, monthly);
    final headline = AppTypography.displaySmall.copyWith(
      color: ink,
      fontSize: 22,
      fontWeight: FontWeight.w800,
      height: 1.12,
    );
    final body = AppTypography.bodyMedium.copyWith(color: muted, height: 1.4);

    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          height: 42,
          child: IgnorePointer(child: CustomPaint(painter: _OfferWaves())),
        ),
        Column(
          children: [
            _stepBar(
              step: 1,
              isDark: isDark,
              leading: const SizedBox(width: 48),
              trailing: IconButton(
                tooltip: 'Close',
                style: IconButton.styleFrom(
                  backgroundColor: blue.withValues(alpha: 0.08),
                  foregroundColor: ink,
                ),
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 30),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 42).clamp(
                        0.0,
                        double.infinity,
                      ),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Container(
                                width: 64,
                                height: 64,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: gradient,
                                  boxShadow: [
                                    BoxShadow(
                                      color: blue.withValues(alpha: 0.22),
                                      blurRadius: 24,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: const CustomPaint(
                                  painter: _OfferCrown(),
                                ),
                              ),
                            ),
                            const SizedBox(height: 9),
                            Center(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: gradient,
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 5,
                                  ),
                                  child: Text(
                                    'WELCOME OFFER',
                                    textAlign: TextAlign.center,
                                    style: AppTypography.labelMedium.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Try $duration',
                              style: headline,
                              textAlign: TextAlign.center,
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text.rich(
                                TextSpan(
                                  text: 'Peers Global ',
                                  children: [
                                    TextSpan(
                                      text: 'Pro',
                                      style: TextStyle(
                                        color: isDark
                                            ? const Color(0xFFFF87B2)
                                            : const Color(0xFFA20C77),
                                      ),
                                    ),
                                  ],
                                ),
                                style: headline,
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              offer.description?.trim().isNotEmpty == true
                                  ? offer.description!.trim()
                                  : 'Unlock the full power of the global business network.',
                              style: body,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    blue.withValues(alpha: 0.55),
                                    pink.withValues(alpha: 0.43),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(1),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(21),
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: isDark
                                          ? const [
                                              Color(0xFF19264D),
                                              Color(0xFF2E1933),
                                            ]
                                          : const [
                                              Color(0xFFEAF0FF),
                                              Color(0xFFFFFBFD),
                                              Color(0xFFFDE8F3),
                                            ],
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        intro,
                                        textAlign: TextAlign.center,
                                        style: headline.copyWith(
                                          color: link,
                                          fontSize: 56,
                                          height: 1.12,
                                        ),
                                      ),
                                      Text(
                                        'for $duration',
                                        style: headline.copyWith(fontSize: 21),
                                        textAlign: TextAlign.center,
                                      ),
                                      if (savings > 0 && monthly != null) ...[
                                        const SizedBox(height: 9),
                                        Wrap(
                                          alignment: WrapAlignment.center,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          spacing: 10,
                                          runSpacing: 5,
                                          children: [
                                            Text(
                                              '${_money(monthly, offer.currency)}/month',
                                              semanticsLabel:
                                                  'Regular plan equivalent ${_money(monthly, offer.currency)} per month',
                                              style: body.copyWith(
                                                decoration:
                                                    TextDecoration.lineThrough,
                                              ),
                                            ),
                                            DecoratedBox(
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFCFF8D9),
                                                borderRadius:
                                                    BorderRadius.circular(24),
                                              ),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 3,
                                                    ),
                                                child: Text(
                                                  'Save $savings%',
                                                  style: AppTypography
                                                      .labelMedium
                                                      .copyWith(
                                                        color: const Color(
                                                          0xFF075844,
                                                        ),
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 13),
                            Text(
                              'Pay $intro for $duration. $renewalCopy',
                              style: body,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF124DD7),
                                foregroundColor: Colors.white,
                                minimumSize: const Size.fromHeight(52),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              onPressed: () => _goTo(_OfferStep.choosePlan),
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 10,
                                children: [
                                  Text(
                                    'Claim Offer · $intro',
                                    textAlign: TextAlign.center,
                                    style: AppTypography.titleMedium.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const Icon(Icons.arrow_forward_rounded),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(context).pushReplacementNamed(
                                    AppRoutes.membershipPaywall,
                                    arguments: {'skipOffer': true},
                                  ),
                              child: Text(
                                'See all membership plans',
                                textAlign: TextAlign.center,
                                style: AppTypography.labelMedium.copyWith(
                                  color: link,
                                  decoration: TextDecoration.underline,
                                  decorationColor: link,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  int _introSavings(OfferEntity offer, num? monthly) {
    final durationMonths = switch (offer.durationUnit.toLowerCase().trim()) {
      'month' || 'months' => offer.introductoryDuration,
      'year' || 'years' => offer.introductoryDuration * 12,
      _ => 0,
    };
    final baseline = (monthly ?? 0) * durationMonths;
    return baseline > offer.introductoryAmount
        ? ((1 - offer.introductoryAmount / baseline) * 100).floor()
        : 0;
  }

  Widget _buildChoosePlan(
    BuildContext context,
    OffersState state,
    OfferEntity offer,
    bool busy,
    bool isDark,
  ) {
    const blue = Color(0xFF0752F5);
    const pink = Color(0xFFE90067);
    const brand = LinearGradient(colors: [blue, Color(0xFF6524B4), pink]);
    final ink = isDark ? AppColor.darkTextPrimary : const Color(0xFF101943);
    final muted = isDark ? AppColor.darkTextSecondary : const Color(0xFF535F75);
    final intro = _money(offer.introductoryAmount, offer.currency);
    final duration = offer.introductoryDurationLabel;
    final plans = [...offer.eligiblePlans]
      ..sort((a, b) => (_cycleMonths(a) ?? 0).compareTo(_cycleMonths(b) ?? 0));
    final selected = state.selectedPlan;
    final regular = offer.defaultRecurringAmount > 0
        ? offer.defaultRecurringAmount
        : offer.findPlan(offer.defaultRecurringPlanId)?.recurringAmount;
    final cycle = _monthsInCycle(offer.billingCycle);
    final savings = _introSavings(
      offer,
      regular != null && cycle != null && cycle > 0 ? regular / cycle : null,
    );
    final title = AppTypography.displaySmall.copyWith(
      color: ink,
      fontSize: 23,
      fontWeight: FontWeight.w800,
    );
    final body = AppTypography.bodyMedium.copyWith(color: muted, height: 1.35);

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
          trailing: IconButton(
            tooltip: 'Offer details',
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: busy
                ? null
                : () => _showOfferDetails(context, offer, selected),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 60,
                        height: 60,
                        padding: const EdgeInsets.all(13),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: brand,
                        ),
                        child: const CustomPaint(painter: _OfferCrown()),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Peers Global Pro',
                      textAlign: TextAlign.center,
                      style: title,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Choose a plan to continue after your $duration offer.',
                      textAlign: TextAlign.center,
                      style: body,
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(
                          colors: isDark
                              ? const [Color(0xFF19264D), Color(0xFF392039)]
                              : const [Color(0xFFE6ECFF), Color(0xFFFBE6F1)],
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: brand,
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      duration.toLowerCase() == '1 month'
                                          ? 'First Month Offer'
                                          : 'Welcome Offer',
                                      style: AppTypography.labelMedium.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text('$intro for $duration', style: title),
                              ],
                            ),
                          ),
                          if (savings > 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              constraints: const BoxConstraints(minWidth: 56),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 9,
                              ),
                              decoration: const BoxDecoration(
                                color: pink,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                'Save\n$savings%',
                                textAlign: TextAlign.center,
                                style: AppTypography.labelMedium.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      'Choose your plan',
                      style: title.copyWith(fontSize: 18),
                    ),
                    const SizedBox(height: 8),
                    for (final plan in plans)
                      _planTile(
                        context,
                        plan,
                        offer,
                        isSelected: selected?.id == plan.id,
                        busy: busy,
                        textPri: ink,
                        textSec: muted,
                        border: isDark
                            ? AppColor.darkBorder
                            : const Color(0xFFE0E3EC),
                        surface: isDark ? AppColor.darkSurface : Colors.white,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _PrimaryButton(
                  label: 'Claim Offer · $intro',
                  showArrow: true,
                  onPressed: busy || selected == null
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
                    Icon(Icons.lock_outline_rounded, size: 14, color: muted),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        'Secure payment via Razorpay AutoPay · Cancel anytime',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySmall.copyWith(color: muted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showOfferDetails(
    BuildContext context,
    OfferEntity offer,
    OfferEligiblePlanEntity? selected,
  ) async {
    final intro = _money(offer.introductoryAmount, offer.currency);
    final nextDate = _date(offer.nextBillingDate);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Offer details'),
        content: SingleChildScrollView(
          child: Text(
            [
              'Pay $intro for the first ${offer.introductoryDurationLabel}.',
              if (selected != null)
                'Your selected plan renews automatically via Razorpay AutoPay. ${_billingCadence(selected)}.',
              if (nextDate != null) 'Expected first renewal: $nextDate.',
              if (offer.termsText?.trim().isNotEmpty == true)
                offer.termsText!.trim()
              else
                'Cancel AutoPay in your membership settings before renewal.',
            ].join('\n\n'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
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

  String _billingCadence(OfferEligiblePlanEntity plan) {
    final months = _cycleMonths(plan);
    if (months == 1) return 'Billed every month';
    if (months == 12) return 'Billed every year';
    if (months != null && months > 0) return 'Billed every $months months';
    final cycle = plan.billingCycle.trim();
    return cycle.isEmpty
        ? 'Billing interval shown at checkout'
        : 'Billed $cycle';
  }

  /// Months covered by one billing cycle, parsed from text such as
  /// "every month", "every 6 months", "every year".
  int? _cycleMonths(OfferEligiblePlanEntity plan) =>
      _monthsInCycle(plan.billingCycle);

  int? _monthsInCycle(String billingCycle) {
    final c = billingCycle.toLowerCase();
    final n = int.tryParse(RegExp(r'(\d+)').firstMatch(c)?.group(1) ?? '') ?? 1;
    if (c.contains('year')) return n * 12;
    if (c.contains('month')) return n;
    if (c.contains('week') || c.contains('day')) return null;
    return null;
  }

  String _planTitle(OfferEligiblePlanEntity plan) {
    final months = _cycleMonths(plan);
    if (months == null || months < 1) return plan.name;
    if (months == 1) return 'Monthly Plan';
    if (months == 12) return 'Annual Plan';
    return '$months-Month Plan';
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
    final savings = _savings(plan, offer.eligiblePlans);
    final months = _cycleMonths(plan);
    final isMonthlyEquivalent = months != null && months > 0;
    final amount = _money(
      isMonthlyEquivalent
          ? plan.recurringAmount / months
          : plan.recurringAmount,
      offer.currency,
    );
    final accent = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF91B2FF)
        : const Color(0xFF0752F5);
    final radius = BorderRadius.circular(12);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        selected: isSelected,
        button: true,
        child: Material(
          color: isSelected ? accent.withValues(alpha: 0.08) : surface,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: isSelected ? accent : border),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: busy
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    context.read<OffersBloc>().add(OfferPlanSelected(plan.id));
                  },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              child: Row(
                children: [
                  Container(
                    width: 19,
                    height: 19,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? accent
                            : textSec.withValues(alpha: 0.6),
                        width: isSelected ? 6 : 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _planTitle(plan),
                          style: AppTypography.titleSmall.copyWith(
                            color: textPri,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          _billingCadence(plan),
                          style: AppTypography.bodySmall.copyWith(
                            color: textSec,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text.rich(
                          TextSpan(
                            text: amount,
                            children: [
                              if (isMonthlyEquivalent)
                                const TextSpan(
                                  text: '/month',
                                  style: TextStyle(fontSize: 11),
                                ),
                            ],
                          ),
                          textAlign: TextAlign.end,
                          style: AppTypography.titleSmall.copyWith(
                            color: isSelected ? accent : textPri,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (savings != null)
                          Container(
                            margin: const EdgeInsets.only(top: 2),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFCFF8D9),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Save $savings%',
                              textAlign: TextAlign.center,
                              style: AppTypography.labelSmall.copyWith(
                                color: const Color(0xFF075844),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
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
            "You're in! Welcome to Peers Global Pro",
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
  const _PrimaryButton({
    required this.label,
    required this.onPressed,
    this.showArrow = false,
  });

  final bool showArrow;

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
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
            if (showArrow) ...[
              const SizedBox(width: 9),
              const Icon(Icons.arrow_forward_rounded, size: 21),
            ],
          ],
        ),
      ),
    );
  }
}

class _OfferCrown extends CustomPainter {
  const _OfferCrown();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 40, size.height / 40);
    final paint = Paint()..color = Colors.white;
    canvas.drawPath(
      Path()
        ..moveTo(3, 14)
        ..cubicTo(12, 23, 14, 21, 20, 5)
        ..cubicTo(26, 21, 28, 23, 37, 14)
        ..lineTo(32, 31)
        ..quadraticBezierTo(20, 27, 8, 31)
        ..close(),
      paint,
    );
    for (final point in const [Offset(3, 14), Offset(20, 5), Offset(37, 14)]) {
      canvas.drawCircle(point, 2.5, paint);
    }
    canvas.drawOval(const Rect.fromLTWH(8, 32, 24, 4), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OfferCrown oldDelegate) => false;
}

class _OfferWaves extends CustomPainter {
  const _OfferWaves();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x301E4EF6), Color(0x24E90080)],
      ).createShader(Offset.zero & size);
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.34)
        ..cubicTo(w * 0.19, -h * 0.3, w * 0.38, h, w * 0.53, h * 0.88)
        ..cubicTo(w * 0.72, h * 0.8, w * 0.81, h * 0.04, w, h * 0.12)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(_OfferWaves oldDelegate) => false;
}
