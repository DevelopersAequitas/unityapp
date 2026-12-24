import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/group_meeting_dependencies.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../../domain/entities/group_meeting_params.dart';

class HomeGroupMeetingState extends Equatable {
  /// An invitation to answer, or else the next group meeting.
  final GroupMeetingEntity? meeting;
  final bool canCreate;
  final bool isLoading;
  final bool isBusy;

  const HomeGroupMeetingState({
    this.meeting,
    this.canCreate = false,
    this.isLoading = true,
    this.isBusy = false,
  });

  /// Nothing to show and nothing to do, or the server does not know the
  /// feature yet.
  bool get isHidden => !isLoading && meeting == null && !canCreate;

  @override
  List<Object?> get props => [meeting, canCreate, isLoading, isBusy];
}

/// The Group Meeting card on Home.
class HomeGroupMeetingCubit extends Cubit<HomeGroupMeetingState> {
  final GroupMeetingDependencies meetings;

  /// Raised by every load, so an older answer is dropped.
  int _load = 0;

  HomeGroupMeetingCubit(this.meetings) : super(const HomeGroupMeetingState());

  Future<void> load() async {
    final load = ++_load;
    final (invitations, upcoming, canCreate) = await (
      _list(GroupMeetingTab.invitations),
      _list(GroupMeetingTab.upcoming),
      _canCreate(),
    ).wait;
    if (isClosed || load != _load) return;
    // Offline: keep what is already on screen.
    final failed = invitations == null && upcoming == null && canCreate == null;
    emit(
      HomeGroupMeetingState(
        meeting: failed
            ? state.meeting
            : invitations?.where((m) => m.canReply).firstOrNull ??
                  upcoming?.where((m) => m.isChangeable).firstOrNull,
        canCreate: canCreate ?? state.canCreate,
        isLoading: false,
        isBusy: state.isBusy,
      ),
    );
  }

  Future<List<GroupMeetingEntity>?> _list(GroupMeetingTab tab) async {
    try {
      return (await meetings.getList(tab)).items;
    } catch (_) {
      return null;
    }
  }

  Future<bool?> _canCreate() async {
    try {
      return (await meetings.getConfig()).canCreate;
    } catch (_) {
      return null;
    }
  }

  /// The invitation as it is now, before the guest answers it.
  Future<(GroupMeetingEntity?, String?)> latest(String id) =>
      _run(() => meetings.get(id));

  Future<(GroupMeetingEntity?, String?)> reply(
    String id,
    GroupMeetingReply reply,
  ) => _run(() => meetings.respond(id, reply));

  /// The meeting, or the message to show when it failed.
  Future<(GroupMeetingEntity?, String?)> _run(
    Future<GroupMeetingEntity> Function() action,
  ) async {
    if (state.isBusy) return (null, null);
    _setBusy(true);
    try {
      return (await action(), null);
    } catch (e, st) {
      return (null, AppErrorHandler.getDisplayMessage(e, st));
    } finally {
      if (!isClosed) _setBusy(false);
    }
  }

  void _setBusy(bool isBusy) => emit(
    HomeGroupMeetingState(
      meeting: state.meeting,
      canCreate: state.canCreate,
      isLoading: state.isLoading,
      isBusy: isBusy,
    ),
  );
}
