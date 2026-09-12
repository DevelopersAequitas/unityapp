import 'package:flutter/material.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/models/notification_payload_models.dart';
import 'package:unity/features/circles/data/datasources/circle_remote_data_source.dart';
import 'package:unity/features/circles/presentation/widgets/circle_card.dart';
import 'package:unity/features/circles/domain/entities/circle_entity.dart';

class CategoryCirclesScreen extends StatefulWidget {
  final CircleCategoryModel category;

  const CategoryCirclesScreen({super.key, required this.category});

  @override
  State<CategoryCirclesScreen> createState() => _CategoryCirclesScreenState();
}

class _CategoryCirclesScreenState extends State<CategoryCirclesScreen> {
  final CircleRemoteDataSource _dataSource = CircleRemoteDataSourceImpl(
    ApiService(),
  );

  bool _isLoading = true;
  String? _errorMessage;
  List<CircleEntity> _matchingCircles = [];
  List<CircleEntity> _myCircles = [];
  List<dynamic> _joinRequests = []; // CircleJoinRequestEntity

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _dataSource.getAllCircles(),
        _dataSource.getMyCircles(),
        _dataSource.getMyJoinRequests(),
      ]);

      final allCircles = results[0] as List<CircleEntity>;
      _myCircles = results[1] as List<CircleEntity>;
      _joinRequests = results[2];

      _matchingCircles = allCircles.where((circle) {
        final idMatch = circle.id == widget.category.categoryId;
        final catMatch = circle.categories.any((c) {
          final cId = c['id']?.toString() ?? '';
          final cName =
              c['name']?.toString() ?? c['category_name']?.toString() ?? '';
          return cId == widget.category.categoryId ||
              cName.trim().toLowerCase() ==
                  widget.category.name.trim().toLowerCase();
        });
        final industryMatch = circle.industryTag.toLowerCase().contains(widget.category.name.toLowerCase()) ||
            widget.category.name.toLowerCase().contains(circle.industryTag.toLowerCase());
        final nameMatch = circle.name.toLowerCase().contains(widget.category.name.toLowerCase()) ||
            widget.category.name.toLowerCase().contains(circle.name.toLowerCase());
        return idMatch || catMatch || industryMatch || nameMatch;
      }).toList();

      if (_matchingCircles.isEmpty) {
        _matchingCircles = allCircles;
      }

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load circles: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);

    return Container(
      decoration: BoxDecoration(gradient: AppColor.screenGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: SharedAppBar(titleText: widget.category.name),
        body: _buildBody(scaleFor),
      ),
    );
  }

  Widget _buildBody(double Function(double) scaleFor) {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: AppColor.primary),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  color: AppColor.error,
                  size: 64,
                ),
                const SizedBox(height: 16),
                Text(
                  _errorMessage!,
                  style: AppTypography.body,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _fetchData,
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  label: const Text('Try Again'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_matchingCircles.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColor.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.group_off_rounded,
                  color: AppColor.primary,
                  size: 48,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'No Circles Found',
                style: AppTypography.title.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'There are no active circles in this category at the moment. Please explore other categories.',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColor.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchData,
      color: AppColor.primary,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        itemCount: _matchingCircles.length,
        itemBuilder: (context, index) {
          final circle = _matchingCircles[index];
          final isJoinedEffective = _myCircles.any((c) => c.id == circle.id) ||
              _joinRequests.any((r) {
                final cId = (r is CircleJoinRequestEntity)
                    ? r.circleId
                    : (r.circleId ?? '');
                final s = (r is CircleJoinRequestEntity)
                    ? r.status.toLowerCase()
                    : (r.status ?? '').toString().toLowerCase();
                return cId == circle.id && s == 'approved';
              });
          final isPending = _joinRequests.any(
            (r) =>
                ((r is CircleJoinRequestEntity)
                    ? r.circleId
                    : (r.circleId ?? '')) == circle.id &&
                ((r is CircleJoinRequestEntity)
                    ? r.status.toLowerCase()
                    : (r.status ?? '').toString().toLowerCase()).startsWith('pending'),
          );

          return CircleCard(
            circle: circle,
            isJoinedEffective: isJoinedEffective,
            isPending: isPending,
            scaleFor: scaleFor,
            onRefresh: _fetchData,
          );
        },
      ),
    );
  }
}
