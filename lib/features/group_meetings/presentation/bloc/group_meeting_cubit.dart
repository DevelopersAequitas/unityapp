import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/group_meeting_dependencies.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../../domain/entities/group_meeting_params.dart';

class GroupMeetingState extends Equatable {
  final GroupMeetingEntity? meeting;
  final bool isBusy;

  /// Why the meeting could not be opened.
  final String? loadError;

  /// The result of the last action, shown once.
  final String? notice;
  final bool noticeIsError;

  const GroupMeetingState({
    this.meeting,
    this.isBusy = false,
    this.loadError,
    this.notice,
    this.noticeIsError = false,
  });

  @override
  List<Object?> get props => [
    meeting,
    isBusy,
    loadError,
    notice,
    noticeIsError,
  ];
}

/// One meeting page: everything the host and the guests can do there.
class GroupMeetingCubit extends Cubit<GroupMeetingState> {
  final GroupMeetingDependencies _meetings;
  final String meetingId;

  GroupMeetingCubit({
    required GroupMeetingDependencies meetings,
    required this.meetingId,
  }) : _meetings = meetings,
       super(const GroupMeetingState());

  Future<void> load() async {
    if (state.isBusy) return;
    final current = state.meeting;
    emit(GroupMeetingState(meeting: current, isBusy: true));
    try {
      final meeting = await _meetings.get(meetingId);
      if (!isClosed) emit(GroupMeetingState(meeting: meeting));
    } catch (e, st) {
      if (isClosed) return;
      final message = _message(e, st);
      emit(
        current == null
            ? GroupMeetingState(loadError: message)
            : GroupMeetingState(
                meeting: current,
                notice: message,
                noticeIsError: true,
              ),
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
    (meeting) => _meetings.respond(meeting.id, reply),
    reply.accept
        ? "You're in. We'll let you know when the host confirms."
        : 'Thanks for letting the host know.',
  );

  Future<void> leave() => _run(
    (meeting) => _meetings.leave(meeting.id),
    'You left the group meeting.',
  );

  Future<void> confirm(String timeId) => _run(
    (meeting) => _meetings.confirm(meeting, timeId),
    "It's confirmed. See you at the group meeting.",
  );

  Future<void> invite(List<String> peerIds) => _run(
    (meeting) => _meetings.invite(meeting, peerIds),
    'Invitations sent.',
  );

  Future<void> removeGuest(String peerId) => _run(
    (meeting) => _meetings.removeGuest(meeting, peerId),
    'Guest removed.',
  );

  Future<void> change(GroupMeetingChanges changes) => _run(
    (meeting) => _meetings.update(meeting, changes),
    'Group meeting updated. Your guests will be told.',
  );

  Future<void> cancel() =>
      _run((meeting) => _meetings.cancel(meeting), 'Group meeting cancelled.');

  Future<void> complete(GroupMeetingOutcome outcome) => _run(
    (meeting) => _meetings.complete(meeting, outcome),
    'Glad you met. Your group meeting is saved.',
  );

  Future<void> _run(
    Future<GroupMeetingEntity> Function(GroupMeetingEntity meeting) action,
    String done,
  ) async {
    final meeting = state.meeting;
    if (meeting == null || state.isBusy) return;
    emit(GroupMeetingState(meeting: meeting, isBusy: true));
    try {
      final updated = await action(meeting);
      if (!isClosed) emit(GroupMeetingState(meeting: updated, notice: done));
    } catch (e, st) {
      // Someone else changed the meeting first: show how it looks now.
      final latest = _isConflict(e) ? await _latest() : null;
      if (isClosed) return;
      emit(
        GroupMeetingState(
          meeting: latest ?? meeting,
          notice: _message(e, st),
          noticeIsError: true,
        ),
      );
    }
  }

  Future<GroupMeetingEntity?> _latest() async {
    try {
      return await _meetings.get(meetingId);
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
