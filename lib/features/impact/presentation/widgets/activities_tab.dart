import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/utils/label_extension.dart';
import '../bloc/my_impacts_bloc.dart';
import '../bloc/my_impacts_event.dart';
import '../bloc/my_impacts_state.dart';

class ActivitiesTab extends StatefulWidget {
  final VoidCallback onSubmitSuccess;

  const ActivitiesTab({
    super.key,
    required this.onSubmitSuccess,
  });

  @override
  State<ActivitiesTab> createState() => _ActivitiesTabState();
}

class _ActivitiesTabState extends State<ActivitiesTab> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _peerController = TextEditingController();
  final TextEditingController _storyController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();

  DateTime? _selectedDate;
  String? _selectedAction;
  String? _selectedPeerId;

  List<Map<String, dynamic>> _members = const [];
  List<Map<String, dynamic>> _filteredMembers = const [];
  bool _showMemberSuggestions = false;
  bool _loadingMembers = true;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadMembersFromCache();
    _loadMembers();
    _peerController.addListener(_filterMembers);
  }

  @override
  void dispose() {
    _dateController.dispose();
    _peerController.removeListener(_filterMembers);
    _peerController.dispose();
    _storyController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  void _loadMembersFromCache() {
    _currentUserId = MembersCacheService.instance.currentUserId;
    final cached = MembersCacheService.instance.cachedMembers;
    if (cached.isNotEmpty) {
      _processMembers(cached);
    }
  }

  Future<void> _loadMembers() async {
    try {
      _currentUserId = await MembersCacheService.instance.getCurrentUserId();
      final members = await MembersCacheService.instance.getMembers();
      if (!mounted) return;
      _processMembers(members);
    } catch (_) {
      if (mounted) {
        setState(() => _loadingMembers = false);
      }
    }
  }

  void _processMembers(List<Map<String, dynamic>> rawMembers) {
    final validMembers = rawMembers.where((m) {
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

    setState(() {
      _members = validMembers;
      _filteredMembers = validMembers;
      _loadingMembers = false;
    });
  }

  void _filterMembers() {
    final query = _peerController.text.trim().toLowerCase();

    if (_selectedPeerId != null && query.isNotEmpty) {
      final selectedName = _members
          .firstWhere(
            (m) => (m['id']?.toString() ?? '') == _selectedPeerId,
            orElse: () => const <String, dynamic>{},
          )['display_name']
          ?.toString()
          .toLowerCase() ?? '';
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
            colorScheme: ColorScheme.light(
              primary: AppColor.buttonbackgroundcolor,
              onPrimary: Colors.white,
              onSurface: AppColor.textPrimary,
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

  String _safeMemberPhotoUrl(Map<String, dynamic> member) {
    String? url = member['profile_photo_url']?.toString();
    url = url?.trim();
    if (url != null && url.isNotEmpty) {
      if (url.startsWith('http://') || url.startsWith('https://')) return url;
      return '${ApiEndpoints.baseUrl}/files/$url';
    }

    final alt = member['profile_photo']?.toString().trim();
    if (alt != null && alt.isNotEmpty) {
      if (alt.startsWith('http://') || alt.startsWith('https://')) return alt;
      return '${ApiEndpoints.baseUrl}/files/$alt';
    }

    return '';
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

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedDate == null) {
      AppSnackBar.showError(context, 'please_select_date'.tr);
      return;
    }

    if (_selectedAction == null || _selectedAction!.trim().isEmpty) {
      AppSnackBar.showError(context, 'please_select_action'.tr);
      return;
    }

    if (_selectedPeerId == null || _selectedPeerId!.trim().isEmpty) {
      AppSnackBar.showError(context, 'please_select_impacted_peer'.tr);
      return;
    }

    final dateIso = _formatDateIso(_selectedDate!);
    context.read<MyImpactsBloc>().add(
          SubmitImpactEvent(
            dateIso: dateIso,
            action: _selectedAction!,
            impactedPeerId: _selectedPeerId!,
            storyToShare: _storyController.text,
            additionalRemarks: _remarksController.text,
          ),
        );
  }

  void _resetForm() {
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
    _formKey.currentState?.reset();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return BlocListener<MyImpactsBloc, MyImpactsState>(
      listenWhen: (prev, curr) =>
          prev.isSubmitting != curr.isSubmitting ||
          prev.submitSuccess != curr.submitSuccess ||
          prev.submitError != curr.submitError,
      listener: (context, state) {
        if (state.submitSuccess) {
          AppSnackBar.showSuccess(
            context,
            state.submitMessage ?? 'impact_submitted_successfully'.tr,
          );
          _resetForm();
          widget.onSubmitSuccess();
        } else if (state.submitError != null) {
          AppSnackBar.showError(context, state.submitError!);
        }
      },
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 700;
            final maxContentW = isWide ? 640.0 : constraints.maxWidth;
            final horizontal = isWide ? 24.0 : 16.0;
            final suggestionMaxHeight =
                (constraints.maxHeight * 0.35).clamp(120.0, 280.0);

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
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'impact_details'.tr,
                                style: AppTypography.title.bold.copyWith(
                                  color: AppColor.textHeading,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'capture_a_meaningful_impact_you_created'.tr,
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColor.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _dateController,
                                readOnly: true,
                                onTap: _selectDate,
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColor.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'date'.tr,
                                  hintText: 'select_date'.tr,
                                  prefixIcon: const Icon(
                                    Icons.calendar_today_rounded,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                validator: (_) => _selectedDate == null
                                    ? 'please_select_date'.tr
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _peerController,
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColor.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'impacted_peer'.tr,
                                  hintText: _loadingMembers
                                      ? 'loading_members'.tr
                                      : 'type_to_search_member'.tr,
                                  prefixIcon: const Icon(
                                    Icons.person_search_rounded,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                enabled: !_loadingMembers,
                                validator: (_) {
                                  if ((_selectedPeerId ?? '').isEmpty) {
                                    return 'please_select_impacted_peer'.tr;
                                  }
                                  return null;
                                },
                                onTap: () {
                                  if (_peerController.text.trim().isNotEmpty) {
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
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppColor.cardBorder,
                                    ),
                                  ),
                                  child: ListView.separated(
                                    shrinkWrap: true,
                                    itemCount: _filteredMembers.length,
                                    separatorBuilder: (_, index) => Divider(
                                      height: 1,
                                      color: AppColor.cardBorder,
                                    ),
                                    itemBuilder: (context, index) {
                                      final m = _filteredMembers[index];
                                      final id = m['id']?.toString() ?? '';
                                      final name = m['display_name']?.toString() ?? '';
                                      final photoUrl = _safeMemberPhotoUrl(m);
                                      final businessType = m['business_type']
                                          ?.toString()
                                          .trim();
                                      return ListTile(
                                        dense: true,
                                        leading: CircleAvatar(
                                          radius: 18,
                                          backgroundColor: Colors.grey.shade100,
                                          backgroundImage: photoUrl.isNotEmpty
                                              ? NetworkImage(photoUrl)
                                              : null,
                                          child: photoUrl.isEmpty
                                              ? Text(
                                                  _initialsFor(name),
                                                  style: AppTypography
                                                      .labelMedium
                                                      .copyWith(
                                                    color: AppColor.textSecondary,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                )
                                              : null,
                                        ),
                                        title: Text(
                                          name,
                                          style: AppTypography.bodyMedium.copyWith(
                                            color: AppColor.textPrimary,
                                          ),
                                        ),
                                        subtitle: (businessType != null &&
                                                businessType.isNotEmpty)
                                            ? Text(
                                                businessType,
                                                style: AppTypography.bodySmall
                                                    .copyWith(
                                                  color: AppColor.textSecondary,
                                                ),
                                              )
                                            : null,
                                        onTap: () {
                                          setState(() {
                                            _selectedPeerId = id;
                                            _peerController.text = name;
                                            _showMemberSuggestions = false;
                                          });
                                          FocusScope.of(context).unfocus();
                                        },
                                      );
                                    },
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              BlocBuilder<MyImpactsBloc, MyImpactsState>(
                                buildWhen: (prev, curr) =>
                                    prev.isLoadingActions !=
                                        curr.isLoadingActions ||
                                    prev.actions != curr.actions ||
                                    prev.actionsError != curr.actionsError,
                                builder: (context, state) {
                                  return DropdownButtonFormField<String>(
                                    initialValue: _selectedAction,
                                    isExpanded: true,
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: AppColor.textPrimary,
                                    ),
                                    items: state.actions
                                        .map(
                                          (a) => DropdownMenuItem<String>(
                                            value: a,
                                            child: Text(
                                              a,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.bodyMedium.copyWith(
                                                color: AppColor.textPrimary,
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: state.isLoadingActions
                                        ? null
                                        : (v) {
                                            setState(() {
                                              _selectedAction = v;
                                            });
                                          },
                                    decoration: InputDecoration(
                                      labelText: 'life_impact_action'.tr,
                                      hintText: state.isLoadingActions
                                          ? 'loading_actions'.tr
                                          : 'select_action'.tr,
                                      prefixIcon: const Icon(
                                        Icons.auto_awesome_outlined,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? 'please_select_action'.tr
                                            : null,
                                  );
                                },
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _storyController,
                                minLines: 3,
                                maxLines: 6,
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColor.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'story_to_share'.tr,
                                  prefixIcon: const Icon(
                                    Icons.notes_rounded,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _remarksController,
                                minLines: 2,
                                maxLines: 5,
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColor.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'additional_remarks'.tr,
                                  prefixIcon: const Icon(
                                    Icons.comment_rounded,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              BlocBuilder<MyImpactsBloc, MyImpactsState>(
                                buildWhen: (prev, curr) =>
                                    prev.isSubmitting != curr.isSubmitting,
                                builder: (context, state) {
                                  return ElevatedButton(
                                    onPressed:
                                        state.isSubmitting ? null : _submit,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          AppColor.buttonbackgroundcolor,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: state.isSubmitting
                                        ? const SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.5,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                Colors.white,
                                              ),
                                            ),
                                          )
                                        : Text(
                                            'submit_impact'.tr,
                                            style: AppTypography.bodyMedium.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                  );
                                },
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
    );
  }
}
