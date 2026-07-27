import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/services/api_service.dart';
import 'package:intl/intl.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import 'package:unity/widgets/city_search_bottom_sheet.dart';
import '../bloc/meeting_bloc.dart';
import '../bloc/meeting_event.dart';
import '../bloc/meeting_state.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';

class ScheduleMeetingFormScreen extends StatefulWidget {
  /// Optionally pre-fill a peer (e.g. when navigated from a profile page)
  final String? prefilledPeerId;
  final String? prefilledPeerName;
  final String? prefilledPeerAvatar;
  final String? prefilledPeerCompanyName;

  const ScheduleMeetingFormScreen({
    super.key,
    this.prefilledPeerId,
    this.prefilledPeerName,
    this.prefilledPeerAvatar,
    this.prefilledPeerCompanyName,
  });

  @override
  State<ScheduleMeetingFormScreen> createState() =>
      _ScheduleMeetingFormScreenState();
}

class _ScheduleMeetingFormScreenState
    extends State<ScheduleMeetingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();
  final _placeController = TextEditingController();
  final _memberSearchController = TextEditingController();

  String? _selectedPeerId;
  String? _selectedPeerName;
  String? _selectedPeerAvatar;
  String? _selectedPeerCompanyName;

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  List<Map<String, dynamic>> _members =
      MembersCacheService.instance.cachedMembers;
  bool _isLoadingMembers = false;

  @override
  void initState() {
    super.initState();
    _loadMembers();
    if (widget.prefilledPeerId != null) {
      _selectedPeerId = widget.prefilledPeerId;
      _selectedPeerName = widget.prefilledPeerName;
      _selectedPeerAvatar = widget.prefilledPeerAvatar;
      _selectedPeerCompanyName = widget.prefilledPeerCompanyName;
      _memberSearchController.text = widget.prefilledPeerName ?? '';
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _placeController.dispose();
    _memberSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    setState(() => _isLoadingMembers = true);
    try {
      final members = await MembersCacheService.instance.getMembers();
      if (mounted) setState(() => _members = members);
    } catch (_) {}
    if (mounted) setState(() => _isLoadingMembers = false);
  }

  String? _getMemberProp(Map<String, dynamic> member, String prop) {
    final user = member['user'] is Map
        ? member['user'] as Map<String, dynamic>
        : null;
    switch (prop) {
      case 'displayName':
        return (user?['name'] ??
                user?['display_name'] ??
                member['name'] ??
                member['display_name'])
            ?.toString();
      case 'profilePhotoUrl':
        return (user?['profile_photo_url'] ??
                member['profile_photo_url'])
            ?.toString();
      case 'companyName':
        return (user?['company_name'] ?? member['company_name'])?.toString();
      default:
        return null;
    }
  }

  void _showMemberSelectionSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _MemberPickerSheet(
        members: _members,
        isLoading: _isLoadingMembers,
        getMemberProp: _getMemberProp,
        onSelect: (member) {
          setState(() {
            _selectedPeerId = member['id']?.toString();
            _selectedPeerName = _getMemberProp(member, 'displayName');
            _selectedPeerAvatar = _getMemberProp(member, 'profilePhotoUrl');
            _selectedPeerCompanyName = _getMemberProp(member, 'companyName');
            _memberSearchController.text = _selectedPeerName ?? '';
          });
        },
      ),
    );
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppColor.buttonbackgroundcolor,
            onPrimary: Colors.white,
            onSurface: Colors.black,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppColor.buttonbackgroundcolor,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  void _handleSubmit() {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedPeerId == null) {
      AppSnackBar.showError(context, 'Please select a member to meet with');
      return;
    }
    if (_selectedDate == null || _selectedTime == null) {
      AppSnackBar.showError(context, 'Please select meeting date and time');
      return;
    }

    if (AccessControlService.isFreePeer) {
      Navigator.pop(context, true);
      Navigator.push(context, SubscriptionScreen.route());
      return;
    }

    final scheduledDateTime = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    context.read<MeetingBloc>().add(
      CreateMeetingRequestEvent(
        requesteeId: _selectedPeerId!,
        scheduledAt: scheduledDateTime,
        place: _placeController.text.trim(),
        message: _messageController.text.trim(),
      ),
    );
  }

  bool get _hasChanges =>
      _selectedPeerId != null ||
      _selectedDate != null ||
      _placeController.text.isNotEmpty ||
      _messageController.text.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return BlocListener<MeetingBloc, MeetingState>(
      listener: (context, state) {
        if (state.successMessage == 'Meeting request sent successfully') {
          if (AccessControlService.isFreePeer) {
            Navigator.pop(context, true);
            Navigator.push(context, SubscriptionScreen.route());
          } else {
            AppSnackBar.showSuccess(
              context,
              'Meeting scheduled successfully!',
            );
            Navigator.pop(context, true);
          }
        } else if (state.error != null && !state.isSentLoading) {
          AppSnackBar.showError(context, state.error!);
        }
      },
      child: FormDiscardBarrier(
        hasUnsavedChanges: () => _hasChanges,
        child: Scaffold(
          backgroundColor: AppColor.backgroundLight,
          appBar: SharedAppBar(
            title: const Text('Schedule a Meeting'),
          ),
          body: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Member Picker ────────────────────────────────────────
                  Text('Meet With', style: AppTypography.label),
                  const SizedBox(height: 8),
                  _buildMemberSearchField(),
                  const SizedBox(height: 16),

                  // ── Date + Time Row ──────────────────────────────────────
                  Text('When', style: AppTypography.label),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _buildDateField()),
                      const SizedBox(width: 12),
                      Expanded(child: _buildTimeField()),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Place ────────────────────────────────────────────────
                  Text('Place', style: AppTypography.label),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _placeController,
                    readOnly: true,
                    decoration: InputDecoration(
                      hintText: 'Select meeting place (city)',
                      hintStyle: AppTypography.inputHint,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      prefixIcon: Icon(
                        Icons.location_on_outlined,
                        color: AppColor.iconSecondary,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColor.borderLight),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColor.borderLight),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: AppColor.buttonbackgroundcolor,
                          width: 2,
                        ),
                      ),
                    ),
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (context) => CitySearchBottomSheet(
                          onCitySelected: (city, countryName) {
                            _placeController.text = '${city.name}, $countryName';
                          },
                        ),
                      );
                    },
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Please select a meeting place' : null,
                  ),
                  const SizedBox(height: 16),

                  // ── Message ──────────────────────────────────────────────
                  Text('Message', style: AppTypography.label),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _messageController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText:
                          'E.g., Let us meet for collaboration discussion.',
                      hintStyle: AppTypography.inputHint,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.all(16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColor.borderLight),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColor.borderLight),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: AppColor.buttonbackgroundcolor,
                          width: 2,
                        ),
                      ),
                    ),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Please enter a message' : null,
                  ),
                  const SizedBox(height: 32),

                  // ── Submit Button ────────────────────────────────────────
                  BlocBuilder<MeetingBloc, MeetingState>(
                    builder: (context, state) => SizedBox(
                      width: double.infinity,
                      child: PrimaryPillButton(
                        label: 'Send Meeting Request',
                        isLoading: state.isSentLoading,
                        onPressed: state.isSentLoading ? null : _handleSubmit,
                        backgroundColor: AppColor.buttonbackgroundcolor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMemberSearchField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _memberSearchController,
          readOnly: true,
          onTap: _showMemberSelectionSheet,
          decoration: InputDecoration(
            hintText: 'Select a member to meet with...',
            hintStyle: AppTypography.inputHint,
            prefixIcon: Icon(Icons.search, color: AppColor.iconSecondary),
            suffixIcon: _selectedPeerId != null
                ? IconButton(
                    icon: Icon(Icons.close, color: AppColor.iconSecondary),
                    onPressed: () => setState(() {
                      _selectedPeerId = null;
                      _selectedPeerName = null;
                      _selectedPeerAvatar = null;
                      _selectedPeerCompanyName = null;
                      _memberSearchController.clear();
                    }),
                  )
                : _isLoadingMembers
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColor.buttonbackgroundcolor,
                width: 2,
              ),
            ),
          ),
          validator: (_) =>
              _selectedPeerId == null ? 'Please select a member' : null,
        ),
        if (_selectedPeerId != null && _selectedPeerName != null)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColor.primaryUltraLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                AppAvatarSizes.createWithFallback(
                  imageUrl: (_selectedPeerAvatar?.isNotEmpty ?? false)
                      ? _selectedPeerAvatar
                      : null,
                  userName: _selectedPeerName,
                  size: AppAvatarSizes.medium,
                  backgroundColor: AppColor.primary,
                  initialsTextColor: Colors.white,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedPeerName!.toUpperCase(),
                        style: TextStyle(
                          color: AppColor.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_selectedPeerCompanyName?.isNotEmpty ?? false)
                        Text(
                          _selectedPeerCompanyName!,
                          style: TextStyle(
                            color: AppColor.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(
                  Icons.check_circle,
                  color: AppColor.buttonbackgroundcolor,
                  size: 20,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildDateField() => InkWell(
        onTap: _selectDate,
        child: InputDecorator(
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            prefixIcon: Icon(
              Icons.calendar_today,
              color: AppColor.iconSecondary,
              size: 20,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
          ),
          child: Text(
            _selectedDate == null
                ? 'Select Date'
                : DateFormat('dd MMM yyyy').format(_selectedDate!),
            style: AppTypography.input.withColor(
              _selectedDate == null
                  ? AppColor.textTertiary
                  : AppColor.textPrimary,
            ),
          ),
        ),
      );

  Widget _buildTimeField() => InkWell(
        onTap: _selectTime,
        child: InputDecorator(
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            prefixIcon: Icon(
              Icons.access_time,
              color: AppColor.iconSecondary,
              size: 20,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
          ),
          child: Text(
            _selectedTime == null
                ? 'Select Time'
                : _selectedTime!.format(context),
            style: AppTypography.input.withColor(
              _selectedTime == null
                  ? AppColor.textTertiary
                  : AppColor.textPrimary,
            ),
          ),
        ),
      );
}

// ─── Member Picker Bottom Sheet ─────────────────────────────────────────────

class _MemberPickerSheet extends StatefulWidget {
  final List<Map<String, dynamic>> members;
  final bool isLoading;
  final String? Function(Map<String, dynamic>, String) getMemberProp;
  final ValueChanged<Map<String, dynamic>> onSelect;

  const _MemberPickerSheet({
    required this.members,
    required this.isLoading,
    required this.getMemberProp,
    required this.onSelect,
  });

  @override
  State<_MemberPickerSheet> createState() => _MemberPickerSheetState();
}

class _MemberPickerSheetState extends State<_MemberPickerSheet> {
  final _searchController = TextEditingController();
  
  List<Map<String, dynamic>> _loadedMembers = [];
  int _currentPage = 1;
  bool _isFetchingMore = false;
  bool _hasMore = true;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    if (widget.members.isEmpty) {
      _fetchPage(refresh: true);
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged() {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _loadedMembers = [];
        _currentPage = 1;
        _hasMore = true;
      });
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      _fetchPage(refresh: true);
    });
  }

  List<Map<String, dynamic>> _extractMembersList(dynamic data) {
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is Map) {
        final dataMap = data['data'] as Map<String, dynamic>;
        if (dataMap.containsKey('items') && dataMap['items'] is List) {
          return List<Map<String, dynamic>>.from(dataMap['items']);
        }
      } else if (data.containsKey('items') && data['items'] is List) {
        return List<Map<String, dynamic>>.from(data['items']);
      } else if (data.containsKey('data') && data['data'] is List) {
        return List<Map<String, dynamic>>.from(data['data']);
      }
    } else if (data is List) {
      return List<Map<String, dynamic>>.from(data);
    }
    return [];
  }

  List<Map<String, dynamic>> _normalizeMembers(List<dynamic> rawList) {
    return rawList.map((m) {
      if (m is! Map) return <String, dynamic>{};
      final member = Map<String, dynamic>.from(m);
      
      final String name = member['display_name']?.toString() ?? member['name']?.toString() ?? '';
      final String photo = member['profile_photo_url']?.toString() ?? member['profile_photo_image']?.toString() ?? '';
      final String company = member['company_name']?.toString() ?? member['business_name']?.toString() ?? member['company']?.toString() ?? '';
      
      member['display_name'] = name;
      member['profile_photo_url'] = photo;
      member['company_name'] = company;
      return member;
    }).where((m) => m.isNotEmpty).toList();
  }

  Future<void> _fetchPage({bool refresh = false}) async {
    if (_isFetchingMore) return;
    if (!refresh && !_hasMore) return;

    if (refresh) {
      setState(() {
        _currentPage = 1;
        _hasMore = true;
        _loadedMembers = [];
      });
    }

    setState(() {
      _isFetchingMore = true;
    });

    try {
      final query = _searchController.text.trim();
      final apiService = ApiService();
      final response = await apiService.get(
        '/members/limited?page=$_currentPage&per_page=20&search=${Uri.encodeComponent(query)}',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final rawItems = _extractMembersList(data);
        final newMembers = _normalizeMembers(rawItems);

        if (mounted) {
          setState(() {
            _loadedMembers.addAll(newMembers);
            _currentPage++;
            if (newMembers.length < 20) {
              _hasMore = false;
            }
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _hasMore = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _hasMore = false;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isFetchingMore = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> get _displayList {
    if (_searchController.text.trim().isEmpty) {
      return widget.members.isNotEmpty ? widget.members : _loadedMembers;
    }
    return _loadedMembers;
  }

  @override
  Widget build(BuildContext context) {
    final list = _displayList;
    final showLoadingIndicator = widget.isLoading || (_isFetchingMore && _loadedMembers.isEmpty);
    
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Select Member', style: AppTypography.title.bold),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _searchController,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'Search by name or company...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: AppColor.backgroundLight,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: showLoadingIndicator
                  ? const Center(child: CircularProgressIndicator())
                  : list.isEmpty
                      ? Center(
                          child: Text(
                            'No members found',
                            style: AppTypography.body
                                .withColor(AppColor.textSecondary),
                          ),
                        )
                      : NotificationListener<ScrollNotification>(
                          onNotification: (ScrollNotification scrollInfo) {
                            if (scrollInfo.metrics.pixels >= scrollInfo.metrics.maxScrollExtent - 200) {
                              if (_searchController.text.trim().isNotEmpty || widget.members.isEmpty) {
                                _fetchPage();
                              }
                            }
                            return false;
                          },
                          child: ListView.builder(
                            controller: scrollController,
                            itemCount: list.length + (_isFetchingMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= list.length) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Center(child: CircularProgressIndicator()),
                                );
                              }
                              
                              final member = list[index];
                              final name =
                                  widget.getMemberProp(member, 'displayName') ??
                                      'Unknown';
                              final company =
                                  widget.getMemberProp(member, 'companyName');
                              final photo =
                                  widget.getMemberProp(member, 'profilePhotoUrl');
                              return ListTile(
                                leading: AppAvatarSizes.createWithFallback(
                                  imageUrl: photo?.isNotEmpty == true ? photo : null,
                                  userName: name,
                                  size: AppAvatarSizes.medium,
                                  backgroundColor: AppColor.primary,
                                  initialsTextColor: Colors.white,
                                ),
                                title: Text(name, style: AppTypography.listTitle),
                                subtitle: company?.isNotEmpty == true
                                    ? Text(
                                        company!,
                                        style: AppTypography.bodySmall,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      )
                                    : null,
                                onTap: () {
                                  Navigator.pop(context);
                                  widget.onSelect(member);
                                },
                              );
                            },
                          ),
                        ),
            ),
          ],
        );
      },
    );
  }
}
