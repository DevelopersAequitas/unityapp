import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/group_meeting_dependencies.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../../domain/entities/group_meeting_params.dart';

class TableState extends Equatable {
  final GroupMeetingEntity? table;
  final bool isBusy;

  /// Why the table could not be opened.
  final String? loadError;

  /// The result of the last action, shown once.
  final String? notice;
  final bool noticeIsError;

  const TableState({
    this.table,
    this.isBusy = false,
    this.loadError,
    this.notice,
    this.noticeIsError = false,
  });

  @override
  List<Object?> get props => [table, isBusy, loadError, notice, noticeIsError];
}

/// One table page: everything the host and the guests can do there.
class TableCubit extends Cubit<TableState> {
  final GroupMeetingDependencies _meetings;
  final String tableId;

  TableCubit({
    required GroupMeetingDependencies meetings,
    required this.tableId,
  }) : _meetings = meetings,
       super(const TableState());

  Future<void> load() async {
    if (state.isBusy) return;
    final current = state.table;
    emit(TableState(table: current, isBusy: true));
    try {
      final table = await _meetings.get(tableId);
      if (!isClosed) emit(TableState(table: table));
    } catch (e, st) {
      if (isClosed) return;
      final message = _message(e, st);
      emit(
        current == null
            ? TableState(loadError: message)
            : TableState(table: current, notice: message, noticeIsError: true),
      );
    }
  }

  /// The admin's limits for the edit sheets. The server checks them again, so
  /// the defaults are good enough when they cannot be loaded.
  Future<GroupMeetingConfig> config() async {
    try {
      return await _meetings.getConfig();
    } catch (_) {
      return const GroupMeetingConfig();
    }
  }

  Future<void> reply(GroupMeetingReply reply) => _run(
    (table) => _meetings.respond(table.id, reply),
    reply.accept
        ? "You're in. We'll let you know when the host confirms."
        : 'Thanks for letting the host know.',
  );

  Future<void> leave() =>
      _run((table) => _meetings.leave(table.id), 'You left the table.');

  Future<void> confirm(String timeId) => _run(
    (table) => _meetings.confirm(table, timeId),
    "It's confirmed. See you at the table.",
  );

  Future<void> invite(List<String> peerIds) =>
      _run((table) => _meetings.invite(table, peerIds), 'Invitations sent.');

  Future<void> removeGuest(String peerId) =>
      _run((table) => _meetings.removeGuest(table, peerId), 'Guest removed.');

  Future<void> change(GroupMeetingChanges changes) => _run(
    (table) => _meetings.update(table, changes),
    'Table updated. Your guests will be told.',
  );

  Future<void> cancel() =>
      _run((table) => _meetings.cancel(table), 'Table cancelled.');

  Future<void> complete(GroupMeetingOutcome outcome) => _run(
    (table) => _meetings.complete(table, outcome),
    'Glad you met. Your table is saved.',
  );

  Future<void> _run(
    Future<GroupMeetingEntity> Function(GroupMeetingEntity table) action,
    String done,
  ) async {
    final table = state.table;
    if (table == null || state.isBusy) return;
    emit(TableState(table: table, isBusy: true));
    try {
      final updated = await action(table);
      if (!isClosed) emit(TableState(table: updated, notice: done));
    } catch (e, st) {
      // Someone else changed the table first: show how it looks now.
      final latest = _isConflict(e) ? await _latest() : null;
      if (isClosed) return;
      emit(
        TableState(
          table: latest ?? table,
          notice: _message(e, st),
          noticeIsError: true,
        ),
      );
    }
  }

  Future<GroupMeetingEntity?> _latest() async {
    try {
      return await _meetings.get(tableId);
    } catch (_) {
      return null;
    }
  }

  static bool _isConflict(Object error) => _status(error) == 409;

  static int? _status(Object error) {
    final source = error is DioException ? error.error ?? error : error;
    if (source is ApiException) return source.statusCode;
    return error is DioException ? error.response?.statusCode : null;
  }

  static String _message(Object error, StackTrace stackTrace) =>
      AppErrorHandler.getDisplayMessage(error, stackTrace);
}
