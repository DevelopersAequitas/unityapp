import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/circles/domain/entities/circle_category_entity.dart';
import 'package:unity_app/features/circles/domain/entities/circle_entity.dart';
import 'package:unity_app/features/circles/domain/entities/circle_open_category_entity.dart';
import 'package:unity_app/features/circles/domain/usecases/get_circle_open_categories_usecase.dart';
import 'package:unity_app/features/circles/presentation/widgets/circle_icon_helper.dart';

class CircleJoinVacancyCandidate {
  final String circleId;
  final String circleName;
  final String? circleKey;
  final String? iconUrl;
  final List<List<String>> requiredCategoryPaths;

  const CircleJoinVacancyCandidate({
    required this.circleId,
    required this.circleName,
    this.circleKey,
    this.iconUrl,
    this.requiredCategoryPaths = const [],
  });

  CircleJoinVacancyCandidate copyWith({
    List<List<String>>? requiredCategoryPaths,
  }) =>
      CircleJoinVacancyCandidate(
        circleId: circleId,
        circleName: circleName,
        circleKey: circleKey,
        iconUrl: iconUrl,
        requiredCategoryPaths:
            requiredCategoryPaths ?? this.requiredCategoryPaths,
      );
}

class _VacancySource {
  final String id;
  final String name;
  final String? categoryName;
  final String? categoryKey;
  final String? iconUrl;
  final CircleEntity? circle;
  final List<List<String>> requiredPaths;
  final bool isMember;

  const _VacancySource({
    required this.id,
    required this.name,
    required this.isMember,
    this.categoryName,
    this.categoryKey,
    this.iconUrl,
    this.circle,
    this.requiredPaths = const [],
  });
}

class _OpenSeat {
  final CircleOpenCategoryEntity category;
  final List<String> path;

  const _OpenSeat(this.category, this.path);

  String get name => path.last;
  String get label => path.join(' · ');
}

class _ResolvedVacancy {
  final _VacancySource source;
  final _OpenSeat seat;

  const _ResolvedVacancy(this.source, this.seat);
}

List<_OpenSeat> _flattenOpenSeats(List<CircleOpenCategoryEntity> roots) {
  final seats = <_OpenSeat>[];
  void visit(CircleOpenCategoryEntity node, List<String> parentPath) {
    if (node.isClosed) return;
    final path = [
      ...parentPath,
      if (node.name.trim().isNotEmpty) node.name.trim(),
    ];
    if (node.children.isEmpty) {
      if (path.isNotEmpty) seats.add(_OpenSeat(node, path));
      return;
    }
    for (final child in node.children) {
      visit(child, path);
    }
  }

  for (final root in roots) {
    visit(root, const []);
  }
  return seats;
}

String _normalizeCategoryPathPart(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
    .trim();

_OpenSeat? _findExactOpenSeat(
  List<_OpenSeat> seats,
  List<List<String>> requiredPaths,
) {
  final normalizedPaths = requiredPaths
      .map(
        (path) => path
            .map(_normalizeCategoryPathPart)
            .where((part) => part.isNotEmpty)
            .toList(),
      )
      .where((path) => path.isNotEmpty)
      .toList();
  for (final seat in seats) {
    final openPath = seat.path.map(_normalizeCategoryPathPart).toList();
    if (normalizedPaths.any(
      (path) => path.length == openPath.length &&
          List.generate(
            path.length,
            (index) => path[index] == openPath[index],
          ).every((matches) => matches),
    )) {
      return seat;
    }
  }
  return null;
}

class _OpenCategoriesCacheEntry {
  final DateTime requestedAt;
  final Future<List<CircleOpenCategoryEntity>> future;

  const _OpenCategoriesCacheEntry(this.requestedAt, this.future);
}

final Map<String, _OpenCategoriesCacheEntry> _openCategoriesCache = {};
const _openCategoriesCacheTtl = Duration(seconds: 30);

Future<List<CircleOpenCategoryEntity>> _getOpenCategoriesCached(
  BuildContext context,
  String circleId,
) {
  final cacheKey = circleId.trim().toLowerCase();
  final existing = _openCategoriesCache[cacheKey];
  if (existing != null &&
      DateTime.now().difference(existing.requestedAt) <
          _openCategoriesCacheTtl) {
    return existing.future;
  }

  final useCase = context.read<GetCircleOpenCategoriesUseCase>();
  late final _OpenCategoriesCacheEntry entry;
  final future = useCase(circleId).catchError((Object error) {
    if (identical(_openCategoriesCache[cacheKey], entry)) {
      _openCategoriesCache.remove(cacheKey);
    }
    return <CircleOpenCategoryEntity>[];
  });
  entry = _OpenCategoriesCacheEntry(DateTime.now(), future);
  _openCategoriesCache[cacheKey] = entry;
  return future;
}

Future<_ResolvedVacancy?> _resolveVacancy(
  BuildContext context,
  List<_VacancySource> sources,
) async {
  final results = await Future.wait(
    sources.map(
      (source) => _getOpenCategoriesCached(context, source.id),
    ),
  );

  for (var index = 0; index < sources.length; index++) {
    final source = sources[index];
    final seats = _flattenOpenSeats(results[index]);
    final seat = source.isMember
        ? (seats.isEmpty ? null : seats.first)
        : _findExactOpenSeat(seats, source.requiredPaths);
    if (seat != null) return _ResolvedVacancy(source, seat);
  }
  return null;
}

class _CircleVacancyLoadingCard extends StatelessWidget {
  const _CircleVacancyLoadingCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColor.darkSurface : Colors.white;
    final barColor = isDark ? AppColor.darkBorder : AppColor.lightBorder;

    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: barColor,
        borderRadius: BorderRadius.circular(height / 2),
      ),
    );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: barColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: barColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [bar(150, 13), const SizedBox(height: 6), bar(88, 9)],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(height: 1, color: barColor),
          const SizedBox(height: 10),
          bar(72, 17),
          const SizedBox(height: 8),
          bar(205, 16),
          const SizedBox(height: 6),
          bar(150, 12),
          const SizedBox(height: 12),
          bar(112, 36),
        ],
      ),
    );
  }
}

/// Shows the referral widget only when one of the member's own circles has an
/// open category. One card represents the first matching circle.
class CircleReferralVacancyFeedCard extends StatefulWidget {
  final List<CircleEntity> circles;

  const CircleReferralVacancyFeedCard({super.key, required this.circles});

  @override
  State<CircleReferralVacancyFeedCard> createState() =>
      _CircleReferralVacancyFeedCardState();
}

class _CircleReferralVacancyFeedCardState
    extends State<CircleReferralVacancyFeedCard> {
  late final Future<_ResolvedVacancy?> _vacancy = _resolveVacancy(
    context,
    widget.circles
        .where((circle) => circle.id.trim().isNotEmpty)
        .map(
          (circle) => _VacancySource(
            id: circle.id.trim(),
            name: circle.name,
            categoryName: circle.category,
            categoryKey: circle.circleKey,
            circle: circle,
            isMember: true,
          ),
        )
        .toList(),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<_ResolvedVacancy?>(
    future: _vacancy,
    builder: (context, snapshot) {
      final vacancy = snapshot.data;
      if (snapshot.connectionState != ConnectionState.done) {
        return const _CircleVacancyLoadingCard();
      }
      if (vacancy == null) {
        return const SizedBox.shrink();
      }
      return CircleVacancyPostCard(
        circle: vacancy.source.circle,
        circleId: vacancy.source.id,
        circleName: vacancy.source.name,
        circleCategoryName: vacancy.source.categoryName,
        circleKey: vacancy.source.categoryKey,
        iconUrl: vacancy.source.iconUrl,
        openSeatPath: vacancy.seat.label,
        openSeatName: vacancy.seat.name,
        openSeatCategoryId: vacancy.seat.category.id,
        openSeatCategoryLevel: vacancy.seat.category.level,
        isReferral: true,
      );
    },
  );
}

/// Shows the join widget only when an unjoined circle has an open seat whose
/// complete category path matches one of the member's profile category paths.
class CircleJoinOpportunityFeedCard extends StatefulWidget {
  final List<CircleJoinVacancyCandidate> candidates;

  const CircleJoinOpportunityFeedCard({
    super.key,
    required this.candidates,
  });

  @override
  State<CircleJoinOpportunityFeedCard> createState() =>
      _CircleJoinOpportunityFeedCardState();
}

class _CircleJoinOpportunityFeedCardState
    extends State<CircleJoinOpportunityFeedCard> {
  late final Future<_ResolvedVacancy?> _vacancy = _resolveVacancy(
    context,
    widget.candidates
        .where((candidate) => candidate.circleId.trim().isNotEmpty)
        .map(
          (candidate) => _VacancySource(
            id: candidate.circleId.trim(),
            name: candidate.circleName,
            categoryName: candidate.circleName,
            categoryKey: candidate.circleKey,
            iconUrl: candidate.iconUrl,
            requiredPaths: candidate.requiredCategoryPaths,
            isMember: false,
          ),
        )
        .toList(),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<_ResolvedVacancy?>(
    future: _vacancy,
    builder: (context, snapshot) {
      final vacancy = snapshot.data;
      if (snapshot.connectionState != ConnectionState.done) {
        return const _CircleVacancyLoadingCard();
      }
      if (vacancy == null) {
        return const SizedBox.shrink();
      }
      return CircleVacancyPostCard(
        circleId: vacancy.source.id,
        circleName: vacancy.source.name,
        circleCategoryName: vacancy.source.categoryName,
        circleKey: vacancy.source.categoryKey,
        iconUrl: vacancy.source.iconUrl,
        openSeatPath: vacancy.seat.label,
        openSeatName: vacancy.seat.name,
        openSeatCategoryId: vacancy.seat.category.id,
        openSeatCategoryLevel: vacancy.seat.category.level,
        isReferral: false,
      );
    },
  );
}

/// Post-style design shared by the referral and join circle widgets.
class CircleVacancyPostCard extends StatelessWidget {
  final CircleEntity? circle;
  final String circleId;
  final String circleName;
  final String? circleCategoryName;
  final String? circleKey;
  final String? iconUrl;
  final String openSeatPath;
  final String openSeatName;
  final String openSeatCategoryId;
  final int openSeatCategoryLevel;
  final bool isReferral;

  const CircleVacancyPostCard({
    super.key,
    this.circle,
    required this.circleId,
    required this.circleName,
    this.circleCategoryName,
    this.circleKey,
    this.iconUrl,
    required this.openSeatPath,
    required this.openSeatName,
    required this.openSeatCategoryId,
    required this.openSeatCategoryLevel,
    required this.isReferral,
  });

  void _openReferFlow(BuildContext context) {
    final memberCircle = circle;
    if (memberCircle == null) return;
    Navigator.of(context).pushNamed(
      AppRoutes.circleCategories,
      arguments: {'circle': memberCircle, 'initialTab': 0},
    );
  }

  void _openCircle(BuildContext context) {
    Navigator.of(context).pushNamed(
      AppRoutes.circleDetails,
      arguments: circle ?? {'circleId': circleId, 'circleName': circleName},
    );
  }

  void _openJoinFlow(BuildContext context) {
    Navigator.of(context).pushNamed(
      AppRoutes.circleJoin,
      arguments: {
        'circleId': circleId,
        'defaultSectorName': circleName,
        'defaultSectorId': circleId,
        'preselectedCategory': CircleCategoryEntity(
          id: openSeatCategoryId,
          name: openSeatName,
          level: openSeatCategoryLevel,
        ),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final secondaryText = isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary;
    final categoryIcon = CircleIconHelper.getCategoryConfig(
      circleCategoryName ?? circle?.category ?? circleName,
      circleKey ?? circle?.circleKey,
    );
    final categoryImageUrl = categoryIcon.assetPath == null
        ? (iconUrl?.trim().isNotEmpty == true
              ? MediaUrlUtils.resolve(iconUrl!.trim())
              : (circle?.logoUrl?.trim().isNotEmpty == true
                    ? MediaUrlUtils.resolve(circle!.logoUrl!.trim())
                    : null))
        : null;
    final location = circle?.formattedLocation.trim() ?? '';
    final headline = isReferral
        ? 'Know a $openSeatName peer?'
        : '$openSeatName seat open${location.isNotEmpty ? ' in $location' : ''}';
    final description = isReferral
        ? 'Your circle has an open seat for $openSeatName.'
        : 'Explore the circle and see if it fits your business.';

    Widget logo() {
      if (categoryIcon.assetPath != null || categoryImageUrl == null) {
        return categoryIcon.buildIcon(
          size: 26,
          color: categoryIcon.tintColor,
        );
      }
      return CachedNetworkImage(
        imageUrl: categoryImageUrl,
        width: 38,
        height: 38,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => categoryIcon.buildIcon(
          size: 26,
          color: categoryIcon.tintColor,
        ),
      );
    }

    final primaryButtonStyle = ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFF0866D9),
      foregroundColor: Colors.white,
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
    );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : const Color(0xFFE4E8EF),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.035),
            blurRadius: 7,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: categoryIcon.bgTint,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: ClipOval(child: logo()),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  circleName,
                  softWrap: true,
                  style: TextStyle(
                    color: primaryText,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            color: isDark ? AppColor.darkBorder : const Color(0xFFE6EAF0),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFE4F6F5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'OPEN SEAT',
              style: TextStyle(
                color: Color(0xFF0C8587),
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.35,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            headline,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: primaryText,
              fontSize: 16,
              height: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: secondaryText, fontSize: 12, height: 1.35),
          ),
          const SizedBox(height: 10),
          if (isReferral)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _openReferFlow(context),
                    style: primaryButtonStyle,
                    child: const Text('Refer a peer'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _openCircle(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF245C9F),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      side: const BorderSide(color: Color(0xFFB8C6D8)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Text('View circle'),
                  ),
                ),
              ],
            )
          else
            ElevatedButton(
              onPressed: () => _openJoinFlow(context),
              style: primaryButtonStyle,
              child: const Text('See if I fit'),
            ),
        ],
      ),
    );
  }
}
