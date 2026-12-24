import 'dart:io';
import '../../domain/entities/group_meeting_entity.dart';
import '../../domain/entities/group_meeting_params.dart';
import '../../domain/repositories/group_meetings_repository.dart';
import '../datasources/group_meetings_remote_datasource.dart';
import '../models/group_meeting_model.dart';

class GroupMeetingsRepositoryImpl implements GroupMeetingsRepository {
  final GroupMeetingsRemoteDataSource remote;

  /// Uploads a photo and returns its file ID.
  final Future<String> Function(File file) uploadFile;

  const GroupMeetingsRepositoryImpl({
    required this.remote,
    required this.uploadFile,
  });

  @override
  Future<GroupMeetingConfig> config() async =>
      GroupMeetingModel.config(await remote.config());

  @override
  Future<GroupMeetingPage> list(GroupMeetingTab tab, {int page = 1}) async =>
      GroupMeetingModel.page(await remote.list(tab.name, page));

  @override
  Future<GroupMeetingEntity> get(String id) async =>
      GroupMeetingModel.one(await remote.get(id));

  @override
  Future<GroupMeetingEntity> create(
    GroupMeetingDraft draft, {
    required String requestKey,
  }) async => GroupMeetingModel.one(
    await remote.create(GroupMeetingModel.draftBody(draft), requestKey),
  );

  @override
  Future<GroupMeetingEntity> update(
    GroupMeetingEntity meeting,
    GroupMeetingChanges changes,
  ) async => GroupMeetingModel.one(
    await remote.update(
      meeting.id,
      GroupMeetingModel.changesBody(changes, meeting.version),
    ),
  );

  @override
  Future<GroupMeetingEntity> respond(String id, GroupMeetingReply reply) =>
      _act(id, 'respond', GroupMeetingModel.replyBody(reply));

  @override
  Future<GroupMeetingEntity> invite(
    GroupMeetingEntity meeting,
    List<String> peerIds,
  ) => _act(meeting.id, 'guests', {
    'version': meeting.version,
    'guest_ids': peerIds,
  });

  @override
  Future<GroupMeetingEntity> removeGuest(
    GroupMeetingEntity meeting,
    String peerId,
  ) async => GroupMeetingModel.one(
    await remote.removeGuest(meeting.id, peerId, meeting.version),
  );

  @override
  Future<GroupMeetingEntity> confirm(
    GroupMeetingEntity meeting,
    String timeId,
  ) => _act(meeting.id, 'confirm', {
    'version': meeting.version,
    'time_id': timeId,
  });

  @override
  Future<GroupMeetingEntity> leave(String id) => _act(id, 'leave');

  @override
  Future<GroupMeetingEntity> cancel(GroupMeetingEntity meeting) =>
      _act(meeting.id, 'cancel', {'version': meeting.version});

  @override
  Future<GroupMeetingEntity> complete(
    GroupMeetingEntity meeting,
    GroupMeetingOutcome outcome,
  ) async {
    final photo = outcome.photo;
    final photoId = photo == null ? null : await uploadFile(photo);
    return _act(meeting.id, 'complete', {
      'version': meeting.version,
      'attended_user_ids': outcome.attendedIds,
      if (outcome.note.trim().isNotEmpty) 'note': outcome.note.trim(),
      'photo_file_id': ?photoId,
    });
  }

  Future<GroupMeetingEntity> _act(
    String id,
    String action, [
    Map<String, dynamic> body = const {},
  ]) async => GroupMeetingModel.one(await remote.action(id, action, body));
}
