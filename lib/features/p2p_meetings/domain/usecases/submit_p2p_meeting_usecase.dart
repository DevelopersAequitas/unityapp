import '../repositories/p2p_meeting_repository.dart';

class SubmitP2PMeetingUseCase {
  final P2PMeetingRepository repository;

  const SubmitP2PMeetingUseCase(this.repository);

  Future<Map<String, dynamic>> execute({
    required String peerUserId,
    required String peerUserName,
    required DateTime meetingDate,
    required String meetingPlace,
    required String remarks,
    List<String>? mediaFileIds,
  }) {
    return repository.submitP2PMeeting(
      peerUserId: peerUserId,
      peerUserName: peerUserName,
      meetingDate: meetingDate,
      meetingPlace: meetingPlace,
      remarks: remarks,
      mediaFileIds: mediaFileIds,
    );
  }
}
