import 'dart:io';
import '../../domain/entities/p2p_meeting.dart';
import '../../domain/repositories/p2p_meeting_repository.dart';
import '../datasources/p2p_meeting_remote_data_source.dart';

class P2PMeetingRepositoryImpl implements P2PMeetingRepository {
  final P2PMeetingRemoteDataSource remoteDataSource;

  const P2PMeetingRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<P2PMeeting>> getP2PMeetings({required String filter}) async {
    return await remoteDataSource.getP2PMeetings(filter: filter);
  }

  @override
  Future<String> uploadMedia(File file) async {
    return await remoteDataSource.uploadMedia(file);
  }

  @override
  Future<Map<String, dynamic>> submitP2PMeeting({
    required String peerUserId,
    required String peerUserName,
    required DateTime meetingDate,
    required String meetingPlace,
    required String remarks,
    List<String>? mediaFileIds,
  }) async {
    return await remoteDataSource.submitP2PMeeting(
      peerUserId: peerUserId,
      peerUserName: peerUserName,
      meetingDate: meetingDate,
      meetingPlace: meetingPlace,
      remarks: remarks,
      mediaFileIds: mediaFileIds,
    );
  }

  @override
  Future<void> uploadActivityCreative({
    required String activityId,
    required String postId,
    required File creativeImage,
  }) async {
    await remoteDataSource.uploadActivityCreative(
      activityId: activityId,
      postId: postId,
      creativeImage: creativeImage,
    );
  }
}
