import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/impact_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

/// Fallback: if the analyzer is seeing an older `ImpactService` without
/// `fetchMyImpacts`, this extension provides it.
extension ImpactServiceMyImpacts on ImpactService {
  Future<Map<String, dynamic>> fetchMyImpacts({int page = 1}) async {
    final api = ApiService();
    final response = await api.get(
      '/impacts/my?page=$page',
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(api.extractErrorMessage(response));
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      return <String, dynamic>{
        'total_life_impacted': 0,
        'items': const <Map<String, dynamic>>[],
        'pagination': const <String, dynamic>{},
      };
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      return <String, dynamic>{
        'total_life_impacted': 0,
        'items': const <Map<String, dynamic>>[],
        'pagination': const <String, dynamic>{},
      };
    }

    final total = (data['total_life_impacted'] is num)
        ? (data['total_life_impacted'] as num).toInt()
        : int.tryParse(data['total_life_impacted']?.toString() ?? '') ?? 0;
    final itemsRaw = data['items'];
    final items = (itemsRaw is List)
        ? itemsRaw.whereType<Map<String, dynamic>>().toList()
        : const <Map<String, dynamic>>[];
    final pagination = data['pagination'] is Map<String, dynamic>
        ? (data['pagination'] as Map<String, dynamic>)
        : const <String, dynamic>{};

    return <String, dynamic>{
      'total_life_impacted': total,
      'items': items,
      'pagination': pagination,
    };
  }
}

class AddImpectScreen extends StatefulWidget {
  const AddImpectScreen({super.key});

  @override
  State<AddImpectScreen> createState() => _AddImpectScreenState();
}

class _AddImpectScreenState extends State<AddImpectScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();

  final ImpactService _impactService = ImpactService();
  final ApiService _apiService = ApiService();

  late final TabController _tabController;

  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _peerController = TextEditingController();
  final TextEditingController _storyController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();

  DateTime? _selectedDate;
  bool _submitting = false;

  bool _loadingActions = true;
  List<String> _actions = const [];
  String? _selectedAction;

  bool _loadingMembers = true;
  List<Map<String, dynamic>> _members = const [];
  List<Map<String, dynamic>> _filteredMembers = const [];
  bool _showMemberSuggestions = false;
  String? _selectedPeerId;
  String? _currentUserId;

  bool _loadingImpacts = false;
  String? _impactsError;
  List<Map<String, dynamic>> _myImpacts = const [];
  int _totalLifeImpacted = 0;

  Timer? _impactsRefreshTimer;
  bool _pollingImpactsInFlight = false;
  String _impactsSignature = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleTabChange);
    _bootstrap();
    _peerController.addListener(_filterMembers);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _impactsRefreshTimer?.cancel();
    _tabController
      ..removeListener(_handleTabChange)
      ..dispose();
    _dateController.dispose();
    _peerController
      ..removeListener(_filterMembers)
      ..dispose();
    _storyController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (mounted) {
        _loadMyImpacts(silent: true);
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _impactsRefreshTimer?.cancel();
    }
  }

  Future<void> _bootstrap() async {
    await Future.wait([_loadActions(), _loadMembers(), _loadMyImpacts()]);
  }

  void _handleTabChange() {
    if (_tabController.index == 1 && !_loadingImpacts && _myImpacts.isEmpty) {
      _loadMyImpacts();
    }
    if (_tabController.index == 0) {
      setState(() => _showMemberSuggestions = false);
    }

    if (_tabController.index == 1) {
      _startImpactsAutoRefresh();
    } else {
      _stopImpactsAutoRefresh();
    }
  }

  void _startImpactsAutoRefresh() {
    _impactsRefreshTimer?.cancel();

    // Poll periodically so status changes reflect automatically.
    _impactsRefreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      if (_tabController.index != 1) return;
      _loadMyImpacts(silent: true);
    });
  }

  void _stopImpactsAutoRefresh() {
    _impactsRefreshTimer?.cancel();
    _impactsRefreshTimer = null;
  }

  Future<void> _loadActions() async {
    setState(() {
      _loadingActions = true;
    });
    try {
      final actions = await _impactService.fetchImpactActions();
      if (!mounted) return;
      setState(() {
        _actions = actions;
        _loadingActions = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _actions = const [];
        _loadingActions = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load actions: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<String?> _getCurrentUserId() async {
    try {
      final response = await _apiService.get('/auth/me', requiresAuth: true);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final userData = decoded['data'] ?? decoded;
          if (userData is Map<String, dynamic>) {
            return userData['id']?.toString();
          }
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _loadMembers() async {
    setState(() {
      _loadingMembers = true;
    });

    try {
      _currentUserId = await _getCurrentUserId();
      final response = await _apiService.get('/members', requiresAuth: true);

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(_apiService.extractErrorMessage(response));
      }

      final decoded = jsonDecode(response.body);
      List<Map<String, dynamic>> members = [];

      if (decoded is Map<String, dynamic>) {
        if (decoded['data'] is Map<String, dynamic> &&
            (decoded['data'] as Map<String, dynamic>)['items'] is List) {
          members = List<Map<String, dynamic>>.from(
            (decoded['data'] as Map<String, dynamic>)['items'] as List,
          );
        } else if (decoded['items'] is List) {
          members = List<Map<String, dynamic>>.from(decoded['items'] as List);
        } else if (decoded['data'] is List) {
          members = List<Map<String, dynamic>>.from(decoded['data'] as List);
        }
      } else if (decoded is List) {
        members = List<Map<String, dynamic>>.from(decoded);
      }

      final validMembers = members.where((m) {
        final id = m['id']?.toString() ?? '';
        final name = m['display_name']?.toString() ?? '';
        if (id.isEmpty || name.isEmpty) return false;
        if (_currentUserId != null && id == _currentUserId) return false;
        if (name.toLowerCase().contains('overridden') ||
            name.toLowerCase().contains('overriden')) {
          return false;
        }
        return true;
      }).toList();

      if (!mounted) return;
      setState(() {
        _members = validMembers;
        _filteredMembers = validMembers;
        _loadingMembers = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _members = const [];
        _filteredMembers = const [];
        _loadingMembers = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load members: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _computeImpactsSignature(
    List<Map<String, dynamic>> items,
    int totalLifeImpacted,
  ) {
    final buffer = StringBuffer()
      ..write(totalLifeImpacted)
      ..write('|');
    for (final it in items) {
      final id = it['id']?.toString() ?? '';
      final status = it['status']?.toString() ?? '';
      final updatedAt = it['updated_at']?.toString() ?? '';
      buffer
        ..write(id)
        ..write(':')
        ..write(status)
        ..write(':')
        ..write(updatedAt)
        ..write('|');
    }
    return buffer.toString();
  }

  Future<void> _loadMyImpacts({bool silent = false}) async {
    if (silent) {
      if (_pollingImpactsInFlight) return;
      _pollingImpactsInFlight = true;
    } else {
      if (_loadingImpacts) return;
      setState(() {
        _loadingImpacts = true;
        _impactsError = null;
      });
    }

    try {
      final result = await _impactService.fetchMyImpacts(page: 1);
      final items = (result['items'] is List<Map<String, dynamic>>)
          ? (result['items'] as List<Map<String, dynamic>>)
          : const <Map<String, dynamic>>[];
      final total = (result['total_life_impacted'] is int)
          ? (result['total_life_impacted'] as int)
          : int.tryParse(result['total_life_impacted']?.toString() ?? '') ?? 0;
      if (!mounted) return;

      final newSig = _computeImpactsSignature(items, total);
      final changed = newSig != _impactsSignature;

      if (!silent || changed) {
        setState(() {
          _myImpacts = items;
          _totalLifeImpacted = total;
          _impactsSignature = newSig;
          _loadingImpacts = false;
        });
      } else {
        // No changes: don't rebuild UI.
        _loadingImpacts = false;
      }
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() {
          _myImpacts = const [];
          _totalLifeImpacted = 0;
          _impactsError = e.toString();
          _loadingImpacts = false;
          _impactsSignature = '';
        });
      } else {
        // Silent polling: ignore transient errors, keep current UI.
        _loadingImpacts = false;
      }
    } finally {
      if (silent) {
        _pollingImpactsInFlight = false;
      }
    }
  }

  void _filterMembers() {
    final query = _peerController.text.trim().toLowerCase();

    // If user edits the field after selecting a peer, clear the selected peer id
    // to prevent submitting a mismatched id/name.
    if (_selectedPeerId != null && query.isNotEmpty) {
      final selectedName =
          _members
              .firstWhere(
                (m) => (m['id']?.toString() ?? '') == _selectedPeerId,
                orElse: () => const <String, dynamic>{},
              )['display_name']
              ?.toString()
              .toLowerCase() ??
          '';
      if (selectedName.isNotEmpty && selectedName != query) {
        _selectedPeerId = null;
      }
    }

    if (query.isEmpty) {
      setState(() {
        _filteredMembers = _members;
        _showMemberSuggestions = false;
      });
      return;
    }

    final filtered = _members.where((m) {
      final name = m['display_name']?.toString().toLowerCase() ?? '';
      return name.contains(query);
    }).toList();

    setState(() {
      _filteredMembers = filtered;
      _showMemberSuggestions = true;
    });
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? today,
      firstDate: DateTime(2000),
      lastDate: today,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColor.buttonbackgroundcolor,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = _formatDateUi(picked);
      });
    }
  }

  String _formatDateIso(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _formatDateUi(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString().padLeft(4, '0');
    return '$d/$m/$y';
  }

  String _formatApiDateToUi(String raw) {
    final trimmed = raw.trim();
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return trimmed;
    return _formatDateUi(parsed);
  }

  String _safeMemberPhotoUrl(Map<String, dynamic> member) {
    String? url = member['profile_photo_url']?.toString();
    url = url?.trim();
    if (url != null && url.isNotEmpty) {
      if (url.startsWith('http://') || url.startsWith('https://')) return url;
      return 'https://peersunity.com/api/v1/files/$url';
    }

    final alt = member['profile_photo']?.toString().trim();
    if (alt != null && alt.isNotEmpty) {
      if (alt.startsWith('http://') || alt.startsWith('https://')) return alt;
      return 'https://peersunity.com/api/v1/files/$alt';
    }

    return '';
  }

  String _peerPhotoUrlForImpactItem(Map<String, dynamic> item) {
    final impactedPeer = item['impacted_peer'] as Map<String, dynamic>? ?? {};
    final direct = _safeMemberPhotoUrl(impactedPeer);
    if (direct.isNotEmpty) return direct;

    final impactedPeerId = (item['impacted_peer_id']?.toString() ?? '').trim();
    if (impactedPeerId.isEmpty) return '';

    final fromMembers = _members.firstWhere(
      (m) => (m['id']?.toString() ?? '').trim() == impactedPeerId,
      orElse: () => const <String, dynamic>{},
    );

    if (fromMembers.isEmpty) return '';
    return _safeMemberPhotoUrl(fromMembers);
  }

  String _initialsFor(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.trim().isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.take(1).toString();
    return (parts[0].characters.take(1).toString() +
            parts[1].characters.take(1).toString())
        .toUpperCase();
  }

  Color _statusBg(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return const Color(0xFFE6F9F0);
      case 'rejected':
        return const Color(0xFFFEE2E2);
      case 'pending':
      default:
        return const Color(0xFFF3F4F6);
    }
  }

  Color _statusText(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green.shade800;
      case 'rejected':
        return Colors.red.shade800;
      case 'pending':
      default:
        return AppColor.textSecondary;
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Icons.check_circle;
      case 'rejected':
        return Icons.cancel_rounded;
      case 'pending':
      default:
        return Icons.timelapse_rounded;
    }
  }

  Widget _buildStatusPill(String status) {
    final bg = _statusBg(status);
    final fg = _statusText(status);
    final icon = _statusIcon(status);
    final label = status.trim().isEmpty ? 'Pending' : status;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: bg.withValues(alpha: 0.9)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(label, style: AppTypography.captionSmall.withColor(fg)),
        ],
      ),
    );
  }

  Widget _buildSegmentedTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFE3E6EF),
          borderRadius: BorderRadius.circular(999),
        ),
        child: TabBar(
          controller: _tabController,
          padding: const EdgeInsets.all(2),
          labelStyle: AppTypography.labelMedium,
          unselectedLabelStyle: AppTypography.labelMedium,
          labelColor: Colors.white,
          unselectedLabelColor: AppColor.textSecondary,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          indicator: BoxDecoration(
            color: AppColor.primary,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          tabs: const [
            Tab(text: 'Activities'),
            Tab(text: 'Peers Impacted'),
          ],
        ),
      ),
    );
  }

  Widget _buildImpactsTab() {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return RefreshIndicator(
      onRefresh: _loadMyImpacts,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 700;
          final maxContentW = isWide ? 640.0 : constraints.maxWidth;
          final horizontal = isWide ? 24.0 : 16.0;
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxContentW),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontal,
                  12,
                  horizontal,
                  16 + bottomInset,
                ),
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColor.cardBorder),
                      boxShadow: [
                        BoxShadow(
                          color: AppColor.shadowLight,
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Total Peers Impacted',
                            style: AppTypography.bodyMedium.withColor(
                              AppColor.textHeading,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0xFFDBEAFE)),
                          ),
                          child: Text(
                            '$_totalLifeImpacted',
                            style: AppTypography.captionSmall.withColor(
                              AppColor.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_loadingImpacts)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColor.buttonbackgroundcolor,
                          ),
                        ),
                      ),
                    )
                  else if (_impactsError != null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColor.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Could not load impacts',
                            style: AppTypography.titleSmall.withColor(
                              AppColor.textHeading,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _impactsError!,
                            style: AppTypography.bodySmall.withColor(
                              AppColor.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: _loadMyImpacts,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.buttonbackgroundcolor,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (_myImpacts.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColor.cardBorder),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 54,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No impacts yet',
                            style: AppTypography.titleSmall.withColor(
                              AppColor.textHeading,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Submit an impact from the Activities tab.',
                            style: AppTypography.bodySmall.withColor(
                              AppColor.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  else
                    ..._myImpacts.map((item) {
                      final impactedPeer =
                          item['impacted_peer'] as Map<String, dynamic>? ?? {};
                      final name =
                          (impactedPeer['display_name']?.toString().trim() ??
                                  item['impacted_peer_name']
                                      ?.toString()
                                      .trim() ??
                                  '')
                              .trim();
                      final safeName = name.isEmpty ? 'Peer' : name;

                      final date = item['date']?.toString().trim() ?? '';
                      final action = item['action']?.toString().trim() ?? '';
                      final status =
                          item['status']?.toString().trim() ?? 'pending';
                      final peerPhotoUrl = _peerPhotoUrlForImpactItem(item);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColor.cardBorder),
                          boxShadow: [
                            BoxShadow(
                              color: AppColor.shadowLight,
                              blurRadius: 12,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: Colors.grey.shade100,
                              backgroundImage: peerPhotoUrl.isNotEmpty
                                  ? NetworkImage(peerPhotoUrl)
                                  : null,
                              child: null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          safeName,
                                          style: AppTypography.titleSmall
                                              .withColor(AppColor.textHeading),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        fit: FlexFit.loose,
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerRight,
                                          child: _buildStatusPill(status),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  if (action.isNotEmpty)
                                    Text(
                                      action,
                                      style: AppTypography.bodySmall.withColor(
                                        AppColor.textPrimary,
                                      ),
                                    ),
                                  if ((item['story_to_share']
                                              ?.toString()
                                              .trim() ??
                                          '')
                                      .isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      item['story_to_share'].toString(),
                                      style: AppTypography.bodySmall.copyWith(
                                        color: Colors.grey.shade700,
                                        height: 1.25,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                  if (date.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      _formatApiDateToUi(date),
                                      style: AppTypography.captionSmall
                                          .withColor(AppColor.textSecondary),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;

    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select date'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedAction == null || _selectedAction!.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select action'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedPeerId == null || _selectedPeerId!.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select impacted peer'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _submitting = true;
    });

    try {
      final dateIso = _formatDateIso(_selectedDate!);
      final result = await _impactService.submitImpact(
        dateIso: dateIso,
        action: _selectedAction!,
        impactedPeerId: _selectedPeerId!,
        storyToShare: _storyController.text,
        additionalRemarks: _remarksController.text,
      );

      if (!mounted) return;

      final message = (result['message']?.toString().trim().isNotEmpty ?? false)
          ? result['message'].toString()
          : 'Impact submitted successfully';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.green),
      );

      setState(() {
        _selectedDate = null;
        _dateController.clear();
        _selectedPeerId = null;
        _peerController.clear();
        _showMemberSuggestions = false;
        _selectedAction = null;
        _storyController.clear();
        _remarksController.clear();
      });

      await _loadMyImpacts();
      if (mounted) {
        _tabController.animateTo(1);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedDate == null && _dateController.text.isNotEmpty) {
      _dateController.clear();
    }

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColor.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Add Impact',
          style: AppTypography.title.withColor(AppColor.textPrimary),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: _buildSegmentedTabs(),
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabController,
          children: [
            GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 700;
                  final maxContentW = isWide ? 640.0 : constraints.maxWidth;
                  final horizontal = isWide ? 24.0 : 16.0;
                  final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
                  final suggestionMaxHeight = (constraints.maxHeight * 0.35)
                      .clamp(120.0, 280.0);
                  return Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxContentW),
                      child: ListView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(
                          horizontal,
                          16,
                          horizontal,
                          24 + bottomInset,
                        ),
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColor.cardBorder),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColor.shadowLight,
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      'Impact Details',
                                      style: AppTypography.title.bold.withColor(
                                        AppColor.textHeading,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Capture a meaningful impact you created for a peer.',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _dateController,
                                      readOnly: true,
                                      onTap: _selectDate,
                                      decoration: InputDecoration(
                                        labelText: 'Date',
                                        hintText: 'Select date',
                                        prefixIcon: const Icon(
                                          Icons.calendar_today_rounded,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      validator: (_) => _selectedDate == null
                                          ? 'Please select date'
                                          : null,
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _peerController,
                                      decoration: InputDecoration(
                                        labelText: 'Impacted Peer',
                                        hintText: _loadingMembers
                                            ? 'Loading members...'
                                            : 'Type to search member',
                                        prefixIcon: const Icon(
                                          Icons.person_search_rounded,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      enabled: !_loadingMembers,
                                      validator: (v) {
                                        if ((_selectedPeerId ?? '').isEmpty) {
                                          return 'Please select impacted peer';
                                        }
                                        return null;
                                      },
                                      onTap: () {
                                        if (_peerController.text
                                            .trim()
                                            .isNotEmpty) {
                                          setState(
                                            () => _showMemberSuggestions = true,
                                          );
                                        }
                                      },
                                    ),
                                    if (_showMemberSuggestions) ...[
                                      const SizedBox(height: 6),
                                      Container(
                                        constraints: BoxConstraints(
                                          maxHeight: suggestionMaxHeight,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: Colors.grey.shade200,
                                          ),
                                        ),
                                        child: ListView.separated(
                                          shrinkWrap: true,
                                          itemCount: _filteredMembers.length,
                                          separatorBuilder: (_, __) => Divider(
                                            height: 1,
                                            color: Colors.grey.shade200,
                                          ),
                                          itemBuilder: (context, index) {
                                            final m = _filteredMembers[index];
                                            final id =
                                                m['id']?.toString() ?? '';
                                            final name =
                                                m['display_name']?.toString() ??
                                                '';
                                            final photoUrl =
                                                _safeMemberPhotoUrl(m);
                                            final businessType =
                                                m['business_type']
                                                    ?.toString()
                                                    .trim();
                                            return ListTile(
                                              dense: true,
                                              leading: CircleAvatar(
                                                radius: 18,
                                                backgroundColor:
                                                    Colors.grey.shade100,
                                                backgroundImage:
                                                    photoUrl.isNotEmpty
                                                    ? NetworkImage(photoUrl)
                                                    : null,
                                                child: photoUrl.isEmpty
                                                    ? Text(
                                                        _initialsFor(name),
                                                        style: AppTypography
                                                            .labelMedium
                                                            .copyWith(
                                                              color: Colors
                                                                  .grey
                                                                  .shade700,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                            ),
                                                      )
                                                    : null,
                                              ),
                                              title: Text(
                                                name,
                                                style: AppTypography.bodyMedium,
                                              ),
                                              subtitle:
                                                  (businessType != null &&
                                                      businessType.isNotEmpty)
                                                  ? Text(
                                                      businessType,
                                                      style: AppTypography
                                                          .bodySmall
                                                          .copyWith(
                                                            color: Colors
                                                                .grey
                                                                .shade600,
                                                          ),
                                                    )
                                                  : null,
                                              onTap: () {
                                                setState(() {
                                                  _selectedPeerId = id;
                                                  _peerController.text = name;
                                                  _showMemberSuggestions =
                                                      false;
                                                });
                                                FocusScope.of(
                                                  context,
                                                ).unfocus();
                                              },
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 12),
                                    DropdownButtonFormField<String>(
                                      initialValue: _selectedAction,
                                      isExpanded: true,
                                      items: _actions
                                          .map(
                                            (a) => DropdownMenuItem<String>(
                                              value: a,
                                              child: Text(
                                                a,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: _loadingActions
                                          ? null
                                          : (v) {
                                              setState(() {
                                                _selectedAction = v;
                                              });
                                            },
                                      decoration: InputDecoration(
                                        labelText: 'Life Impact Action',
                                        hintText: _loadingActions
                                            ? 'Loading actions...'
                                            : 'Select action',
                                        prefixIcon: const Icon(
                                          Icons.auto_awesome_outlined,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      validator: (v) =>
                                          (v == null || v.trim().isEmpty)
                                          ? 'Please select action'
                                          : null,
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _storyController,
                                      minLines: 3,
                                      maxLines: 6,
                                      decoration: InputDecoration(
                                        labelText: 'Story to share',
                                        prefixIcon: const Icon(
                                          Icons.notes_rounded,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _remarksController,
                                      minLines: 2,
                                      maxLines: 5,
                                      decoration: InputDecoration(
                                        labelText: 'Additional remarks',
                                        prefixIcon: const Icon(
                                          Icons.comment_rounded,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    ElevatedButton(
                                      onPressed: _submitting ? null : _submit,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            AppColor.buttonbackgroundcolor,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      child: _submitting
                                          ? const SizedBox(
                                              height: 20,
                                              width: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.5,
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                      Color
                                                    >(Colors.white),
                                              ),
                                            )
                                          : const Text(
                                              'Submit Impact',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            _buildImpactsTab(),
          ],
        ),
      ),
    );
  }
}
