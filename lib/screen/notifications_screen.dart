import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/screen/p2p_meetings_screen.dart';
import 'package:unity/screen/referrals_screen.dart';
import 'package:unity/screen/circle_join_requests_screen.dart';
import 'package:unity/screen/register_visitor_history_screen.dart';
import 'package:unity/screen/requirements_screen.dart';
import 'package:unity/screen/testimonials_screen.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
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
      final response = await _apiService.get('/notifications', requiresAuth: true);
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(_apiService.extractErrorMessage(response));
      }

      final decoded = jsonDecode(response.body);
      dynamic data = decoded;
      if (decoded is Map<String, dynamic>) {
        data = decoded['data'] ?? decoded;
      }

      List<Map<String, dynamic>> items = const [];
      if (data is Map<String, dynamic> && data['items'] is List) {
        items = (data['items'] as List).whereType<Map<String, dynamic>>().toList();
      } else if (data is List) {
        items = data.whereType<Map<String, dynamic>>().toList();
      } else if (data is Map<String, dynamic> && data['data'] is List) {
        items = (data['data'] as List).whereType<Map<String, dynamic>>().toList();
      }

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

  String _when(String? iso) {
    if (iso == null || iso.trim().isEmpty) return '—';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return DateFormat('dd,MMM,yyyy').format(dt);
    } catch (_) {
      return iso;
    }
  }

  Map<String, dynamic> _payloadData(Map<String, dynamic> item) {
    final payload = item['payload'];
    if (payload is Map<String, dynamic>) {
      final data = payload['data'];
      if (data is Map<String, dynamic>) return data;
    }
    return const <String, dynamic>{};
  }

  String _titleFor(Map<String, dynamic> item) {
    final payload = item['payload'];
    if (payload is Map<String, dynamic>) {
      final t = payload['title']?.toString().trim();
      if (t != null && t.isNotEmpty) return t;
      final data = _payloadData(item);
      final dt = data['title']?.toString().trim();
      if (dt != null && dt.isNotEmpty) return dt;
    }
    final type = item['type']?.toString().trim();
    return (type == null || type.isEmpty) ? 'Notification' : type;
  }

  String _bodyFor(Map<String, dynamic> item) {
    final payload = item['payload'];
    if (payload is Map<String, dynamic>) {
      final b = payload['body']?.toString().trim();
      if (b != null && b.isNotEmpty) return b;
      final data = _payloadData(item);
      final db = data['body']?.toString().trim();
      if (db != null && db.isNotEmpty) return db;
    }
    return '';
  }

  Future<void> _openTarget(Map<String, dynamic> item) async {
    final data = _payloadData(item);
    final activityType = data['activity_type']?.toString().trim() ?? '';
    final payload = item['payload'];
    final notificationType = (payload is Map<String, dynamic>)
        ? payload['notification_type']?.toString().trim() ?? ''
        : '';
    final notifiableType = (payload is Map<String, dynamic>)
        ? payload['notifiable_type']?.toString().trim() ?? ''
        : '';
    final itemType = item['type']?.toString().trim() ?? '';

    Widget? target;

    // Circle join request notifications (payload-driven)
    final nt = notificationType.toLowerCase();
    final it = itemType.toLowerCase();
    final ntt = notifiableType.toLowerCase();
    if ((nt.contains('circle') && nt.contains('join')) ||
        (it.contains('circle') && it.contains('join')) ||
        // Some backends use notification_type like "circle_request" or similar.
        nt.contains('circle') ||
        it.contains('circle') ||
        // If backend provides a notifiable type that is a Circle-related model.
        ntt.contains('circle')) {
      target = const CircleJoinRequestsScreen(initialTab: 1);
    }

    if (target == null) {
    switch (activityType) {
      case 'business_deal':
        target = const BusinessDealsScreen(initialTab: 1);
        break;
      case 'testimonial':
        target = const TestimonialsScreen();
        break;
      case 'referral':
        target = const ReferralsScreen();
        break;
      case 'requirement':
        target = const RequirementsScreen();
        break;
      case 'p2p_meeting':
        target = const P2PMeetingsScreen();
        break;
      case 'visitor_registration':
        target = const RegisterVisitorHistoryScreen();
        break;
    }
    }

    if (target == null) return;
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => target!));
  }

  Widget _notificationTile(Map<String, dynamic> item) {
    final title = _titleFor(item);
    final body = _bodyFor(item);
    final createdAt = item['created_at']?.toString();
    final when = _when(createdAt);
    return InkWell(
      onTap: () => _openTarget(item),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColor.cardBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: AppTypography.titleSmall
                              .withColor(AppColor.textHeading),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        when,
                        style: AppTypography.captionSmall
                            .withColor(AppColor.textSecondary),
                        textAlign: TextAlign.right,
                      ),
                    ],
                  ),
                  if (body.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      body,
                      style: AppTypography.bodySmall
                          .withColor(AppColor.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, color: Colors.grey),
          ],
        ),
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
          icon: const Icon(Icons.arrow_back_ios_new,
              size: 20, color: AppColor.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Notifications',
          style: AppTypography.title.withColor(AppColor.textHeading),
        ),
        centerTitle: true,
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
                            'Could not load notifications',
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
                                          'No notifications yet',
                                          style: AppTypography.titleSmall
                                              .withColor(AppColor.textHeading),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  ..._items.map(_notificationTile),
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

