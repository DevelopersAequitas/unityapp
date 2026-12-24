import '../../features/group_meetings/data/datasources/group_meetings_remote_datasource.dart';
import '../../features/group_meetings/data/repositories_impl/group_meetings_repository_impl.dart';
import '../../features/group_meetings/domain/usecases/cancel_group_meeting_usecase.dart';
import '../../features/group_meetings/domain/usecases/complete_group_meeting_usecase.dart';
import '../../features/group_meetings/domain/usecases/confirm_group_meeting_usecase.dart';
import '../../features/group_meetings/domain/usecases/create_group_meeting_usecase.dart';
import '../../features/group_meetings/domain/usecases/get_group_meeting_config_usecase.dart';
import '../../features/group_meetings/domain/usecases/get_group_meeting_usecase.dart';
import '../../features/group_meetings/domain/usecases/get_group_meetings_usecase.dart';
import '../../features/group_meetings/domain/usecases/invite_group_meeting_guests_usecase.dart';
import '../../features/group_meetings/domain/usecases/leave_group_meeting_usecase.dart';
import '../../features/group_meetings/domain/usecases/remove_group_meeting_guest_usecase.dart';
import '../../features/group_meetings/domain/usecases/respond_group_meeting_usecase.dart';
import '../../features/group_meetings/domain/usecases/update_group_meeting_usecase.dart';
import '../../features/profile/domain/usecases/upload_file_usecase.dart';
import '../network/dio_client.dart';

/// Composition root of Group Meeting, kept apart from `AppDependencies`.
class GroupMeetingDependencies {
  final GetGroupMeetingConfigUseCase getConfig;
  final GetGroupMeetingsUseCase getList;
  final GetGroupMeetingUseCase get;
  final CreateGroupMeetingUseCase create;
  final UpdateGroupMeetingUseCase update;
  final RespondGroupMeetingUseCase respond;
  final InviteGroupMeetingGuestsUseCase invite;
  final RemoveGroupMeetingGuestUseCase removeGuest;
  final ConfirmGroupMeetingUseCase confirm;
  final LeaveGroupMeetingUseCase leave;
  final CancelGroupMeetingUseCase cancel;
  final CompleteGroupMeetingUseCase complete;

  const GroupMeetingDependencies._({
    required this.getConfig,
    required this.getList,
    required this.get,
    required this.create,
    required this.update,
    required this.respond,
    required this.invite,
    required this.removeGuest,
    required this.confirm,
    required this.leave,
    required this.cancel,
    required this.complete,
  });

  factory GroupMeetingDependencies.create(
    DioClient dioClient,
    UploadProfileMediaUseCase uploadFile,
  ) {
    final repository = GroupMeetingsRepositoryImpl(
      remote: GroupMeetingsRemoteDataSourceImpl(dioClient: dioClient),
      uploadFile: uploadFile.call,
    );
    return GroupMeetingDependencies._(
      getConfig: GetGroupMeetingConfigUseCase(repository),
      getList: GetGroupMeetingsUseCase(repository),
      get: GetGroupMeetingUseCase(repository),
      create: CreateGroupMeetingUseCase(repository),
      update: UpdateGroupMeetingUseCase(repository),
      respond: RespondGroupMeetingUseCase(repository),
      invite: InviteGroupMeetingGuestsUseCase(repository),
      removeGuest: RemoveGroupMeetingGuestUseCase(repository),
      confirm: ConfirmGroupMeetingUseCase(repository),
      leave: LeaveGroupMeetingUseCase(repository),
      cancel: CancelGroupMeetingUseCase(repository),
      complete: CompleteGroupMeetingUseCase(repository),
    );
  }
}
