import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../../../core/widgets/app_highlight_wrapper.dart';
import '../../../membership/domain/entities/offer_entities.dart';
import '../../../membership/presentation/bloc/offers_bloc.dart';
import '../../../membership/presentation/bloc/offers_state.dart';
import '../../../membership/presentation/widgets/offer_promotion.dart';
import '../../domain/entities/profile_entity.dart';

class ProfileMembershipCard extends StatelessWidget {
  final ProfileEntity profile;
  final bool highlightMembership;

  const ProfileMembershipCard({
    super.key,
    required this.profile,
    this.highlightMembership = false,
  });

  @override
  Widget build(BuildContext context) {
    final statusLabel =
        profile.membershipStatusLabel ??
        (profile.membershipStatus != null
            ? profile.membershipStatus!.replaceAll('_', ' ').toUpperCase()
            : 'Member');

    final dateRange = AppDateFormatter.formatRange(
      profile.membershipStartsAt,
      profile.membershipEndsAt,
      defaultValue: 'Active',
    );

    final cardContent = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColor.lightSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColor.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_outlined,
                size: 18,
                color: AppColor.primaryBlue,
              ),
              const SizedBox(width: 6),
              Text(
                'Membership',
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                  color: AppColor.lightTextPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColor.primaryBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  statusLabel,
                  style: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.w500,
                    color: AppColor.primaryBlue,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColor.lightSurfaceSubtle,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 13,
                  color: AppColor.lightTextTertiary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Validity:',
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 11,
                    color: AppColor.lightTextTertiary,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    dateRange,
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColor.lightTextPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 34,
            child: OutlinedButton.icon(
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.membershipPaywall),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColor.primaryBlue,
                side: const BorderSide(color: AppColor.primaryBlue, width: 0.8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(Icons.auto_awesome, size: 14),
              label: Text(
                profile.isPro ? 'Manage / Renew Plan' : 'Upgrade to Pro',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          if (!profile.isPro) _ProfileProOffer(key: ValueKey(profile.id)),
        ],
      ),
    );

    if (!highlightMembership) return cardContent;

    return AppHighlightWrapper(
      isHighlighted: true,
      borderRadius: BorderRadius.circular(10),
      child: cardContent,
    );
  }
}

class _ProfileProOffer extends StatefulWidget {
  const _ProfileProOffer({super.key});

  @override
  State<_ProfileProOffer> createState() => _ProfileProOfferState();
}

class _ProfileProOfferState extends State<_ProfileProOffer>
    with SingleTickerProviderStateMixin {
  late Future<OfferEntity?> _offer;
  late final AnimationController _shineController;

  @override
  void initState() {
    super.initState();
    _shineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();
    _offer = loadPromotableOffer(context);
  }

  @override
  void dispose() {
    _shineController.dispose();
    super.dispose();
  }

  Future<void> _openOffer() async {
    await Navigator.of(context).pushNamed(AppRoutes.membershipPaywall);
    if (!mounted) return;
    setState(() {
      _offer = loadPromotableOffer(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<OfferEntity?>(
      future: _offer,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox.shrink();
        }

        if (context.read<OffersBloc?>() == null) return const SizedBox.shrink();

        return BlocBuilder<OffersBloc, OffersState>(
          builder: (context, state) {
            final current = state.primaryOffer;
            if (!state.offersConfirmed ||
                !state.hasClaimableOffer ||
                current == null) {
              return const SizedBox.shrink();
            }
            final price = formatOfferPrice(current);
            final recurring = formatOfferPrice(current, recurring: true);
            return AnimatedBuilder(
              animation: _shineController,
              builder: (context, _) {
                final shineX = -1.5 + (_shineController.value * 3);
                return Container(
                  margin: const EdgeInsets.only(top: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFFEAF2FF),
                        const Color(0xFFF5EEFF),
                        const Color(0xFFFFF0F5),
                      ],
                    ),
                    border: Border.all(
                      color: AppColor.primaryBlue.withValues(alpha: 0.3),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColor.primaryBlue.withValues(
                          alpha: 0.07 + (_shineController.value * 0.04),
                        ),
                        blurRadius: 12,
                        spreadRadius: 0.5,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(11, 10, 4, 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.auto_awesome_rounded,
                                          size: 13,
                                          color: AppColor.primaryBlue,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'OFFER FOR YOU',
                                          style: AppTypography.labelSmall
                                              .copyWith(
                                                color: AppColor.primaryBlue,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.6,
                                                fontSize: 9.5,
                                              ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Try ${current.introductoryDurationLabel} for $price',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColor.lightTextPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Then $recurring ${current.billingCycle}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.labelSmall.copyWith(
                                        color: AppColor.lightTextSecondary,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 4),
                              TextButton(
                                onPressed: _openOffer,
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColor.primaryBlue,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  minimumSize: const Size(0, 36),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'View offer',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(width: 2),
                                    Icon(Icons.arrow_forward_rounded, size: 15),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Align(
                              alignment: Alignment(shineX, 0),
                              child: Transform.rotate(
                                angle: -0.28,
                                child: Container(
                                  width: 28,
                                  height: 100,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.white.withValues(alpha: 0),
                                        Colors.white.withValues(alpha: 0.4),
                                        Colors.white.withValues(alpha: 0),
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
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
