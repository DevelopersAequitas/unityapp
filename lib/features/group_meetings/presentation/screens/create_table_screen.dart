import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/offline_prompt_dialog.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../../domain/entities/group_meeting_params.dart';
import '../bloc/create_table_cubit.dart';
import '../utils/group_meeting_actions.dart';
import '../utils/group_meeting_format.dart';
import '../widgets/table_form_fields.dart';
import '../widgets/table_surfaces.dart';

class CreateTableScreen extends StatelessWidget {
  const CreateTableScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => CreateTableCubit(
      createMeeting: context.read<AppDependencies>().groupMeeting.create,
      getConfig: context.read<AppDependencies>().groupMeeting.getConfig,
    )..loadConfig(),
    child: const _CreateTableView(),
  );
}

class _CreateTableView extends StatelessWidget {
  const _CreateTableView();

  Future<void> _pickPeers(
    BuildContext context,
    GroupMeetingDraft draft,
    GroupMeetingConfig config,
  ) async {
    if (!config.allowsSeats(draft.guestSeats)) {
      AppSnackBar.showInfo(context, config.seatsMessage);
      return;
    }
    final cubit = context.read<CreateTableCubit>();
    final guests = await GroupMeetingActions.pickPeers(
      context,
      selected: draft.guests,
      limit: draft.guestSeats,
    );
    if (guests != null) cubit.guestsChanged(guests);
  }

  Future<void> _pickPlace(BuildContext context, GroupMeetingDraft draft) async {
    final cubit = context.read<CreateTableCubit>();
    final place = await GroupMeetingActions.pickPlace(
      context,
      current: draft.place,
    );
    if (place != null) cubit.placeChanged(place);
  }

  Future<void> _review(
    BuildContext context,
    GroupMeetingDraft draft,
    GroupMeetingConfig config,
  ) async {
    final problem = draft.problem(config);
    if (problem != null) {
      AppSnackBar.showInfo(context, problem);
      return;
    }
    if (!OfflineGuard.check(context, actionName: 'create a table')) return;
    FocusScope.of(context).unfocus();
    final cubit = context.read<CreateTableCubit>();
    final send = await TableSheet.show<bool>(
      context,
      _ReviewSheet(draft: draft),
    );
    if (send == true) cubit.send();
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final cubit = context.read<CreateTableCubit>();
    return BlocConsumer<CreateTableCubit, CreateTableState>(
      listener: (context, state) {
        final created = state.created;
        if (created != null) {
          AppSnackBar.showSuccess(
            context,
            "Your table is set. We'll tell you when Peers reply.",
          );
          Navigator.pushReplacementNamed(
            context,
            AppRoutes.groupMeetingTable,
            arguments: created.id,
          );
        } else if (state.error != null) {
          AppSnackBar.showError(context, state.error);
        }
      },
      builder: (context, state) {
        final config = state.config;
        if (config == null || !config.canCreate) {
          return _Unavailable(state: state, onRetry: cubit.loadConfig);
        }
        final draft = state.draft;
        final text = AppTypography.bodyMedium.copyWith(color: p.textPrimary);
        return Scaffold(
          backgroundColor: p.background,
          appBar: AppCommonBar(
            title: 'Create a Table',
            showBack: true,
            onBackTap: () => Navigator.maybePop(context),
          ),
          bottomNavigationBar: SafeArea(
            minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: PrimaryPillButton(
              label: 'Review and invite',
              showArrow: false,
              isLoading: state.isSending,
              onPressed: () => _review(context, draft, config),
            ),
          ),
          body: AbsorbPointer(
            absorbing: state.isSending,
            child: ResponsiveContainer(
              child: ListView(
                padding: const EdgeInsets.all(16),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  TableSection(
                    title: 'Table title',
                    child: Column(
                      children: [
                        TextFormField(
                          initialValue: draft.title,
                          maxLength: 120,
                          style: text,
                          textCapitalization: TextCapitalization.sentences,
                          onChanged: cubit.titleChanged,
                          decoration: tableInputDecoration(
                            context,
                            'For example, Founders lunch',
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          initialValue: draft.note,
                          maxLength: 1000,
                          minLines: 1,
                          maxLines: 4,
                          style: text,
                          textCapitalization: TextCapitalization.sentences,
                          onChanged: cubit.noteChanged,
                          decoration: tableInputDecoration(
                            context,
                            'What is it about? (optional)',
                          ),
                        ),
                      ],
                    ),
                  ),
                  TableSection(
                    title: 'How many guests?',
                    child: TableSeatsField(
                      seats: draft.guestSeats,
                      config: config,
                      onChanged: cubit.seatsChanged,
                    ),
                  ),
                  TableSection(
                    title:
                        'Peers (${draft.guests.length} of ${draft.guestSeats})',
                    actionLabel: draft.guests.isEmpty ? null : 'Change',
                    onAction: () => _pickPeers(context, draft, config),
                    child: draft.guests.isEmpty
                        ? _AddButton(
                            icon: Icons.person_add_alt_1_outlined,
                            label: 'Select Peers',
                            onTap: () => _pickPeers(context, draft, config),
                          )
                        : Column(
                            children: [
                              for (final guest in draft.guests)
                                TablePeerRow(peer: guest),
                            ],
                          ),
                  ),
                  TableSection(
                    title: 'Who pays',
                    child: TableBillingField(
                      billing: draft.billing,
                      sponsorIds: draft.sponsorIds,
                      guests: draft.guests,
                      options: config.billingModes,
                      onChanged: cubit.billingChanged,
                    ),
                  ),
                  TableSection(
                    title: 'Date and time',
                    child: TableTimesField(
                      times: draft.times,
                      config: config,
                      onChanged: cubit.timesChanged,
                    ),
                  ),
                  TableSection(
                    title: 'Place',
                    actionLabel: draft.place == null ? null : 'Change',
                    onAction: () => _pickPlace(context, draft),
                    child: draft.place == null
                        ? _AddButton(
                            icon: Icons.map_outlined,
                            label: 'Pick place on map',
                            hint: 'You can also choose it later.',
                            onTap: () => _pickPlace(context, draft),
                          )
                        : Text(draft.place!.name, style: text),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Loading the settings, failing to, or not being allowed to create a table.
class _Unavailable extends StatelessWidget {
  final CreateTableState state;
  final VoidCallback onRetry;

  const _Unavailable({required this.state, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppCommonBar(
        title: 'Create a Table',
        showBack: true,
        onBackTap: () => Navigator.maybePop(context),
      ),
      body: Center(
        child: state.configError != null
            ? AppErrorView(message: state.configError, onRetry: onRetry)
            : state.config == null
            ? const CircularProgressIndicator(strokeWidth: 2)
            : Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  state.config!.createMessage ??
                      'You cannot create a table right now.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? hint;
  final VoidCallback onTap;

  const _AddButton({
    required this.icon,
    required this.label,
    this.hint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: TextButton.styleFrom(
          foregroundColor: AppColor.primaryPink,
          padding: EdgeInsets.zero,
        ),
      ),
      if (hint != null)
        Text(
          hint!,
          style: AppTypography.bodySmall.copyWith(
            color: PlannerPalette.of(context).textSecondary,
          ),
        ),
    ],
  );
}

class _ReviewSheet extends StatelessWidget {
  final GroupMeetingDraft draft;

  const _ReviewSheet({required this.draft});

  @override
  Widget build(BuildContext context) {
    final sponsors = draft.guests
        .where((g) => draft.sponsorIds.contains(g.id))
        .map((g) => g.name)
        .join(', ');
    return TableSheet(
      title: draft.title.trim(),
      children: [
        _row(context, 'Guests', draft.guests.map((g) => g.name).join(', ')),
        _row(
          context,
          'Who pays',
          draft.billing == GroupMeetingBilling.members
              ? '$sponsors, if they agree'
              : GroupMeetingFormat.billing(draft.billing),
        ),
        _row(
          context,
          'When',
          draft.times.map(GroupMeetingFormat.dateTime).join('\n'),
        ),
        _row(context, 'Where', draft.place?.name ?? 'To be decided'),
        const SizedBox(height: 12),
        PrimaryPillButton(
          label: 'Send invitations',
          showArrow: false,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    final p = PlannerPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(color: p.textPrimary),
          ),
        ],
      ),
    );
  }
}
