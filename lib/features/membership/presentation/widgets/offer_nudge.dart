import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/cache/app_cache_keys.dart';
import '../../../../core/cache/hive_cache_store.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/paywall_gate_helper.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../domain/entities/offer_entities.dart';
import '../bloc/offers_bloc.dart';
import '../bloc/offers_event.dart';
import '../bloc/offers_state.dart';

/// Decides when to remind an eligible user about the current offer.
///
/// The offer text always comes from the API; this class only controls timing
/// (snooze after dismiss, cooldown between prompts, once per app session).
class OfferNudgeService {
  OfferNudgeService._();

  static const Duration bannerSnooze = Duration(days: 3);
  static const Duration sheetCooldown = Duration(days: 4);
  static bool _sheetShownThisSession = false;

  static String? _userId(BuildContext context) {
    try {
      final p = context.read<ProfileBloc>().state.profile;
      final id = p?.id ?? p?.userId;
      return (id == null || id.isEmpty) ? null : id;
    } catch (_) {
      return null;
    }
  }

  static String _key(String kind, String userId, String offerId) =>
      'offer_nudge_${kind}_${userId}_$offerId';

  static Future<bool> _isCoolingDown(
    String kind,
    String userId,
    String offerId,
    Duration window,
  ) async {
    final ts = await HiveCacheStore().get<int>(
      AppCacheBoxes.authBox,
      _key(kind, userId, offerId),
    );
    if (ts == null) return false;
    return DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ts)) <
        window;
  }

  static Future<void> _stamp(String kind, String userId, String offerId) {
    return HiveCacheStore().set(
      AppCacheBoxes.authBox,
      _key(kind, userId, offerId),
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// The offer worth promoting right now, or null.
  static OfferEntity? promotableOffer(BuildContext context, OffersState s) {
    final offer = s.primaryOffer;
    if (offer == null || !offer.isEligible || offer.eligiblePlans.isEmpty) {
      return null;
    }
    if (s.mySubscription?.hasLiveSubscription == true) return null;
    if (PaywallGateHelper.isPro(context)) return null;
    return offer;
  }

  static Future<bool> isBannerVisible(
    BuildContext context,
    String offerId,
  ) async {
    final uid = _userId(context);
    if (uid == null) return false;
    return !await _isCoolingDown('banner', uid, offerId, bannerSnooze);
  }

  static Future<void> snoozeBanner(BuildContext context, String offerId) async {
    final uid = _userId(context);
    if (uid != null) await _stamp('banner', uid, offerId);
  }

  /// Shows the reminder sheet at most once per session and once per cooldown.
  static Future<void> maybeShowSheet(BuildContext context) async {
    if (_sheetShownThisSession) return;
    final uid = _userId(context);
    if (uid == null) return;
    final bloc = context.read<OffersBloc>();
    if (bloc.state.status == OffersStatus.initial) {
      bloc.add(const OffersLoadRequested(silent: true));
      try {
        await bloc.stream
            .firstWhere((s) => s.status != OffersStatus.loading)
            .timeout(const Duration(seconds: 6));
      } catch (_) {}
    }
    if (!context.mounted) return;
    final offer = promotableOffer(context, bloc.state);
    if (offer == null) return;
    if (await _isCoolingDown('sheet', uid, offer.id, sheetCooldown)) return;
    if (!context.mounted) return;

    _sheetShownThisSession = true;
    await _stamp('sheet', uid, offer.id);
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OfferNudgeSheet(offer: offer),
    );
  }
}

String _money(num amount, String currency) {
  final symbol = currency.toUpperCase() == 'INR' ? '₹' : '$currency ';
  final f = amount == amount.roundToDouble()
      ? NumberFormat('#,##0', 'en_IN').format(amount.toInt())
      : NumberFormat('#,##0.##', 'en_IN').format(amount);
  return '$symbol$f';
}

void _openOffer(BuildContext context) {
  Navigator.of(context).pushNamed(AppRoutes.firstOfferPaywall);
}

/// Compact dismissible card for the home feed.
class OfferNudgeBanner extends StatefulWidget {
  const OfferNudgeBanner({super.key});

  @override
  State<OfferNudgeBanner> createState() => _OfferNudgeBannerState();
}

class _OfferNudgeBannerState extends State<OfferNudgeBanner> {
  bool _snoozed = false;
  String? _checkedOfferId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bloc = context.read<OffersBloc>();
      if (bloc.state.status == OffersStatus.initial) {
        bloc.add(const OffersLoadRequested(silent: true));
      }
    });
  }

  Future<void> _checkSnooze(String offerId) async {
    _checkedOfferId = offerId;
    final visible = await OfferNudgeService.isBannerVisible(context, offerId);
    if (mounted && !visible) setState(() => _snoozed = true);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OffersBloc, OffersState>(
      builder: (context, state) {
        final offer = OfferNudgeService.promotableOffer(context, state);
        if (offer == null || _snoozed) return const SizedBox.shrink();
        if (_checkedOfferId != offer.id) _checkSnooze(offer.id);

        final isDark = Theme.of(context).brightness == Brightness.dark;
        final textPri = isDark
            ? AppColor.darkTextPrimary
            : AppColor.lightTextPrimary;
        final textSec = isDark
            ? AppColor.darkTextSecondary
            : AppColor.lightTextSecondary;
        final intro = _money(offer.introductoryAmount, offer.currency);

        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _openOffer(context),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColor.primaryBlue.withValues(alpha: 0.4),
                  ),
                  gradient: LinearGradient(
                    colors: [
                      AppColor.primaryBlue.withValues(
                        alpha: isDark ? 0.18 : 0.08,
                      ),
                      AppColor.primaryPink.withValues(
                        alpha: isDark ? 0.12 : 0.05,
                      ),
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColor.brandGradient,
                      ),
                      child: const Icon(
                        Icons.workspace_premium_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Offer for you: $intro for ${offer.introductoryDurationLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleSmall.copyWith(
                              color: textPri,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Try Peers Premium and unlock everything',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmall.copyWith(
                              color: textSec,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    FilledButton(
                      onPressed: () => _openOffer(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColor.primaryBlue,
                        foregroundColor: AppColor.white,
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Claim',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Dismiss',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(Icons.close_rounded, size: 18, color: textSec),
                      onPressed: () async {
                        setState(() => _snoozed = true);
                        await OfferNudgeService.snoozeBanner(context, offer.id);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _OfferNudgeSheet extends StatelessWidget {
  const _OfferNudgeSheet({required this.offer});

  final OfferEntity offer;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPri = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSec = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final intro = _money(offer.introductoryAmount, offer.currency);
    final recurring = _money(offer.defaultRecurringAmount, offer.currency);

    return Container(
      padding: EdgeInsets.fromLTRB(
        24,
        14,
        24,
        20 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : AppColor.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: textSec.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColor.brandGradient,
            ),
            child: const Icon(
              Icons.workspace_premium_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'A special offer, just for you',
            textAlign: TextAlign.center,
            style: AppTypography.titleMedium.copyWith(
              color: textPri,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try Peers Premium for ${offer.introductoryDurationLabel} at just $intro.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.copyWith(color: textPri),
          ),
          const SizedBox(height: 4),
          Text(
            'Then from $recurring ${offer.billingCycle}. Cancel anytime.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(color: textSec),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              onPressed: () {
                Navigator.of(context).pop();
                _openOffer(context);
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColor.primaryBlue,
                foregroundColor: AppColor.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'Claim for $intro',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Not now', style: TextStyle(color: textSec)),
          ),
        ],
      ),
    );
  }
}
