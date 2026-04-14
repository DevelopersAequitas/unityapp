import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class LifeImpactHistoryScreen extends StatefulWidget {
  const LifeImpactHistoryScreen({super.key});

  @override
  State<LifeImpactHistoryScreen> createState() => _LifeImpactHistoryScreenState();
}

class _LifeImpactHistoryScreenState extends State<LifeImpactHistoryScreen> {
  final ApiService _apiService = ApiService();

  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response =
          await _apiService.get('/life-impact/history', requiresAuth: true);
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(_apiService.extractErrorMessage(response));
      }

      final decoded = jsonDecode(response.body);
      final data = (decoded is Map<String, dynamic>) ? decoded['data'] : null;
      final itemsRaw = (data is Map<String, dynamic>) ? data['items'] : null;

      final items = (itemsRaw is List)
          ? itemsRaw.whereType<Map<String, dynamic>>().toList()
          : const <Map<String, dynamic>>[];

      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.trim().isEmpty) return '—';
    try {
      final dt = DateTime.parse(iso).toLocal();
      final month = DateFormat('MMM').format(dt).toLowerCase();
      return '${dt.day},$month,${dt.year}';
    } catch (_) {
      return iso;
    }
  }

  /// Capitalizes the first letter of each whitespace-separated word.
  String _capitalizeWords(String s) {
    if (s.trim().isEmpty) return s;
    return s
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((word) {
          return word[0].toUpperCase() +
              (word.length > 1 ? word.substring(1).toLowerCase() : '');
        })
        .join(' ');
  }

  Widget _itemCard(Map<String, dynamic> item) {
    final titleRaw = item['title']?.toString().trim() ?? '';
    final descriptionRaw = item['description']?.toString().trim() ?? '';
    final activityTypeRaw = item['activity_type']?.toString().trim() ?? '';

    final title = titleRaw.isEmpty ? '' : _capitalizeWords(titleRaw);
    final description =
        descriptionRaw.isEmpty ? '' : _capitalizeWords(descriptionRaw);
    final activityType = activityTypeRaw.isEmpty
        ? ''
        : _capitalizeWords(activityTypeRaw.replaceAll('_', ' '));
    final impactValueRaw = item['impact_value'];
    final impactValue = (impactValueRaw is num)
        ? impactValueRaw.toInt()
        : int.tryParse(impactValueRaw?.toString() ?? '') ?? 0;
    final createdAt = item['created_at']?.toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColor.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title.isEmpty ? 'Life Impact' : title,
                  style: AppTypography.titleSmall.withColor(AppColor.textHeading),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFDBEAFE)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt_rounded,
                        size: 16, color: AppColor.primary),
                    const SizedBox(width: 4),
                    Text(
                      '+$impactValue',
                      style: AppTypography.captionSmall
                          .withColor(AppColor.primary)
                          .semiBold,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              description,
              style: AppTypography.bodySmall.withColor(AppColor.textSecondary),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              if (activityType.isNotEmpty) ...[
                const Icon(Icons.category_outlined,
                    size: 16, color: AppColor.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    activityType,
                    style:
                        AppTypography.captionSmall.withColor(AppColor.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ] else
                const Spacer(),
              const Icon(Icons.schedule,
                  size: 16, color: AppColor.textSecondary),
              const SizedBox(width: 6),
              Text(
                _formatDate(createdAt),
                style: AppTypography.captionSmall.withColor(AppColor.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColor.background,
        elevation: 0,
        scrolledUnderElevation: 1,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            size: 20,
            color: AppColor.textPrimary,
          ),
          onPressed: () {
            final nav = Navigator.of(context);
            if (nav.canPop()) {
              nav.pop();
            }
          },
        ),
        centerTitle: false,
        title: Text(
          'Lives Impacted',
          style: AppTypography.title.withColor(AppColor.textHeading),
          textAlign: TextAlign.start,
        ),
      ),
      body: SafeArea(
        child: _loading
            ? Center(
                child: CircularProgressIndicator(
                  color: AppColor.primary,
                  strokeWidth: 2.5,
                ),
              )
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Could not load life impact history',
                            style: AppTypography.titleSmall
                                .withColor(AppColor.textHeading),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: AppTypography.bodySmall
                                .withColor(AppColor.textSecondary),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: _load,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.buttonbackgroundcolor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 700;
                      final maxW = isWide ? 640.0 : constraints.maxWidth;
                      final horizontal = isWide ? 24.0 : 16.0;

                      return Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: maxW),
                          child: RefreshIndicator(
                            onRefresh: _load,
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: EdgeInsets.fromLTRB(
                                  horizontal, 12, horizontal, 16),
                              children: [
                                if (_items.isEmpty)
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border:
                                          Border.all(color: AppColor.cardBorder),
                                    ),
                                    child: Column(
                                      children: [
                                        Icon(Icons.inbox_outlined,
                                            size: 52,
                                            color: Colors.grey.shade400),
                                        const SizedBox(height: 10),
                                        Text(
                                          'No history yet',
                                          style: AppTypography.titleSmall
                                              .withColor(AppColor.textHeading),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  ..._items.map(_itemCard),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

