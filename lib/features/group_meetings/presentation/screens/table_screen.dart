import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../../domain/entities/group_meeting_params.dart';
import '../bloc/table_cubit.dart';
import '../utils/group_meeting_actions.dart';
import '../utils/group_meeting_format.dart';
import '../widgets/host_sheets.dart';
import '../widgets/reply_sheet.dart';
import '../widgets/table_place_view.dart';
import '../widgets/table_surfaces.dart';

/// One table, for its host and its guests. Messages, notifications and links
/// all open this page.
class TableScreen extends StatelessWidget {
  final String tableId;

  const TableScreen({super.key, required this.tableId});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => TableCubit(
      meetings: context.read<AppDependencies>().groupMeeting,
      tableId: tableId,
    )..load(),
    child: BlocConsumer<TableCubit, TableState>(
      listenWhen: (before, now) => now.notice != null && before != now,
      listener: (context, state) => state.noticeIsError
          ? AppSnackBar.showError(context, state.notice)
          : AppSnackBar.showSuccess(context, state.notice!),
      builder: (context, state) {
        final table = state.table;
        return Scaffold(
          backgroundColor: PlannerPalette.of(context).background,
          appBar: AppCommonBar(
            title: 'Group Meeting',
            showBack: true,
            onBackTap: () => Navigator.maybePop(context),
          ),
          bottomNavigationBar: table == null
              ? null
              : _TableActions(table: table, isBusy: state.isBusy),
          body: SafeArea(
            top: false,
            child: table != null
                ? _TableBody(table: table)
                : state.loadError != null
                ? AppErrorView(
                    message: state.loadError,
                    onRetry: context.read<TableCubit>().load,
                  )
                : const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
          ),
        );
      },
    ),
  );
}

class _TableBody extends StatelessWidget {
  final GroupMeetingEntity table;

  const _TableBody({required this.table});

  Future<void> _changePlace(BuildContext context) async {
    final cubit = context.read<TableCubit>();
    final place = await GroupMeetingActions.pickPlace(
      context,
      current: table.place,
    );
    if (place != null) cubit.change(GroupMeetingChanges(place: place));
  }

  Future<void> _changeTimes(BuildContext context) async {
    final cubit = context.read<TableCubit>();
    final config = await cubit.config();
    if (!context.mounted) return;
    final times = await EditTimesSheet.show(context, table, config);
    if (times != null) cubit.change(GroupMeetingChanges(times: times));
  }

  Future<void> _changeBilling(BuildContext context) async {
    final cubit = context.read<TableCubit>();
    final config = await cubit.config();
    if (!context.mounted) return;
    final changes = await EditBillingSheet.show(context, table, config);
    if (changes != null) cubit.change(changes);
  }

  Future<void> _invite(BuildContext context) async {
    final cubit = context.read<TableCubit>();
    final peers = await GroupMeetingActions.pickPeers(
      context,
      limit: table.openSeats,
      excludedIds: {
        for (final guest in table.guests)
          if (guest.status.holdsSeat) guest.peer.id,
      },
    );
    if (peers != null && peers.isNotEmpty) {
      cubit.invite(peers.map((p) => p.id).toList());
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final (status, color) = GroupMeetingFormat.status(table.status);
    final canEdit = table.isHost && table.isChangeable;
    final value = AppTypography.bodyLarge.copyWith(
      color: p.textPrimary,
      fontWeight: FontWeight.w500,
    );
    final hint = AppTypography.bodySmall.copyWith(color: p.textSecondary);
    return RefreshIndicator(
      onRefresh: context.read<TableCubit>().load,
      child: ResponsiveContainer(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    table.title,
                    style: AppTypography.titleLarge.copyWith(
                      color: p.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TablePill(label: status, color: color),
              ],
            ),
            if (table.note != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  table.note!,
                  style: AppTypography.bodyMedium.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              ),
            const SizedBox(height: 14),
            if (_closedText() case final closed?)
              TableSection(child: Text(closed, style: hint)),
            TableSection(
              title: 'When',
              actionLabel: canEdit ? 'Change' : null,
              onAction: () => _changeTimes(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (table.confirmedStartsAt != null)
                    Text(
                      GroupMeetingFormat.dateTime(table.confirmedStartsAt!),
                      style: value,
                    )
                  else
                    for (final time in table.times)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              GroupMeetingFormat.dateTime(time.startsAt),
                              style: value,
                            ),
                            if (table.accepted.isNotEmpty)
                              Text(
                                '${time.availableUserIds.length} of ${table.accepted.length} guests can come',
                                style: hint,
                              ),
                          ],
                        ),
                      ),
                  if (table.status == GroupMeetingStatus.confirmed &&
                      !table.hasStarted)
                    TextButton.icon(
                      onPressed: () =>
                          GroupMeetingActions.addToCalendar(context, table),
                      icon: const Icon(
                        Icons.event_available_outlined,
                        size: 18,
                      ),
                      label: const Text('Add to calendar'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColor.primaryPink,
                        padding: EdgeInsets.zero,
                      ),
                    ),
                ],
              ),
            ),
            TableSection(
              title: 'Where',
              actionLabel: canEdit
                  ? (table.place == null ? 'Pick on map' : 'Change')
                  : null,
              onAction: () => _changePlace(context),
              child: table.place == null
                  ? Text(
                      table.isHost
                          ? 'Pick a place before you confirm.'
                          : 'The host has not chosen a place yet.',
                      style: hint,
                    )
                  : TablePlaceView(place: table.place!),
            ),
            TableSection(
              title: 'Who pays',
              actionLabel: canEdit ? 'Change' : null,
              onAction: () => _changeBilling(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(GroupMeetingFormat.whoPays(table), style: value),
                  if (table.billing == GroupMeetingBilling.split)
                    Text(
                      'Everyone pays an equal share at the venue.',
                      style: hint,
                    ),
                ],
              ),
            ),
            TableSection(
              title: 'At the table',
              actionLabel: canEdit && table.openSeats > 0
                  ? 'Invite Peers (${table.openSeats} open)'
                  : null,
              onAction: () => _invite(context),
              child: Column(
                children: [
                  TablePeerRow(
                    peer: table.host,
                    trailing: const TablePill(
                      label: 'Host',
                      color: AppColor.primaryBlue,
                    ),
                  ),
                  for (final guest in table.guests)
                    _GuestRow(table: table, guest: guest, canRemove: canEdit),
                ],
              ),
            ),
            if (table.outcomeNote != null || table.outcomePhotoUrl != null)
              TableSection(
                title: 'How it went',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (table.outcomeNote != null)
                      Text(
                        table.outcomeNote!,
                        style: AppTypography.bodyMedium.copyWith(
                          color: p.textPrimary,
                        ),
                      ),
                    if (table.outcomePhotoUrl != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: CachedNetworkImage(
                            imageUrl: table.outcomePhotoUrl!,
                            errorWidget: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Why there is nothing left to do here.
  String? _closedText() => switch (table.status) {
    GroupMeetingStatus.cancelled => 'This table was cancelled by the host.',
    GroupMeetingStatus.expired =>
      'The offered times passed before this table was confirmed.',
    _ when table.myStatus == GroupMeetingGuestStatus.closed =>
      'The table was confirmed before you replied, so this invitation is closed.',
    _ when table.myStatus == GroupMeetingGuestStatus.left =>
      'You left this table.',
    _
        when table.myStatus == GroupMeetingGuestStatus.declined &&
            table.openSeats == 0 =>
      'You declined, and this table is now full.',
    _ => null,
  };
}

class _GuestRow extends StatelessWidget {
  final GroupMeetingEntity table;
  final GroupMeetingGuestEntity guest;
  final bool canRemove;

  const _GuestRow({
    required this.table,
    required this.guest,
    required this.canRemove,
  });

  String? get _note {
    final sponsor = switch (guest.sponsorStatus) {
      GroupMeetingSponsorStatus.none => null,
      GroupMeetingSponsorStatus.asked => 'Asked to sponsor',
      GroupMeetingSponsorStatus.agreed => 'Sponsor',
      GroupMeetingSponsorStatus.refused => "Won't sponsor",
    };
    final reply = guest.replyNote == null ? null : '"${guest.replyNote}"';
    final parts = [sponsor, reply].nonNulls;
    return parts.isEmpty ? null : parts.join(' · ');
  }

  Future<void> _remove(BuildContext context) async {
    final cubit = context.read<TableCubit>();
    final confirmed = await confirmTableStep(
      context,
      title: 'Remove ${guest.peer.name}?',
      message: 'They lose their seat and can no longer see this table.',
      action: 'Remove',
    );
    if (confirmed) cubit.removeGuest(guest.peer.id);
  }

  @override
  Widget build(BuildContext context) {
    final (
      label,
      color,
    ) = table.status == GroupMeetingStatus.completed && guest.attended != null
        ? (guest.attended!
              ? ('Came', AppColor.success)
              : ('Missed', AppColor.warning))
        : GroupMeetingFormat.guestStatus(guest.status);
    return TablePeerRow(
      peer: guest.peer,
      note: _note,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TablePill(label: label, color: color),
          if (canRemove && guest.status.holdsSeat)
            IconButton(
              tooltip: 'Remove ${guest.peer.name}',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.close_rounded,
                size: 18,
                color: PlannerPalette.of(context).textSecondary,
              ),
              onPressed: () => _remove(context),
            ),
        ],
      ),
    );
  }
}

/// The buttons at the bottom, for this viewer and this moment.
class _TableActions extends StatelessWidget {
  final GroupMeetingEntity table;
  final bool isBusy;

  const _TableActions({required this.table, required this.isBusy});

  Future<void> _reply(BuildContext context, {required bool accept}) async {
    final cubit = context.read<TableCubit>();
    final reply = await ReplySheet.show(context, table: table, accept: accept);
    if (reply != null) cubit.reply(reply);
  }

  Future<void> _confirm(BuildContext context) async {
    final cubit = context.read<TableCubit>();
    final timeId = await ConfirmTableSheet.show(context, table);
    if (timeId != null) cubit.confirm(timeId);
  }

  Future<void> _complete(BuildContext context) async {
    final cubit = context.read<TableCubit>();
    final outcome = await CompleteTableSheet.show(context, table);
    if (outcome != null) cubit.complete(outcome);
  }

  Future<void> _cancel(BuildContext context) async {
    final cubit = context.read<TableCubit>();
    final confirmed = await confirmTableStep(
      context,
      title: 'Cancel this table?',
      message: 'Your guests will be told. This cannot be undone.',
      action: 'Cancel table',
    );
    if (confirmed) cubit.cancel();
  }

  Future<void> _leave(BuildContext context) async {
    final cubit = context.read<TableCubit>();
    final confirmed = await confirmTableStep(
      context,
      title: 'Leave this table?',
      message: 'The host will be told and can offer your seat to someone else.',
      action: 'Leave table',
    );
    if (confirmed) cubit.leave();
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final canConfirm =
        table.isHost &&
        table.status == GroupMeetingStatus.open &&
        table.upcomingTimes.isNotEmpty;
    final hasAccepted = table.myStatus == GroupMeetingGuestStatus.accepted;
    final buttons = <Widget>[
      if (canConfirm) ...[
        if (table.blockers.isNotEmpty)
          Text(
            'Before you confirm: ${table.blockers.map(GroupMeetingFormat.blocker).join(', ')}.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
        PrimaryPillButton(
          label: 'Confirm table',
          showArrow: false,
          isLoading: isBusy,
          onPressed: table.blockers.isEmpty ? () => _confirm(context) : null,
        ),
      ],
      if (table.canComplete)
        PrimaryPillButton(
          label: 'Mark as met',
          showArrow: false,
          isLoading: isBusy,
          onPressed: () => _complete(context),
        ),
      if (table.canReply)
        PrimaryPillButton(
          label: hasAccepted ? 'Change my reply' : 'Accept seat',
          showArrow: false,
          isLoading: isBusy,
          isOutlined: hasAccepted,
          onPressed: () => _reply(context, accept: true),
        ),
      if (table.canReply && table.myStatus == GroupMeetingGuestStatus.pending)
        PrimaryPillButton(
          label: 'Decline',
          showArrow: false,
          isOutlined: true,
          onPressed: isBusy ? null : () => _reply(context, accept: false),
        ),
      if (table.canLeave)
        TextButton(
          onPressed: isBusy ? null : () => _leave(context),
          style: TextButton.styleFrom(foregroundColor: p.danger),
          child: const Text('Leave table'),
        ),
      if (table.isHost && table.status.isActive)
        TextButton(
          onPressed: isBusy ? null : () => _cancel(context),
          style: TextButton.styleFrom(foregroundColor: p.danger),
          child: const Text('Cancel table'),
        ),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();
    return Material(
      color: p.surface,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, button) in buttons.indexed) ...[
              if (index > 0) const SizedBox(height: 8),
              button,
            ],
          ],
        ),
      ),
    );
  }
}
