import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/features/circle_details/presentation/bloc/circle_details_bloc.dart';
import 'package:unity/features/circle_details/domain/usecases/circle_details_usecases.dart';
import 'package:unity/features/circle_details/data/repositories_impl/circle_details_repository_impl.dart';
import 'package:unity/features/circle_details/data/datasources/circle_details_remote_data_source.dart';
import 'package:unity/features/circle_details/presentation/screens/circle_details_screen.dart'
    as migrated;
import 'package:unity/services/app_navigation_service.dart';
import '../../domain/entities/profile_entity.dart';
import 'package:intl/intl.dart';

class ProfileCirclesSection extends StatelessWidget {
  final List<CircleJoinEntity> circles;
  final double Function(double) scaleFor;
  final VoidCallback? onSeeAll;
  final Function(CircleJoinEntity)? onCircleTap;
  final bool isOwnProfile;

  const ProfileCirclesSection({
    super.key,
    required this.circles,
    required this.scaleFor,
    this.onSeeAll,
    this.onCircleTap,
    this.isOwnProfile = false,
  });

  @override
  Widget build(BuildContext context) {
    if (circles.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header with tappable "See all"
        Row(
          children: [
            Text(
              'Circles Joined'.toUpperCase(),
              style: AppTypography.caption.copyWith(
                color: AppColor.textTertiary,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: onSeeAll ?? () => _navigateToCirclesTab(context),
              child: Row(
                children: [
                  Text(
                    'See all',
                    style: TextStyle(
                      fontSize: scaleFor(12),
                      fontWeight: FontWeight.w600,
                      color: AppColor.primary,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: scaleFor(16),
                    color: AppColor.primary,
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: scaleFor(10)),
        // Cards
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(scaleFor(14)),
            border: Border.all(color: AppColor.borderLight),
          ),
          child: Column(
            children: [
              for (int i = 0; i < circles.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColor.borderLight,
                    indent: scaleFor(16),
                    endIndent: scaleFor(16),
                  ),
                // Each circle row
                _buildCircleRow(context, circles[i], i == 0, i == circles.length - 1),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCircleRow(BuildContext context, CircleJoinEntity circle, bool isFirst, bool isLast) {
    final dateFormat = DateFormat('MMM dd, yyyy');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: isFirst && !isOwnProfile
                ? BorderRadius.vertical(top: Radius.circular(scaleFor(14)))
                : isLast && !isOwnProfile
                ? BorderRadius.vertical(bottom: Radius.circular(scaleFor(14)))
                : BorderRadius.zero,
            onTap: onCircleTap != null
                ? () => onCircleTap!(circle)
                : () => _navigateToCircleDetails(context, circle),
            child: Padding(
              padding: EdgeInsets.all(scaleFor(14)),
              child: Row(
                children: [
                  // Circle logo/icon
                  Container(
                    width: scaleFor(40),
                    height: scaleFor(40),
                    decoration: BoxDecoration(
                      color: AppColor.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                      image: _isValidLogoUrl(circle.logoUrl)
                          ? DecorationImage(
                              image: NetworkImage(_formatLogoUrl(circle.logoUrl!)),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: !_isValidLogoUrl(circle.logoUrl)
                        ? Padding(
                            padding: EdgeInsets.all(scaleFor(6)),
                            child: Image.asset(
                              'assets/circlelogo.png',
                              fit: BoxFit.contain,
                            ),
                          )
                        : null,
                  ),
                  SizedBox(width: scaleFor(12)),
                  // Name + chips
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          circle.name,
                          style: TextStyle(
                            color: AppColor.textHeading,
                            fontWeight: FontWeight.w700,
                            fontSize: scaleFor(14),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: scaleFor(5)),
                        Wrap(
                          spacing: scaleFor(6),
                          runSpacing: scaleFor(4),
                          children: [
                            _buildChip(
                              'Join Since: ${dateFormat.format(circle.joinedAt)}',
                              Colors.green,
                            ),
                            if (circle.endsAt != null)
                              _buildChip(
                                'Valid Till: ${dateFormat.format(circle.endsAt!)}',
                                Colors.orange,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: scaleFor(8)),
                  // if (isOwnProfile)
                  //   ElevatedButton(
                  //     onPressed: () {
                  //       // Handle renew action here
                  //     },
                  //     style: ElevatedButton.styleFrom(
                  //       elevation: 0,
                  //       backgroundColor: AppColor.primary,
                  //       shape: RoundedRectangleBorder(
                  //         borderRadius: BorderRadius.circular(24),
                  //       ),
                  //       padding: EdgeInsets.symmetric(horizontal: scaleFor(16), vertical: scaleFor(8)),
                  //       minimumSize: Size.zero,
                  //       tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  //     ),
                  //     child: Text(
                  //       'RENEW',
                  //       style: TextStyle(
                  //         color: Colors.white,
                  //         fontSize: scaleFor(11),
                  //         fontWeight: FontWeight.w700,
                  //         letterSpacing: 0.5,
                  //       ),
                  //     ),
                  //   )
                  // else
                    Icon(
                      Icons.chevron_right,
                      size: scaleFor(18),
                      color: AppColor.textTertiary,
                    ),
                ],
              ),
            ),
          ),
        ),

      ],
    );
  }

  Widget _buildChip(String text, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: scaleFor(8),
        vertical: scaleFor(3),
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(scaleFor(6)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color.withValues(alpha: 0.85),
          fontSize: scaleFor(10),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  bool _isValidLogoUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    if (url.startsWith('http')) return true;
    if (url.contains('.') && (url.contains('/') || url.contains('\\'))) {
      return true;
    }
    return false;
  }

  String _formatLogoUrl(String url) {
    if (url.startsWith('http')) return url;
    const baseUrl = 'https://peersunity.com';
    if (url.startsWith('/')) return '$baseUrl$url';
    return '$baseUrl/$url';
  }

  // ── Navigation helpers ──────────────────────────────────────────────────

  /// "See all" → switch to Circles tab on the Main Layout.
  void _navigateToCirclesTab(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
    AppNavigationService.instance.switchTab(3, circlesSubTab: 0);
  }

  /// Tap on a circle row → open that circle's detail page.
  void _navigateToCircleDetails(BuildContext context, CircleJoinEntity circle) {
    final repository = CircleDetailsRepositoryImpl(
      CircleDetailsRemoteDataSourceImpl(ApiService()),
    );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => CircleDetailsBloc(
            getCircleDetailsUseCase: GetCircleDetailsUseCase(repository),
            getCircleMembersUseCase: GetCircleMembersUseCase(repository),
            checkJoinRequestUseCase: CheckJoinRequestUseCase(repository),
          ),
          child: migrated.CircleDetailsScreen(
            circleId: circle.id,
            initialName: circle.name,
          ),
        ),
      ),
    );
  }


}
