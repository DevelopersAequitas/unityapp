import 'dart:io';
import '../entities/p2p_meeting.dart';

abstract class P2PMeetingRepository {
  Future<List<P2PMeeting>> getP2PMeetings({required String filter});
  Future<String> uploadMedia(File file);
  Future<Map<String, dynamic>> submitP2PMeeting({
    required String peerUserId,
    required String peerUserName,
    required DateTime meetingDate,
    required String meetingPlace,
    required String remarks,
    List<String>? mediaFileIds,
  });
  Future<void> uploadActivityCreative({
    required String activityId,
    required String postId,
    required File creativeImage,
  });
}
