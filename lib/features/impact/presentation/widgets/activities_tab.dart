import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/utils/label_extension.dart';
import 'package:unity/features/p2p_meetings/presentation/widgets/member_selection_bottom_sheet.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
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
  bool _loadingMembers = true;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadMembersFromCache();
    _loadMembers();
  }

  @override
  void dispose() {
    _dateController.dispose();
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
      _loadingMembers = false;
    });
  }

  void _showPeerSelectionSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => MemberSelectionBottomSheet(
        members: _members,
        initialQuery: '',
        onSelect: (selectedMember) {
          setState(() {
            _selectedPeerId = selectedMember['id']?.toString();
            _peerController.text =
                selectedMember['display_name']?.toString() ??
                selectedMember['name']?.toString() ??
                '';
          });
        },
      ),
    );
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

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedDate == null) {
      AppSnackBar.showError(
        context,
        'please_select_date'.trWithFallback('Please select a date'),
      );
      return;
    }

    if (_selectedAction == null || _selectedAction!.trim().isEmpty) {
      AppSnackBar.showError(
        context,
        'please_select_action'.trWithFallback('Please select an action'),
      );
      return;
    }

    if (_selectedPeerId == null || _selectedPeerId!.trim().isEmpty) {
      AppSnackBar.showError(
        context,
        'please_select_impacted_peer'
            .trWithFallback('Please select an impacted peer'),
      );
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
          final actionSubmitted = _selectedAction ?? 'Impact Action';
          final isHighImpact = actionSubmitted.toLowerCase().contains('deal') ||
              actionSubmitted.toLowerCase().contains('testimonial') ||
              actionSubmitted.toLowerCase().contains('joins peers global');
          final impactPoints = isHighImpact ? 5 : 1;

          try {
            context.read<ProfileBloc>().add(const LoadProfileEvent(isOwnProfile: true));
          } catch (_) {}

          AppSnackBar.showSuccess(
            context,
            state.submitMessage ??
                'impact_submitted_successfully'
                    .trWithFallback('Impact submitted successfully'),
          );

          CoinNotificationDialog.show(
            context,
            coinsEarned: isHighImpact ? 5000 : 1000,
            message: 'Life Impact Earned',
            activityName: actionSubmitted,
            impactEarned: impactPoints,
            transactionId: 'impact_${DateTime.now().millisecondsSinceEpoch}',
            isManual: true,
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
                                'impact_details'.trWithFallback('Impact Details'),
                                style: AppTypography.title.bold.copyWith(
                                  color: AppColor.textHeading,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'capture_a_meaningful_impact_you_created'.trWithFallback(
                                  'Capture a meaningful impact you created',
                                ),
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
                                  labelText: 'date'.trWithFallback('Date'),
                                  hintText: 'select_date'.trWithFallback('Select Date'),
                                  prefixIcon: const Icon(
                                    Icons.calendar_today_rounded,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                validator: (_) => _selectedDate == null
                                    ? 'please_select_date'.trWithFallback('Please select a date')
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _peerController,
                                readOnly: true,
                                onTap: _loadingMembers ? null : _showPeerSelectionSheet,
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColor.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'impacted_peer'.trWithFallback('Impacted Peer'),
                                  hintText: _loadingMembers
                                      ? 'loading_members'.trWithFallback('Loading members...')
                                      : 'tap_to_select_peer'.trWithFallback('Tap to select peer...'),
                                  prefixIcon: const Icon(
                                    Icons.person_search_rounded,
                                  ),
                                  suffixIcon: _selectedPeerId != null
                                      ? IconButton(
                                          icon: const Icon(Icons.close, color: Colors.grey),
                                          onPressed: () {
                                            setState(() {
                                              _selectedPeerId = null;
                                              _peerController.clear();
                                            });
                                          },
                                        )
                                      : const Icon(Icons.arrow_drop_down),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                validator: (_) {
                                  if ((_selectedPeerId ?? '').isEmpty) {
                                    return 'please_select_impacted_peer'.trWithFallback('Please select an impacted peer');
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              BlocBuilder<MyImpactsBloc, MyImpactsState>(
                                buildWhen: (prev, curr) =>
                                    prev.isLoadingActions !=
                                        curr.isLoadingActions ||
                                    prev.actions != curr.actions ||
                                    prev.actionsError != curr.actionsError,
                                builder: (context, state) {
                                  final actionsList = state.actions.isNotEmpty
                                      ? state.actions
                                      : const [
                                          'Closed a business deal through Peers Global',
                                          'Gave a qualified business referral',
                                          'Created a collaboration opportunity',
                                          'Connected two members for collaboration',
                                          'Received a testimonial or review from a peer',
                                          'Guided someone with a clear solution to their problem',
                                          'Helped someone gain clarity on a challenge',
                                          'Mentored a struggling entrepreneur',
                                          'Supported someone through an important decision',
                                          'Motivated someone through a difficult period',
                                          'Helped someone overcome fear or self-doubt',
                                          'Brought a quality visitor to a circle meeting',
                                          'Referred a new member who joins Peers Global',
                                          'Actively helped onboard a new member',
                                          'Actively contributed to circle growth',
                                          'Hosted or actively supported a meeting or event',
                                          'Helped someone get a vendor or service they needed',
                                          'Helped someone hire or get hired',
                                          'Helped someone access funding',
                                          'Helped someone scale faster through your introduction',
                                          'Supported a social or community initiative',
                                          'Helped create a job or business opportunity',
                                        ];

                                  return DropdownButtonFormField<String>(
                                    initialValue: _selectedAction,
                                    isExpanded: true,
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: AppColor.textPrimary,
                                    ),
                                    items: actionsList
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
                                      labelText: 'life_impact_action'.trWithFallback('Life Impact Action'),
                                      hintText: state.isLoadingActions
                                          ? 'loading_actions'.trWithFallback('Loading actions...')
                                          : 'select_action'.trWithFallback('Select Action'),
                                      prefixIcon: const Icon(
                                        Icons.auto_awesome_outlined,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? 'please_select_action'.trWithFallback('Please select an action')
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
                                  labelText: 'story_to_share'.trWithFallback('Story to Share (Optional)'),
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
                                  labelText: 'additional_remarks'.trWithFallback('Additional Remarks (Optional)'),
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
                                            'submit_impact'.trWithFallback('Submit Impact'),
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
