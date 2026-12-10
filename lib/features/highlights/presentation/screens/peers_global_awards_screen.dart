import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:gal/gal.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/services/razorpay_service.dart';
import '../../../../core/services/profile_photo_verification_service.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_image_picker_helper.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../profile/domain/entities/profile_entity.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../profile/presentation/bloc/profile_event.dart';
import '../../../profile/presentation/bloc/profile_state.dart';

class _AwardPackage {
  final String key, name, description;
  final double base, gst, total;
  final List<String> features;
  const _AwardPackage(
    this.key,
    this.name,
    this.description,
    this.base,
    this.gst,
    this.total,
    this.features,
  );
  factory _AwardPackage.fromJson(Map j) {
    final key = (j['key'] ?? j['package_key'] ?? j['name'] ?? '').toString();
    final base = _number(j['base_price'] ?? j['base_amount']);
    final gst = _number(
      j['gst_amount'] ?? (base * _number(j['gst_rate']) / 100),
    );
    return _AwardPackage(
      key,
      (j['name'] ?? key).toString(),
      (j['description'] ?? '').toString(),
      base,
      gst,
      _number(j['total_price'] ?? j['total_amount'] ?? base + gst),
      (j['features'] is List ? j['features'] as List : const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

double _number(dynamic value) {
  final parsed = value is num
      ? value.toDouble()
      : double.tryParse(value?.toString() ?? '') ?? 0;
  return parsed.isFinite ? parsed : 0;
}

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

dynamic _payload(dynamic response) {
  final root = _map(response);
  return root['data'] ?? response;
}

class PeersGlobalAwardsScreen extends StatefulWidget {
  const PeersGlobalAwardsScreen({super.key});
  @override
  State<PeersGlobalAwardsScreen> createState() =>
      _PeersGlobalAwardsScreenState();
}

class _PeersGlobalAwardsScreenState extends State<PeersGlobalAwardsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  final Dio _dio = AppDependencies.instance.dioClient.dio;
  List<Map<String, dynamic>> _nominees = [];
  List<Map<String, dynamic>> _winners = [];
  final Set<String> _votedNominationIds = <String>{};
  bool _loading = true;
  bool _winnersLoading = false;
  bool _winnersLoaded = false;
  String? _winnersError;
  String? _error;

  @override
  void initState() {
    super.initState();
    final profileBloc = context.read<ProfileBloc>();
    if (profileBloc.state.profile == null) {
      profileBloc.add(const ProfileFetchRequested());
    }
    _tabs.addListener(_onTabChanged);
    _load(showLoading: true);
  }

  void _onTabChanged() {
    if (_tabs.index == 1 && !_winnersLoaded && !_winnersLoading) {
      _loadWinners();
    }
  }

  @override
  void dispose() {
    _tabs.removeListener(_onTabChanged);
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load({bool showLoading = false}) async {
    setState(() {
      if (showLoading) _loading = true;
      _error = null;
    });
    try {
      final response = await _dio.get('/public/awards/nominations');
      if (!mounted) return;
      final nominees = _awardRows(response.data, 'nominations');
      setState(() {
        _nominees = nominees;
        for (final item in nominees) {
          if (item['has_voted'] == true || item['has_voted_by_me'] == true) {
            final id = (item['id'] ?? item['nomination_id'] ?? '').toString();
            if (id.isNotEmpty) _votedNominationIds.add(id);
          }
        }
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (mounted)
        setState(() {
          _loading = false;
          _error = _message(e);
        });
    }
  }

  List<Map<String, dynamic>> _awardRows(dynamic response, String key) {
    final body = _payload(response);
    final map = _map(body);
    final list = body is List
        ? body
        : (map['items'] ?? map[key] ?? map['data']);
    return list is List ? list.map(_map).toList() : <Map<String, dynamic>>[];
  }

  Future<void> _loadWinners() async {
    if (_winnersLoading) return;
    setState(() {
      _winnersLoading = true;
      _winnersError = null;
    });
    try {
      final response = await _dio.get('/public/awards/winners');
      if (!mounted) return;
      setState(() {
        _winners = _awardRows(response.data, 'winners');
        _winnersLoaded = true;
        _winnersLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _winnersError = _message(e);
        _winnersLoading = false;
      });
    }
  }

  String _message(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] != null)
        return data['message'].toString();
    }
    return 'Could not load awards right now. Please try again.';
  }

  Future<void> _vote(Map<String, dynamic> nominee) async {
    final profile = context.read<ProfileBloc>().state.profile;
    final profileName = [profile?.firstName, profile?.lastName]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' ');
    final voterName = profileName.isNotEmpty
        ? profileName
        : (profile?.displayName ?? '').trim();
    final voterEmail = (profile?.email ?? '').trim();
    final primaryPhone = (profile?.phone ?? '').trim();
    final voterMobile = primaryPhone.isNotEmpty
        ? primaryPhone
        : (profile?.secondaryMobile ?? '').trim();
    final metadata = _map(nominee['metadata']);
    final creativeUrl =
        (nominee['creative_url'] ?? metadata['creative_image_url'] ?? '')
            .toString();
    final creativeUrlFuture = _fetchCreativeData(nominee)
        .then(
          (creative) => (creative['creative_url'] ?? creativeUrl).toString(),
        )
        .catchError((_) => creativeUrl);
    final name = (nominee['full_name'] ?? nominee['name'] ?? 'Nominee')
        .toString();
    final form = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AwardVoteBottomSheet(
        nomineeName: name,
        creativeUrl: creativeUrl,
        creativeUrlFuture: creativeUrlFuture,
        initialName: voterName,
        initialEmail: voterEmail,
        initialMobile: voterMobile,
      ),
    );
    if (form == null || !mounted) return;
    final nominationId = (nominee['id'] ?? nominee['nomination_id'] ?? '')
        .toString();
    try {
      final response = await _dio.post(
        '/public/awards/vote',
        data: {'nomination_id': nominationId, ...form},
      );
      if (mounted && nominationId.isNotEmpty) {
        setState(() => _votedNominationIds.add(nominationId));
      }
      _notice('Thanks for supporting $name! Your vote has been recorded.');
      _load();
    } on DioException catch (e) {
      final responseData = _map(e.response?.data);
      final errorCode = (responseData['code'] ?? '').toString().toLowerCase();
      final errorMessage = (responseData['message'] ?? '').toString();
      if (errorCode.contains('already_voted') ||
          errorMessage.toLowerCase().contains('already voted')) {
        if (mounted && nominationId.isNotEmpty) {
          setState(() => _votedNominationIds.add(nominationId));
        }
        _notice('You’ve already supported this nominee. Thank you!');
        return;
      }
      _notice(_message(e));
    }
  }

  Future<Map<String, dynamic>> _fetchCreativeData(
    Map<String, dynamic> nominee,
  ) async {
    final id = (nominee['id'] ?? nominee['nomination_id'] ?? '').toString();
    if (id.isEmpty) return <String, dynamic>{};
    final response = await _dio.get('/public/awards/creative/$id');
    return _map(_payload(response.data));
  }

  String _awardShareText(
    Map<String, dynamic> nominee,
    Map<String, dynamic> creative,
  ) {
    final id = (nominee['id'] ?? nominee['nomination_id'] ?? '').toString();
    final application = (nominee['application_number'] ?? id).toString();
    final voteUrl =
        (creative['voting_link'] ??
                nominee['voting_link'] ??
                'https://peersglobal.com/awards/vote/$application')
            .toString();
    final creativeLink =
        (creative['creative_link'] ??
                nominee['creative_link'] ??
                'https://peersglobal.com/awards/creative/$id')
            .toString();
    final imageUrl =
        (creative['creative_url'] ??
                nominee['creative_url'] ??
                _map(nominee['metadata'])['creative_image_url'] ??
                '')
            .toString();
    final name = (nominee['full_name'] ?? nominee['name'] ?? 'Nominee')
        .toString();
    return [
      'Vote for $name in Peers Global Awards:',
      voteUrl,
      'Nominee creative: $creativeLink',
      if (imageUrl.isNotEmpty) 'Creative image: $imageUrl',
    ].join('\n');
  }

  Future<void> _creative(Map<String, dynamic> nominee) async {
    final creativeFuture = _fetchCreativeData(nominee).then(
      (creative) => <String, dynamic>{...nominee, ...creative},
      onError: (_) => nominee,
    );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AwardCreativePreviewSheet(
        nominee: nominee,
        creativeFuture: creativeFuture,
      ),
    );
  }

  void _notice(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileBloc>().state.profile;
    final currentUserId = (profile?.userId ?? profile?.id ?? '').trim();
    final currentUserEmail = (profile?.email ?? '').trim().toLowerCase();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Peers Global Awards'),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: false,
          indicatorSize: TabBarIndicatorSize.tab,
          indicatorPadding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
          labelPadding: const EdgeInsets.symmetric(horizontal: 2),
          indicator: BoxDecoration(
            color: AppColor.primaryBlue,
            borderRadius: BorderRadius.circular(10),
          ),
          labelColor: Colors.white,
          unselectedLabelColor: AppColor.lightTextSecondary,
          labelStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          tabs: [
            Tab(
              child: _AwardTabLabel(title: 'Nominees', count: _nominees.length),
            ),
            Tab(
              child: _AwardTabLabel(title: 'Winners', count: _winners.length),
            ),
            const Tab(child: _AwardTabLabel(title: 'My Applications')),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AwardApplicationScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Apply'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * .65,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [Text(_error!)],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          : TabBarView(
              controller: _tabs,
              children: [
                _AwardList(
                  items: _nominees,
                  isWinner: false,
                  onVote: _vote,
                  onCreative: _creative,
                  onRefresh: _load,
                  votedNominationIds: _votedNominationIds,
                  currentUserId: currentUserId,
                  currentUserEmail: currentUserEmail,
                ),
                _AwardList(
                  items: _winners,
                  isWinner: true,
                  onVote: _vote,
                  onCreative: _creative,
                  onRefresh: _loadWinners,
                  votedNominationIds: _votedNominationIds,
                  isLoading: _winnersLoading,
                  error: _winnersError,
                  currentUserId: currentUserId,
                  currentUserEmail: currentUserEmail,
                ),
                const _AwardHistoryTab(),
              ],
            ),
    );
  }
}

class _AwardTabLabel extends StatelessWidget {
  final String title;
  final int? count;

  const _AwardTabLabel({required this.title, this.count});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      if (count != null) ...[
        const SizedBox(width: 3),
        Text('($count)', style: const TextStyle(fontSize: 10)),
      ],
    ],
  );
}

class _AwardHistoryTab extends StatefulWidget {
  const _AwardHistoryTab();

  @override
  State<_AwardHistoryTab> createState() => _AwardHistoryTabState();
}

class _AwardHistoryTabState extends State<_AwardHistoryTab> {
  final Dio _dio = AppDependencies.instance.dioClient.dio;
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  int _page = 1;
  int _lastPage = 1;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadHistory(refresh: true);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.extentAfter < 240 &&
        !_loading &&
        !_loadingMore &&
        _page < _lastPage) {
      _loadHistory();
    }
  }

  Future<void> _loadHistory({bool refresh = false}) async {
    if (_loadingMore || (_loading && !refresh)) return;
    if (refresh) {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
      });
    } else {
      setState(() => _loadingMore = true);
    }
    try {
      final response = await _dio.get(
        '/awards/my-history',
        queryParameters: {
          'outcome': 'all',
          'page': refresh ? 1 : _page + 1,
          'per_page': 20,
        },
      );
      final payload = _payload(response.data);
      final data = _map(payload);
      final list = data['items'] ?? data['history'] ?? const [];
      final pagination = _map(data['pagination']);
      final rows = list is List
          ? list.map(_map).toList()
          : <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() {
        if (refresh) _items.clear();
        _items.addAll(rows);
        _page =
            (pagination['current_page'] as num?)?.toInt() ??
            (refresh ? 1 : _page + 1);
        _lastPage = (pagination['last_page'] as num?)?.toInt() ?? _page;
        _loading = false;
        _loadingMore = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      final message = e is DioException && e.response?.data is Map
          ? (_map(e.response?.data)['message'] ??
                    'Could not load your award applications.')
                .toString()
          : 'Could not load your award applications. Please try again.';
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _loadHistory(refresh: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.sizeOf(context).height * .65,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_error!),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => _loadHistory(refresh: true),
      child: _items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * .65,
                  child: const Center(
                    child: Text('You have no award applications yet.'),
                  ),
                ),
              ],
            )
          : ListView.builder(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: MediaQuery.sizeOf(context).width < 360
                    ? 12
                    : MediaQuery.sizeOf(context).width > 720
                    ? 24
                    : 18,
                vertical: 16,
              ),
              itemCount: _items.length + (_loadingMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _items.length) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final item = _items[index];
                final status =
                    (item['outcome'] ?? item['status'] ?? 'submitted')
                        .toString()
                        .replaceAll('_', ' ');
                final statusColor = switch (status.toLowerCase()) {
                  'approved' => const Color(0xFF047857),
                  'winner' => const Color(0xFFB7791F),
                  'rejected' => const Color(0xFFB42318),
                  _ => AppColor.primaryBlue,
                };
                final reason = (item['rejection_reason'] ?? '').toString();
                final category =
                    [item['sub_category_name'], item['master_category_name']]
                        .where(
                          (value) =>
                              value != null &&
                              value.toString().trim().isNotEmpty,
                        )
                        .map((value) => value.toString())
                        .toSet()
                        .join(' · ');
                final profilePicture = (item['profile_picture_url'] ?? '')
                    .toString();
                final business = (item['business_name'] ?? '').toString();
                final location = (item['city_state'] ?? '').toString();
                final applicationNumber = (item['application_number'] ?? '')
                    .toString();
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 0,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                  child: InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            _AwardApplicationDetailsScreen(application: item),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AppAvatar(
                                imageUrl: profilePicture,
                                name: (item['full_name'] ?? 'Nominee')
                                    .toString(),
                                size: 42,
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  (item['full_name'] ?? 'Award application')
                                      .toString(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                              ),
                              Chip(
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                backgroundColor: statusColor.withOpacity(.12),
                                label: Text(
                                  status.toUpperCase(),
                                  style: TextStyle(
                                    color: statusColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (applicationNumber.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              'APPLICATION $applicationNumber',
                              style: const TextStyle(
                                fontSize: 10,
                                letterSpacing: .4,
                                fontWeight: FontWeight.w600,
                                color: AppColor.lightTextSecondary,
                              ),
                            ),
                          ],
                          if ([
                            business,
                            category,
                            location,
                          ].any((value) => value.isNotEmpty)) ...[
                            const SizedBox(height: 4),
                            Text(
                              [
                                business,
                                category,
                                location,
                              ].where((value) => value.isNotEmpty).join(' · '),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColor.lightTextSecondary,
                              ),
                            ),
                          ],
                          if (reason.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Text('Reason: $reason'),
                          ],
                          const SizedBox(height: 5),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              'View details',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _AwardApplicationDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> application;

  const _AwardApplicationDetailsScreen({required this.application});

  @override
  State<_AwardApplicationDetailsScreen> createState() =>
      _AwardApplicationDetailsScreenState();
}

class _AwardApplicationDetailsScreenState
    extends State<_AwardApplicationDetailsScreen> {
  final Dio _dio = AppDependencies.instance.dioClient.dio;
  bool _sharing = false;
  late final Future<Map<String, dynamic>> _creativeFuture = _loadCreative();
  final Map<String, Future<Uint8List>> _creativeImageCache = {};

  String _resolveCreativeUrl(String value) {
    final candidate = value.trim();
    if (candidate.isEmpty) return '';
    final uri = Uri.tryParse(candidate);
    if (uri != null && uri.hasScheme && uri.host.isNotEmpty) return candidate;
    final api = Uri.tryParse(ApiEndpoints.baseUrl);
    if (api == null || api.host.isEmpty) return candidate;
    final origin = api.replace(path: '', query: null, fragment: null);
    return origin.resolve(candidate).toString();
  }

  Future<Uint8List> _loadCreativeImage(String url) =>
      _creativeImageCache.putIfAbsent(url, () async {
        final resolvedUrl = _resolveCreativeUrl(url);
        final response = await _dio.get<List<int>>(
          resolvedUrl,
          options: Options(responseType: ResponseType.bytes),
        );
        final bytes = Uint8List.fromList(response.data ?? const <int>[]);
        if (bytes.isEmpty) {
          throw StateError('The server returned an empty creative image.');
        }
        return bytes;
      });

  Future<Map<String, dynamic>> _loadCreative() async {
    final app = widget.application;
    final id = (app['id'] ?? '').toString();
    var details = Map<String, dynamic>.from(app);
    final initialOutcome = (app['outcome'] ?? app['status'] ?? '')
        .toString()
        .toLowerCase();
    final needsCreativeUrl =
        (app['creative_url'] ??
                app['creative_image_url'] ??
                app['image_url'] ??
                '')
            .toString()
            .trim()
            .isEmpty;
    final needsCreativeLink = (app['creative_link'] ?? '')
        .toString()
        .trim()
        .isEmpty;
    final needsVotingLink =
        (initialOutcome == 'approved' || initialOutcome == 'winner') &&
        (app['voting_link'] ?? '').toString().trim().isEmpty;
    // Approved and winning nominations may have a stale history URL. Refresh
    // it from the creative endpoint to use the generated, cache-busted URL.
    // Submitted/rejected applications do not have a public creative yet.
    final shouldRefreshPublicCreative =
        initialOutcome == 'approved' || initialOutcome == 'winner';
    final shouldFetchMissingLinks =
        (needsCreativeUrl || needsCreativeLink || needsVotingLink) &&
        initialOutcome != 'submitted' &&
        initialOutcome != 'rejected';
    if (id.isNotEmpty &&
        (shouldRefreshPublicCreative || shouldFetchMissingLinks)) {
      try {
        final response = await _dio.get('/public/awards/creative/$id');
        final payload = _map(_payload(response.data));
        final nestedCreative = _map(payload['creative']);
        for (final entry in {...payload, ...nestedCreative}.entries) {
          final value = entry.value;
          if (value != null && value.toString().trim().isNotEmpty) {
            details[entry.key] = value;
          }
        }
      } catch (error) {
        debugPrint(
          '[Awards] Creative lookup failed for nomination $id: $error',
        );
        // Keep the history response values if creative lookup is unavailable.
      }
    }

    final outcome = (details['outcome'] ?? details['status'] ?? '')
        .toString()
        .toLowerCase();
    if ((details['creative_url'] ?? '').toString().trim().isEmpty) {
      final alternateImage =
          (details['creative_image_url'] ?? details['image_url'] ?? '')
              .toString()
              .trim();
      if (alternateImage.isNotEmpty) details['creative_url'] = alternateImage;
    }
    final applicationNumber = (details['application_number'] ?? '')
        .toString()
        .trim();
    if ((details['creative_link'] ?? '').toString().trim().isEmpty &&
        id.isNotEmpty) {
      details['creative_link'] = 'https://peersglobal.com/awards/creative/$id';
    }
    if ((details['voting_link'] ?? '').toString().trim().isEmpty &&
        applicationNumber.isNotEmpty &&
        (outcome == 'approved' || outcome == 'winner')) {
      details['voting_link'] =
          'https://peersglobal.com/awards/vote/$applicationNumber';
    }
    return details;
  }

  String _shareMessage(Map<String, dynamic> app) {
    final category = [app['sub_category_name'], app['master_category_name']]
        .where((value) => value != null && value.toString().trim().isNotEmpty)
        .map((value) => value.toString())
        .toSet()
        .join(' · ');
    final votingLink = (app['voting_link'] ?? '').toString().trim();
    return [
      'Hello, Peers Global family!',
      if (category.isNotEmpty)
        'My nomination for $category has been approved for community voting.'
      else
        'My nomination has been approved for community voting.',
      'I’d be grateful if you could take a moment to vote for me:',
      if (votingLink.isNotEmpty) votingLink,
      '',
      'I’ve attached my award creative. Please feel free to share it with your network. Your support means a lot and encourages me to keep making a positive impact. Thank you for being part of my journey.',
    ].where((line) => line.isNotEmpty).join('\n');
  }

  Future<void> _shareApplication() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final app = await _creativeFuture;
      final message = _shareMessage(app);
      final imageUrl = _resolveCreativeUrl(
        (app['creative_url'] ?? '').toString(),
      );
      if (imageUrl.isNotEmpty) {
        try {
          final bytes = await _loadCreativeImage(imageUrl);
          await SharePlus.instance.share(
            ShareParams(
              files: [
                XFile.fromData(
                  bytes,
                  mimeType: 'image/png',
                  name: 'peers-global-award-creative.png',
                ),
              ],
              text: message,
            ),
          );
          return;
        } catch (_) {
          // Share the creative URL in the message if image download fails.
        }
      }
      await SharePlus.instance.share(ShareParams(text: message));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Widget _detail(String label, dynamic value) {
    final text = (value ?? '').toString().trim();
    if (text.isEmpty || text == 'null') return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(
              label,
              style: const TextStyle(color: AppColor.lightTextSecondary),
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColor.lightTextPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _voters(Map<String, dynamic> details) {
    final raw =
        details['voters'] ?? details['recent_voters'] ?? details['votes'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((entry) {
      final vote = Map<String, dynamic>.from(entry);
      final voter = _map(vote['voter']);
      return {...voter, ...vote};
    }).toList();
  }

  Widget _buildVoters(Map<String, dynamic> details) {
    final voters = _voters(details);
    final voteCount = details['vote_count'] ?? voters.length;
    final isSingleVote = voteCount.toString() == '1';
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColor.lightBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$voteCount ${isSingleVote ? 'vote' : 'votes'}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColor.lightTextPrimary,
              ),
            ),
            const SizedBox(height: 8),
            if (voters.isEmpty)
              const Text(
                'Voter names are not available yet.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColor.lightTextSecondary,
                ),
              )
            else
              ...voters.map((voter) {
                final voterName =
                    (voter['full_name'] ??
                            voter['name'] ??
                            voter['voter_name'] ??
                            'Peer')
                        .toString();
                final photo =
                    (voter['profile_picture_url'] ??
                            voter['profile_photo_url'] ??
                            '')
                        .toString();
                final city = (voter['city_state'] ?? '').toString();
                final business = (voter['business_name'] ?? '').toString();
                final category =
                    [voter['sub_category_name'], voter['master_category_name']]
                        .where(
                          (value) =>
                              value != null &&
                              value.toString().trim().isNotEmpty,
                        )
                        .map((value) => value.toString())
                        .toSet()
                        .join(' · ');
                final impactScore =
                    voter['impact_score'] ?? voter['life_impacted_count'];
                final detailLine = [
                  business,
                  category,
                ].where((value) => value.trim().isNotEmpty).join(' · ');
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 5),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(color: AppColor.lightBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppAvatar(imageUrl: photo, name: voterName, size: 40),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                voterName.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.lightTextPrimary,
                                ),
                              ),
                              if (city.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on_rounded,
                                      size: 12,
                                      color: AppColor.lightTextSecondary,
                                    ),
                                    const SizedBox(width: 3),
                                    Expanded(
                                      child: Text(
                                        city,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColor.lightTextSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              if (detailLine.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.work_outline_rounded,
                                      size: 12,
                                      color: AppColor.lightTextSecondary,
                                    ),
                                    const SizedBox(width: 3),
                                    Expanded(
                                      child: Text(
                                        detailLine,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColor.lightTextSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (impactScore != null &&
                            impactScore.toString().isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColor.lightBorder),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '$impactScore',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColor.primaryBlue,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.application;
    final name = (app['full_name'] ?? 'Award application').toString();
    final status = (app['outcome'] ?? app['status'] ?? 'submitted')
        .toString()
        .replaceAll('_', ' ');
    final statusColor = switch (status.toLowerCase()) {
      'approved' => const Color(0xFF047857),
      'winner' => const Color(0xFFB7791F),
      'rejected' => const Color(0xFFB42318),
      _ => AppColor.primaryBlue,
    };
    final category = [app['sub_category_name'], app['master_category_name']]
        .where((value) => value != null && value.toString().trim().isNotEmpty)
        .map((value) => value.toString())
        .toSet()
        .join(' · ');
    final business = (app['business_name'] ?? '').toString();
    final location = (app['city_state'] ?? '').toString();
    final impact = app['life_impacted_count'] ?? app['impact_score'];
    return Scaffold(
      appBar: AppBar(title: const Text('Application details')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _creativeFuture,
        initialData: app,
        builder: (context, snapshot) {
          final details = snapshot.data ?? app;
          final creativeUrl = _resolveCreativeUrl(
            (details['creative_url'] ?? '').toString(),
          );
          final creativePreviewHeight =
              (MediaQuery.sizeOf(context).height * .44)
                  .clamp(300.0, 420.0)
                  .toDouble();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Card(
                margin: EdgeInsets.zero,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: AppColor.lightBorder),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppAvatar(
                        imageUrl: (details['profile_picture_url'] ?? '')
                            .toString(),
                        name: name,
                        size: 48,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColor.lightTextPrimary,
                              ),
                            ),
                            if (location.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                location,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColor.lightTextSecondary,
                                ),
                              ),
                            ],
                            if ([
                              business,
                              category,
                              (app['award_type'] ?? '').toString(),
                            ].any((v) => v.isNotEmpty)) ...[
                              const SizedBox(height: 3),
                              Text(
                                [
                                  business,
                                  category,
                                  (app['award_type'] ?? '').toString(),
                                ].where((v) => v.isNotEmpty).join(' · '),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColor.lightTextSecondary,
                                ),
                              ),
                            ],
                            const SizedBox(height: 5),
                            Chip(
                              visualDensity: VisualDensity.compact,
                              backgroundColor: statusColor.withOpacity(.12),
                              label: Text(
                                status.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: statusColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (impact != null && impact.toString().isNotEmpty)
                        Text(
                          '$impact',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColor.primaryBlue,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _detail('Application number', details['application_number']),
              _detail('Business', details['business_name']),
              _detail('Category', category),
              _detail('Award type', details['award_type']),
              _detail('Location', details['city_state']),
              _detail(
                'Impact score',
                details['impact_score'] ?? details['life_impacted_count'],
              ),
              _detail('Rejection reason', details['rejection_reason']),
              if ((details['business_logo_url'] ?? '').toString().startsWith(
                'http',
              )) ...[
                const SizedBox(height: 14),
                Text(
                  'Business logo',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Image.network(
                  details['business_logo_url'].toString(),
                  height: 100,
                  alignment: Alignment.centerLeft,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ],
              if (creativeUrl.startsWith('http')) ...[
                const SizedBox(height: 18),
                Text(
                  'Nominee creative',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: creativePreviewHeight,
                    width: double.infinity,
                    child: FutureBuilder<Uint8List>(
                      future: _loadCreativeImage(creativeUrl),
                      builder: (context, imageSnapshot) {
                        if (imageSnapshot.hasError) {
                          debugPrint(
                            '[Awards] Creative image failed: $creativeUrl; ${imageSnapshot.error}',
                          );
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (!imageSnapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        return Image.memory(
                          imageSnapshot.data!,
                          fit: BoxFit.contain,
                          errorBuilder: (_, error, __) {
                            debugPrint(
                              '[Awards] Creative bytes are not a valid image: $error',
                            );
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ] else if (snapshot.connectionState == ConnectionState.waiting ||
                  status.toLowerCase() == 'approved' ||
                  status.toLowerCase() == 'winner') ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: creativePreviewHeight,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                'Community votes',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              _buildVoters(details),
            ],
          );
        },
      ),
      bottomNavigationBar: status.toLowerCase() == 'approved'
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: _sharing ? null : _shareApplication,
                  icon: _sharing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.share),
                  label: Text(_sharing ? 'Preparing share…' : 'Share'),
                ),
              ),
            )
          : null,
    );
  }
}

class _AwardList extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final bool isWinner;
  final bool isLoading;
  final String? error;
  final Future<void> Function(Map<String, dynamic>) onVote;
  final Future<void> Function(Map<String, dynamic>) onCreative;
  final Future<void> Function() onRefresh;
  final Set<String> votedNominationIds;
  final String currentUserId;
  final String currentUserEmail;
  const _AwardList({
    required this.items,
    required this.isWinner,
    this.isLoading = false,
    this.error,
    required this.onVote,
    required this.onCreative,
    required this.onRefresh,
    required this.votedNominationIds,
    required this.currentUserId,
    required this.currentUserEmail,
  });
  @override
  Widget build(BuildContext context) {
    if (isLoading && items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null && items.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.sizeOf(context).height * .65,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(error!),
                ),
              ),
            ),
          ],
        ),
      );
    }
    final ownNominations = items.where(_isOwnNomination).toList();
    final otherNominations = items
        .where((item) => !_isOwnNomination(item))
        .toList();
    final displayedItems = [...ownNominations, ...otherNominations];
    if (items.isEmpty)
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.sizeOf(context).height * .65,
              child: Center(
                child: Text(
                  isWinner
                      ? 'Winners will appear here.'
                      : 'No approved nominees yet.',
                ),
              ),
            ),
          ],
        ),
      );
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          MediaQuery.sizeOf(context).width < 360
              ? 12
              : MediaQuery.sizeOf(context).width > 720
              ? 24
              : 18,
          16,
          MediaQuery.sizeOf(context).width < 360
              ? 12
              : MediaQuery.sizeOf(context).width > 720
              ? 24
              : 18,
          88,
        ),
        itemCount: displayedItems.length,
        itemBuilder: (context, i) {
          final item = displayedItems[i];
          final ownNomination = _isOwnNomination(item);
          final picture =
              (item['profile_picture_url'] ?? item['profile_photo_url'] ?? '')
                  .toString();
          final name = (item['full_name'] ?? item['name'] ?? 'Nominee')
              .toString();
          final subCategory = _label(
            item['sub_category_name'] ?? item['sub_category'],
          );
          final masterCategory = _label(
            item['master_category_name'] ?? item['master_category'],
          );
          final category = [
            subCategory,
            masterCategory,
          ].where((value) => value.isNotEmpty).toSet().join(' · ');
          final city = (item['city_state'] ?? item['city'] ?? '').toString();
          final impact =
              item['life_impacted_count'] ??
              item['impact_score'] ??
              _map(item['user'])['life_impacted_count'] ??
              _map(item['user'])['impact_score'];
          final id = (item['id'] ?? item['nomination_id'] ?? '').toString();
          final hasVoted =
              votedNominationIds.contains(id) ||
              item['has_voted'] == true ||
              item['has_voted_by_me'] == true;
          final applicationNumber = (item['application_number'] ?? '')
              .toString();
          final awardType = (item['award_type'] ?? '').toString();
          final creativeUrl = (item['creative_url'] ?? '').toString();
          final impactValue = impact?.toString() ?? '';
          final businessName = (item['business_name'] ?? '').toString();
          final detailLine = [
            if (category.isNotEmpty) category,
            if (businessName.isNotEmpty) businessName,
            if (awardType.isNotEmpty) awardType,
          ].join(' · ');
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: const BorderSide(color: AppColor.lightBorder),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppAvatar(imageUrl: picture, name: name, size: 38),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: AppColor.lightTextPrimary,
                              ),
                            ),
                            if (city.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_rounded,
                                    size: 12,
                                    color: AppColor.lightTextSecondary,
                                  ),
                                  const SizedBox(width: 3),
                                  Expanded(
                                    child: Text(
                                      city,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColor.lightTextSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (detailLine.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.work_outline_rounded,
                                    size: 12,
                                    color: AppColor.lightTextSecondary,
                                  ),
                                  const SizedBox(width: 3),
                                  Expanded(
                                    child: Text(
                                      detailLine,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColor.lightTextSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (ownNomination) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Your nomination${applicationNumber.isEmpty ? '' : ' · $applicationNumber'}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.primaryBlue,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (impactValue.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColor.lightBorder),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.person,
                                size: 14,
                                color: AppColor.primaryBlue,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                impactValue,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.primaryBlue,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  if (creativeUrl.startsWith('http')) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: AspectRatio(
                        aspectRatio: 4 / 3,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: id.isEmpty ? null : () => onCreative(item),
                            child: Image.network(
                              creativeUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  if (!isWinner && !ownNomination && id.isNotEmpty)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: hasVoted ? null : () => onVote(item),
                        child: Text(hasVoted ? 'Voted' : 'Vote'),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  bool _isOwnNomination(Map<String, dynamic> item) {
    if (item['is_own'] == true || item['is_mine'] == true) return true;
    final nestedUser = _map(item['user']);
    final itemUserId = (item['user_id'] ?? nestedUser['id'] ?? '').toString();
    if (currentUserId.isNotEmpty && itemUserId == currentUserId) return true;
    final itemEmail = (item['email'] ?? nestedUser['email'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    return currentUserEmail.isNotEmpty && itemEmail == currentUserEmail;
  }

  String _label(dynamic value) => value is Map
      ? (value['name'] ?? value['label'] ?? '').toString()
      : (value ?? '').toString();
}

class _AwardCreativePreviewSheet extends StatelessWidget {
  final Map<String, dynamic> nominee;
  final Future<Map<String, dynamic>> creativeFuture;

  const _AwardCreativePreviewSheet({
    required this.nominee,
    required this.creativeFuture,
  });

  Future<Uint8List> _loadImage(String url) async {
    final response = await AppDependencies.instance.dioClient.dio
        .get<List<int>>(
          url,
          options: Options(responseType: ResponseType.bytes),
        );
    return Uint8List.fromList(response.data ?? const <int>[]);
  }

  String _shareText(Map<String, dynamic> data, String imageUrl) {
    final id = (data['id'] ?? data['nomination_id'] ?? '').toString();
    final application = (data['application_number'] ?? id).toString();
    return [
      'Vote for ${(data['full_name'] ?? 'this nominee').toString()} in Peers Global Awards:',
      (data['voting_link'] ??
              'https://peersglobal.com/awards/vote/$application')
          .toString(),
      (data['creative_link'] ?? 'https://peersglobal.com/awards/creative/$id')
          .toString(),
      if (imageUrl.isNotEmpty) imageUrl,
    ].join('\n');
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: creativeFuture,
    initialData: nominee,
    builder: (context, snapshot) {
      final data = snapshot.data ?? nominee;
      final url = (data['creative_url'] ?? '').toString();
      final shareText = _shareText(data, url);
      return SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .92,
          ),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).dividerColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  (data['full_name'] ?? 'Award creative').toString(),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (url.startsWith('http'))
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Image.network(
                        url,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  )
                else if (snapshot.connectionState == ConnectionState.waiting)
                  const SizedBox(
                    height: 220,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => SharePlus.instance.share(
                        ShareParams(text: shareText),
                      ),
                      child: const Text('Share vote and creative'),
                    ),
                    if (url.startsWith('http')) ...[
                      TextButton(
                        onPressed: () async {
                          try {
                            final png = await _loadImage(url);
                            await SharePlus.instance.share(
                              ShareParams(
                                files: [
                                  XFile.fromData(
                                    png,
                                    mimeType: 'image/png',
                                    name: 'peers-global-award.png',
                                  ),
                                ],
                                text: shareText,
                              ),
                            );
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Could not share the creative image.',
                                  ),
                                ),
                              );
                            }
                          }
                        },
                        child: const Text('Share image'),
                      ),
                      TextButton(
                        onPressed: () async {
                          try {
                            await Gal.putImageBytes(
                              await _loadImage(url),
                              name: 'peers-global-award.png',
                            );
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Could not save the creative image.',
                                  ),
                                ),
                              );
                            }
                          }
                        },
                        child: const Text('Save image'),
                      ),
                    ],
                  ],
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _AwardVoteBottomSheet extends StatefulWidget {
  final String nomineeName;
  final String creativeUrl;
  final Future<String> creativeUrlFuture;
  final String initialName;
  final String initialEmail;
  final String initialMobile;

  const _AwardVoteBottomSheet({
    required this.nomineeName,
    required this.creativeUrl,
    required this.creativeUrlFuture,
    required this.initialName,
    required this.initialEmail,
    required this.initialMobile,
  });
  @override
  State<_AwardVoteBottomSheet> createState() => _AwardVoteBottomSheetState();
}

class _AwardVoteBottomSheetState extends State<_AwardVoteBottomSheet> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _mobile;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName);
    _email = TextEditingController(text: widget.initialEmail);
    _mobile = TextEditingController(text: widget.initialMobile);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _mobile.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final previewHeight = (MediaQuery.sizeOf(context).height * .36)
        .clamp(230.0, 320.0)
        .toDouble();
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .9,
          ),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Theme.of(context).dividerColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    'Vote for ${widget.nomineeName}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  FutureBuilder<String>(
                    future: widget.creativeUrlFuture,
                    initialData: widget.creativeUrl.isEmpty
                        ? null
                        : widget.creativeUrl,
                    builder: (context, snapshot) {
                      final url = snapshot.data ?? widget.creativeUrl;
                      if (url.startsWith('http')) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(
                            url,
                            height: previewHeight,
                            width: double.infinity,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        );
                      }
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return SizedBox(
                          height: previewHeight,
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                  const SizedBox(height: 14),
                  _input(_name, 'Your name'),
                  _input(_email, 'Email', email: true),
                  _input(_mobile, 'Mobile number'),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                      ),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            if (_form.currentState!.validate()) {
                              Navigator.pop(context, {
                                'voter_name': _name.text.trim(),
                                'voter_email': _email.text.trim(),
                                'voter_mobile': _mobile.text.trim(),
                              });
                            }
                          },
                          child: const Text('Submit vote'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _input(TextEditingController c, String label, {bool email = false}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: c,
        keyboardType: email ? TextInputType.emailAddress : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (v) =>
            v == null || v.trim().isEmpty || (email && !v.contains('@'))
            ? 'Enter a valid $label'
            : null,
      ),
    );

class AwardApplicationScreen extends StatefulWidget {
  const AwardApplicationScreen({super.key});
  @override
  State<AwardApplicationScreen> createState() => _AwardApplicationScreenState();
}

class _AwardApplicationScreenState extends State<AwardApplicationScreen> {
  final Dio _dio = AppDependencies.instance.dioClient.dio;
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(),
      _otp = TextEditingController(),
      _name = TextEditingController(),
      _business = TextEditingController(),
      _mobile = TextEditingController(),
      _city = TextEditingController(),
      _photo = TextEditingController(),
      _logo = TextEditingController();
  List<Map<String, dynamic>> _categories = [], _types = [];
  List<_AwardPackage> _packages = [];
  String? _categoryId, _subcategoryId, _awardType, _packageKey;
  String? _categoryError, _subcategoryError, _awardTypeError, _packageError;
  final _categoryFieldKey = GlobalKey();
  final _subcategoryFieldKey = GlobalKey();
  final _awardTypeFieldKey = GlobalKey();
  final _packageFieldKey = GlobalKey();
  final _profilePhotoFieldKey = GlobalKey();
  List<Map<String, dynamic>> _subcategories = [];
  bool _verified = false,
      _busy = false,
      _metaLoading = true,
      _otpSent = false,
      _done = false;
  String? _application, _paymentStatus;
  File? _nomineePhotoFile;
  File? _businessLogoFile;
  StreamSubscription<ProfileState>? _profileSubscription;
  @override
  void initState() {
    super.initState();
    try {
      final profileBloc = context.read<ProfileBloc>();
      final profile = profileBloc.state.profile;
      if (profile != null) _prefillFromProfile(profile);
      _profileSubscription = profileBloc.stream.listen((state) {
        final loadedProfile = state.profile;
        if (!mounted || loadedProfile == null) return;
        setState(() => _prefillFromProfile(loadedProfile));
      });
      if (profile == null) {
        profileBloc.add(const ProfileFetchRequested());
      }
    } catch (_) {}
    _loadMeta();
  }

  void _prefillFromProfile(ProfileEntity profile) {
    final profileEmail = (profile.email ?? '').trim();
    if (_email.text.trim().isEmpty) _email.text = profileEmail;
    if (profile.emailVerified &&
        profileEmail.isNotEmpty &&
        _email.text.trim().toLowerCase() == profileEmail.toLowerCase()) {
      _verified = true;
      _otpSent = false;
    }
    if (_name.text.trim().isEmpty) {
      final firstLast = [profile.firstName, profile.lastName]
          .whereType<String>()
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .join(' ');
      _name.text = firstLast.isNotEmpty ? firstLast : profile.displayName;
    }
    if (_business.text.trim().isEmpty) {
      _business.text = profile.companyName ?? '';
    }
    if (_mobile.text.trim().isEmpty) {
      _mobile.text = profile.phone ?? profile.secondaryMobile ?? '';
    }
    if (_city.text.trim().isEmpty) {
      final city = profile.businessCity?.trim().isNotEmpty == true
          ? profile.businessCity
          : profile.city?.name;
      final state = profile.businessState?.trim().isNotEmpty == true
          ? profile.businessState
          : profile.state;
      _city.text = [city, state]
          .whereType<String>()
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .toSet()
          .join(', ');
    }
    if (_photo.text.trim().isEmpty) {
      _photo.text = profile.profilePhotoUrl ?? '';
    }
  }

  @override
  void dispose() {
    _profileSubscription?.cancel();
    for (final c in [
      _email,
      _otp,
      _name,
      _business,
      _mobile,
      _city,
      _photo,
      _logo,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadMeta() async {
    setState(() => _metaLoading = true);
    try {
      // Intentionally fetched fresh on each Apply screen entry.
      final response = await _dio.get('/public/awards/meta');
      final data = _map(_payload(response.data));
      final rawCats = data['master_categories'] is List
          ? data['master_categories'] as List
          : const [];
      final rawTypes = data['award_types'] is List
          ? data['award_types'] as List
          : const [];
      final rawPackages = data['packages'] is List
          ? data['packages'] as List
          : const [];
      final packages = <String, _AwardPackage>{};
      final packageNames = <String>{};
      for (final raw in rawPackages) {
        if (raw is Map) {
          final p = _AwardPackage.fromJson(raw);
          final normalizedName = p.name.trim().toLowerCase();
          if (p.key.isNotEmpty &&
              normalizedName.isNotEmpty &&
              !packageNames.contains(normalizedName)) {
            packages.putIfAbsent(p.key, () => p);
            packageNames.add(normalizedName);
          }
        }
      }
      if (mounted)
        setState(() {
          _categories = rawCats
              .whereType<Map>()
              .map(_map)
              .where((c) => c['is_active'] != false)
              .toList();
          _types = rawTypes.whereType<Map>().map(_map).toList();
          _packages = packages.values.toList();
          _metaLoading = false;
        });
    } catch (e) {
      if (mounted)
        setState(() {
          _metaLoading = false;
          _show(_errorText(e));
        });
    }
  }

  String _errorText(Object e) => e is DioException && e.response?.data is Map
      ? ((e.response!.data as Map)['message']?.toString() ?? 'Request failed.')
      : 'Request failed. Please try again.';
  void _show(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _requestOtp({bool resend = false}) async {
    if (!_email.text.contains('@')) {
      _show('Enter a valid email address.');
      return;
    }
    setState(() => _busy = true);
    try {
      await _dio.post(
        resend ? '/public/awards/resend-otp' : '/public/awards/request-otp',
        data: {'email': _email.text.trim()},
      );
      if (mounted) {
        setState(() {
          _otpSent = true;
          _busy = false;
          if (resend) _otp.clear();
        });
        _show(
          resend
              ? 'A new code was requested. Check your inbox and spam folder.'
              : 'Verification code requested. Check your inbox and spam folder.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        final message = e is DioException
            ? _errorText(e)
            : e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
        _show(message);
      }
    }
  }

  Future<void> _verifyOtp() async {
    final verifiedEmail = _email.text.trim();
    setState(() => _busy = true);
    try {
      final response = await _dio.post(
        '/public/awards/verify-otp',
        data: {'email': _email.text.trim(), 'otp': _otp.text.trim()},
      );
      final data = _map(_payload(response.data)),
          profile = _map(data['profile']);
      if (data['verified'] != true)
        throw Exception('Email verification failed.');
      if (mounted)
        setState(() {
          _verified = true;
          _busy = false;
          _name.text = profile['full_name']?.toString() ?? _name.text;
          _business.text =
              profile['business_name']?.toString() ?? _business.text;
          _mobile.text = profile['whatsapp_mobile']?.toString() ?? _mobile.text;
          _city.text = profile['city_state']?.toString() ?? _city.text;
          _photo.text =
              profile['profile_picture_url']?.toString() ?? _photo.text;
          _logo.text = profile['business_logo_url']?.toString() ?? _logo.text;
        });
      if (!mounted) return;
      final currentProfile = context.read<ProfileBloc>().state.profile;
      if (data['email_verified'] == true && currentProfile != null) {
        context.read<ProfileBloc>().add(
          ProfileLocallyUpdated(
            currentProfile.copyWith(email: verifiedEmail, emailVerified: true),
          ),
        );
      } else {
        context.read<ProfileBloc>().add(
          const ProfileFetchRequested(forceRefresh: true),
        );
      }
      _show('Email verified and saved to your Peer profile.');
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _show(_errorText(e));
      }
    }
  }

  Future<void> _pickNomineePhoto() async {
    final picked = await AppImagePickerHelper.pickProfilePhoto(context);
    if (picked == null || !mounted) return;
    final file = File(picked.path);
    setState(() {
      _busy = true;
    });
    try {
      final result = await ProfilePhotoVerificationService(
        dioClient: AppDependencies.instance.dioClient,
      ).verifyAndUploadProfilePhoto(file);
      final uri = Uri.tryParse(result.fileUrl ?? '');
      if (!result.isValid ||
          uri == null ||
          uri.scheme != 'https' ||
          uri.host.isEmpty) {
        throw Exception(
          result.reason.isNotEmpty
              ? result.reason
              : 'Could not prepare a public HTTPS photo.',
        );
      }
      if (mounted) {
        setState(() {
          _nomineePhotoFile = file;
          _photo.text = uri.toString();
          _busy = false;
        });
      }
      if (!mounted) return;
      try {
        final updatedProfile = await AppDependencies.instance
            .updateProfileUseCase({'profile_photo_id': result.fileId});
        if (mounted) {
          context.read<ProfileBloc>().add(
            ProfileLocallyUpdated(updatedProfile),
          );
          _show('Profile photo updated and added to your nomination.');
        }
      } catch (error) {
        debugPrint('[Awards] Could not update profile photo: $error');
        if (mounted) {
          _show(
            'Photo added to your nomination, but your Peer profile could not be updated.',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        final message = e is DioException
            ? _errorText(e)
            : e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
        _show(message);
      }
    }
  }

  Future<void> _pickBusinessLogo() async {
    final picked = await AppImagePickerHelper.pickFlexiblePhoto(
      context,
      sheetTitle: 'Select business logo',
      sheetSubtitle: 'Choose a logo from your gallery or camera',
      cropperTitle: 'Adjust business logo',
    );
    if (picked == null || !mounted) return;
    final file = File(picked.path);
    setState(() => _busy = true);
    try {
      final fileName = file.path.split(RegExp(r'[/\\]')).last;
      final response = await _dio.post(
        ApiEndpoints.fileUpload,
        data: FormData.fromMap({
          'file': await MultipartFile.fromFile(file.path, filename: fileName),
        }),
      );
      final data = _map(_payload(response.data));
      final url = (data['url'] ?? data['file_url'] ?? '').toString().trim();
      final uri = Uri.tryParse(url);
      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
        throw Exception('The uploaded logo did not return a valid HTTPS URL.');
      }
      if (!mounted) return;
      setState(() {
        _businessLogoFile = file;
        _logo.text = uri.toString();
        _busy = false;
      });
      _show('Business logo added to your nomination.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _show(error is DioException ? _errorText(error) : error.toString());
    }
  }

  Future<void> _submit({String? paymentId, String? orderId}) async {
    if (!_validateApplication()) return;
    if (_awardType == 'rated' && (paymentId == null || paymentId.isEmpty)) {
      _show(
        'Razorpay did not return a payment reference. The nomination was not submitted.',
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final response = await _dio.post(
        '/public/awards/nominations',
        data: {
          'full_name': _name.text.trim(),
          'business_name': _business.text.trim(),
          'whatsapp_mobile': _mobile.text.trim(),
          'email': _email.text.trim(),
          'city_state': _city.text.trim(),
          'profile_picture_url': _photo.text.trim(),
          if (_logo.text.trim().isNotEmpty)
            'business_logo_url': _logo.text.trim(),
          'master_category_id': _categoryId,
          'sub_category_id': _subcategoryId,
          'award_type': _awardType,
          if (_awardType == 'rated') 'package_key': _packageKey,
          if (_awardType == 'rated') 'payment_order_id': orderId ?? '',
          if (paymentId != null) 'payment_reference': paymentId,
          'source': 'flutter_app',
        },
      );
      final data = _map(_payload(response.data));
      if (mounted)
        setState(() {
          _busy = false;
          _done = true;
          _application = data['application_number']?.toString() ?? '';
          _paymentStatus = data['payment_status']?.toString() ?? 'not_required';
        });
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _show(_errorText(e));
      }
    }
  }

  Future<void> _pay() async {
    if (!_validateApplication()) return;
    final package = _packages.where((p) => p.key == _packageKey).firstOrNull;
    if (package == null) {
      _show('Choose a rated-award package.');
      return;
    }
    await RazorpayService.instance.openCheckoutWithGstinCheck(
      context,
      key: 'rzp_live_Sqo1tQbfQmoEB9',
      amount: (package.total * 100).round(),
      currency: 'INR',
      name: 'Peers Global Awards',
      description: package.name,
      orderId: '',
      prefillName: _name.text.trim(),
      prefillEmail: _email.text.trim(),
      prefillContact: _mobile.text.trim(),
      onSuccess: (PaymentSuccessResponse r) =>
          _submit(paymentId: r.paymentId, orderId: r.orderId),
      onError: (PaymentFailureResponse r) =>
          _show('Payment failed: ${r.message ?? 'Please try again.'}'),
    );
  }

  bool _validateApplication() {
    final missingCategory = _categoryId == null;
    final missingSubcategory = _subcategoryId == null;
    final missingAwardType = _awardType == null;
    final missingPackage = _awardType == 'rated' && _packageKey == null;
    setState(() {
      _categoryError = missingCategory ? 'Choose a category.' : null;
      _subcategoryError = missingSubcategory ? 'Choose a sub-category.' : null;
      _awardTypeError = missingAwardType ? 'Choose an award type.' : null;
      _packageError = missingPackage ? 'Choose a rated award package.' : null;
    });

    final missingSelection = <(String?, GlobalKey)>[
      (_categoryError, _categoryFieldKey),
      (_subcategoryError, _subcategoryFieldKey),
      (_awardTypeError, _awardTypeFieldKey),
      (_packageError, _packageFieldKey),
    ].where((item) => item.$1 != null).firstOrNull;
    if (missingSelection != null) {
      _show(missingSelection.$1!);
      _scrollToField(missingSelection.$2);
      return false;
    }
    if (!_verified) {
      _show('Verify the Email address field before continuing.');
      return false;
    }
    if (!_form.currentState!.validate()) {
      _show('Complete the required fields in the form.');
      return false;
    }
    final photo = Uri.tryParse(_photo.text.trim());
    if (photo == null || photo.scheme != 'https' || photo.host.isEmpty) {
      _show('Choose a profile photo before submitting.');
      _scrollToField(_profilePhotoFieldKey);
      return false;
    }
    if (_logo.text.trim().isNotEmpty) {
      final logo = Uri.tryParse(_logo.text.trim());
      if (logo == null || logo.scheme != 'https' || logo.host.isEmpty) {
        _show('Business logo must be a public HTTPS URL.');
        return false;
      }
    }
    final digits = _mobile.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10 || digits.length > 15) {
      _show('WhatsApp mobile must contain 10 to 15 digits.');
      return false;
    }
    return true;
  }

  void _scrollToField(GlobalKey key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final fieldContext = key.currentContext;
      if (fieldContext == null || !mounted) return;
      Scrollable.ensureVisible(
        fieldContext,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
        alignment: .12,
      );
    });
  }

  Widget _selectionField({
    required GlobalKey key,
    required String label,
    required String value,
    required VoidCallback onTap,
    String? error,
    bool enabled = true,
  }) => KeyedSubtree(
    key: key,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _selectionTile(
          label: label,
          value: value,
          enabled: enabled,
          onTap: onTap,
        ),
        if (error != null) ...[
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              error,
              style: AppTypography.bodySmall.copyWith(color: AppColor.error),
            ),
          ),
        ],
      ],
    ),
  );

  String _selectedName(List<Map<String, dynamic>> options, String? id) =>
      options
          .where((item) => item['id']?.toString() == id)
          .map((item) => item['name']?.toString() ?? '')
          .firstOrNull ??
      '';

  Future<String?> _chooseFromSheet({
    required String title,
    required List<({String value, String label, String? detail})> options,
    required String? selected,
  }) => showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) =>
        _AwardChoiceSheet(title: title, options: options, selected: selected),
  );

  Widget _selectionTile({
    required String label,
    required String value,
    required VoidCallback onTap,
    bool enabled = true,
  }) => Opacity(
    opacity: enabled ? 1 : .55,
    child: InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColor.lightBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColor.lightTextMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyLarge.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              'Choose',
              style: AppTypography.labelMedium.copyWith(
                color: AppColor.primaryBlue,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _sectionCard({
    required String title,
    required String subtitle,
    required Widget child,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppColor.lightBorder.withValues(alpha: .8)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x090F172A),
          blurRadius: 18,
          offset: Offset(0, 7),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.titleSmall.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        child,
      ],
    ),
  );

  Widget _awardDetailsStep() {
    final categoryName = _selectedName(_categories, _categoryId);
    final subcategoryName = _selectedName(_subcategories, _subcategoryId);
    return _sectionCard(
      title: 'Choose your award',
      subtitle: 'Select the category and award path that fit your work.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _selectionField(
            key: _categoryFieldKey,
            label: 'MASTER CATEGORY',
            value: categoryName.isEmpty ? 'Choose a category' : categoryName,
            error: _categoryError,
            onTap: () async {
              final value = await _chooseFromSheet(
                title: 'Choose a category',
                selected: _categoryId,
                options: _categories
                    .map(
                      (c) => (
                        value: c['id'].toString(),
                        label: c['name'].toString(),
                        detail: null,
                      ),
                    )
                    .toList(),
              );
              if (value == null) return;
              final category = _categories.firstWhere(
                (c) => c['id']?.toString() == value,
                orElse: () => {},
              );
              setState(() {
                _categoryId = value;
                _subcategoryId = null;
                _categoryError = null;
                _subcategoryError = null;
                _subcategories =
                    (category['sub_categories'] is List
                            ? category['sub_categories'] as List
                            : const [])
                        .whereType<Map>()
                        .map(_map)
                        .where((c) => c['is_active'] != false)
                        .toList();
              });
            },
          ),
          const SizedBox(height: 10),
          _selectionField(
            key: _subcategoryFieldKey,
            label: 'SUB-CATEGORY',
            value: subcategoryName.isEmpty
                ? 'Choose a sub-category'
                : subcategoryName,
            error: _subcategoryError,
            enabled: _subcategories.isNotEmpty,
            onTap: () async {
              final value = await _chooseFromSheet(
                title: 'Choose a sub-category',
                selected: _subcategoryId,
                options: _subcategories
                    .map(
                      (c) => (
                        value: c['id'].toString(),
                        label: c['name'].toString(),
                        detail: null,
                      ),
                    )
                    .toList(),
              );
              if (value != null) {
                setState(() {
                  _subcategoryId = value;
                  _subcategoryError = null;
                });
              }
            },
          ),
          const SizedBox(height: 18),
          _selectionField(
            key: _awardTypeFieldKey,
            label: 'AWARD TYPE',
            value:
                _types
                    .where((t) => t['key']?.toString() == _awardType)
                    .map(
                      (t) => (t['label'] ?? t['title'] ?? t['key']).toString(),
                    )
                    .firstOrNull ??
                'Choose an award type',
            error: _awardTypeError,
            enabled: _types.isNotEmpty,
            onTap: () async {
              final value = await _chooseFromSheet(
                title: 'Choose an award type',
                selected: _awardType,
                options: _types
                    .map(
                      (t) => (
                        value: t['key'].toString(),
                        label: (t['label'] ?? t['title'] ?? t['key'])
                            .toString(),
                        detail:
                            [
                                  t['description']?.toString(),
                                  t['badge']?.toString(),
                                ]
                                .whereType<String>()
                                .where((s) => s.isNotEmpty)
                                .join(' · '),
                      ),
                    )
                    .toList(),
              );
              if (value != null)
                setState(() {
                  _awardType = value;
                  _awardTypeError = null;
                  if (value != 'rated') _packageKey = null;
                  _packageError = null;
                });
            },
          ),
          if (_awardType == 'rated') ...[
            const SizedBox(height: 10),
            _selectionField(
              key: _packageFieldKey,
              label: 'RATED AWARD PACKAGE',
              value:
                  _packages
                      .where((p) => p.key == _packageKey)
                      .map((p) => '${p.name} · ₹${p.total.toStringAsFixed(0)}')
                      .firstOrNull ??
                  'Choose a package',
              error: _packageError,
              enabled: _packages.isNotEmpty,
              onTap: () async {
                final value = await _chooseFromSheet(
                  title: 'Choose a package',
                  selected: _packageKey,
                  options: _packages
                      .map(
                        (p) => (
                          value: p.key,
                          label: '${p.name} · ₹${p.total.toStringAsFixed(0)}',
                          detail: [
                            p.description,
                            '₹${p.base.toStringAsFixed(0)} base + ₹${p.gst.toStringAsFixed(0)} GST',
                            ...p.features,
                          ].where((s) => s.isNotEmpty).join(' · '),
                        ),
                      )
                      .toList(),
                );
                if (value != null) {
                  setState(() {
                    _packageKey = value;
                    _packageError = null;
                  });
                }
              },
            ),
            if (_packageKey != null) ...[
              const SizedBox(height: 4),
              Builder(
                builder: (_) {
                  final p = _packages.firstWhere((p) => p.key == _packageKey);
                  return Text(
                    '₹${p.base.toStringAsFixed(0)} base + ₹${p.gst.toStringAsFixed(0)} GST = ₹${p.total.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: AppColor.lightTextSecondary,
                      fontSize: 12,
                    ),
                  );
                },
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _emailStep() => _sectionCard(
    title: 'Verify your email',
    subtitle: 'We’ll send a one-time code to confirm this application.',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _email,
          readOnly: _verified,
          keyboardType: TextInputType.emailAddress,
          decoration: _fieldDecoration('Email address'),
          validator: _required,
        ),
        const SizedBox(height: 12),
        if (_verified)
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Verified as ${_email.text}',
                    style: AppTypography.bodyMedium.copyWith(
                      color: const Color(0xFF047857),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _otp,
                  keyboardType: TextInputType.number,
                  decoration: _fieldDecoration('6-digit code'),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: _otpSent ? _verifyOtp : _requestOtp,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColor.primaryBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: Text(_otpSent ? 'Verify code' : 'Send code'),
              ),
            ],
          ),
        if (!_verified) ...[
          const SizedBox(height: 8),
          if (_otpSent)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _busy ? null : () => _requestOtp(resend: true),
                child: const Text('Resend code'),
              ),
            )
          else
            const Text(
              'You can autofill your contact details after verification.',
              style: TextStyle(
                fontSize: 12,
                color: AppColor.lightTextSecondary,
              ),
            ),
        ],
      ],
    ),
  );

  InputDecoration _fieldDecoration(String label) => InputDecoration(
    labelText: label,
    labelStyle: AppTypography.bodyMedium.copyWith(
      color: AppColor.lightTextPrimary,
      fontWeight: FontWeight.w500,
    ),
    filled: true,
    fillColor: const Color(0xFFF8FAFC),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColor.lightBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColor.primaryBlue, width: 1.5),
    ),
  );

  Widget _profileStep() => _sectionCard(
    title: 'Nominee profile',
    subtitle: 'These details will appear on your award nomination.',
    child: Column(
      children: [
        for (final entry in [
          (_name, 'Full name'),
          (_business, 'Business name'),
          (_mobile, 'WhatsApp mobile'),
          (_city, 'City, State'),
        ]) ...[
          TextFormField(
            controller: entry.$1,
            keyboardType: entry.$2 == 'WhatsApp mobile'
                ? TextInputType.phone
                : TextInputType.text,
            decoration: _fieldDecoration('${entry.$2} *'),
            validator: _required,
          ),
          const SizedBox(height: 11),
        ],
        _nomineePhotoPicker(),
        const SizedBox(height: 14),
        _businessLogoPicker(),
      ],
    ),
  );

  Widget _businessLogoPicker() {
    final hasLogo = _logo.text.trim().isNotEmpty;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 68,
            height: 68,
            color: const Color(0xFFF1F5F9),
            child: _businessLogoFile != null
                ? Image.file(_businessLogoFile!, fit: BoxFit.contain)
                : hasLogo
                ? Image.network(
                    _logo.text.trim(),
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Center(
                      child: Text('Logo', style: TextStyle(fontSize: 11)),
                    ),
                  )
                : const Center(
                    child: Text('Optional', style: TextStyle(fontSize: 10)),
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Business logo (optional)',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColor.lightTextPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                hasLogo
                    ? 'Logo ready for your nomination.'
                    : 'Choose an image from your gallery.',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColor.lightTextSecondary,
                ),
              ),
              TextButton(
                onPressed: _busy ? null : _pickBusinessLogo,
                child: Text(hasLogo ? 'Change logo' : 'Choose logo'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _nomineePhotoPicker() {
    final hasProfilePhoto = _photo.text.trim().startsWith('https://');
    final helper = _nomineePhotoFile != null
        ? 'Selected photo is uploaded and ready.'
        : hasProfilePhoto
        ? 'Using your profile photo. You can choose another.'
        : 'No profile photo found. Choose one to continue.';
    return Row(
      key: _profilePhotoFieldKey,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 76,
            height: 76,
            color: const Color(0xFFF1F5F9),
            child: _nomineePhotoFile != null
                ? Image.file(_nomineePhotoFile!, fit: BoxFit.cover)
                : hasProfilePhoto
                ? Image.network(
                    _photo.text.trim(),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Center(child: Text('Photo')),
                  )
                : const Center(child: Text('No photo')),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Profile photo *',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColor.lightTextPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                helper,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColor.lightTextSecondary,
                ),
              ),
              const SizedBox(height: 5),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: _pickNomineePhoto,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColor.primaryBlue,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                  ),
                  child: Text(
                    hasProfilePhoto || _nomineePhotoFile != null
                        ? 'Change photo'
                        : 'Choose photo',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_done)
      return Scaffold(
        appBar: AppCommonBar(title: 'Nomination received', showBack: true),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Nomination submitted',
                    style: AppTypography.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your application is now pending admin approval.',
                    textAlign: TextAlign.center,
                  ),
                  if ((_application ?? '').isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const Text('APPLICATION NUMBER'),
                    const SizedBox(height: 5),
                    SelectableText(
                      _application!,
                      style: AppTypography.titleMedium.copyWith(
                        color: AppColor.primaryBlue,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  if (_paymentStatus == 'paid')
                    Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text('Rated award payment received.'),
                    ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

    if (_metaLoading || _categories.isEmpty)
      return Scaffold(
        appBar: AppCommonBar(title: 'Apply for Award', showBack: true),
        body: SafeArea(
          child: _metaLoading
              ? const Center(child: CircularProgressIndicator())
              : Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Award options could not be loaded.'),
                      TextButton(
                        onPressed: _loadMeta,
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
        ),
      );

    final selectedPackage = _packages
        .where((package) => package.key == _packageKey)
        .firstOrNull;
    return Scaffold(
      backgroundColor: AppColor.lightScaffoldBg,
      resizeToAvoidBottomInset: true,
      appBar: AppCommonBar(title: 'Apply for Award', showBack: true),
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            Form(
              key: _form,
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                      children: [
                        _awardDetailsStep(),
                        _emailStep(),
                        _profileStep(),
                        Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: Text(
                            'Approved nominees become eligible for their creative and public voting. No jury form is required.',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColor.lightTextSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SafeArea(
                    top: false,
                    minimum: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x100F172A),
                            blurRadius: 16,
                            offset: Offset(0, -4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: _awardType == 'rated'
                                  ? (selectedPackage == null ? null : _pay)
                                  : _submit,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(52),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              child: Text(
                                _awardType == 'rated'
                                    ? selectedPackage == null
                                          ? 'Choose a Rated Package'
                                          : 'Pay ₹${selectedPackage.total.toStringAsFixed(0)} & Submit Nomination'
                                    : 'Submit ',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_busy)
              Positioned.fill(
                child: ColoredBox(
                  color: const Color(0x33000000),
                  child: const Center(child: CircularProgressIndicator()),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String? _required(String? v) =>
      v == null || v.trim().isEmpty ? 'Required' : null;
}

class _AwardChoiceSheet extends StatelessWidget {
  final String title;
  final List<({String value, String label, String? detail})> options;
  final String? selected;
  const _AwardChoiceSheet({
    required this.title,
    required this.options,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.only(bottom: 14),
    child: Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .76,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: AppColor.lightBorder,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.titleMedium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
              itemCount: options.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final option = options[index];
                final isSelected = option.value == selected;
                return Material(
                  color: isSelected
                      ? const Color(0xFFEFF6FF)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(15),
                  child: InkWell(
                    onTap: () => Navigator.pop(context, option.value),
                    borderRadius: BorderRadius.circular(15),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: isSelected
                              ? AppColor.primaryBlue
                              : AppColor.lightBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  option.label,
                                  style: AppTypography.bodyLarge.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (option.detail != null &&
                                    option.detail!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    option.detail!,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: AppColor.lightTextSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (isSelected)
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Text(
                                'Selected',
                                style: AppTypography.labelSmall.copyWith(
                                  color: AppColor.primaryBlue,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
