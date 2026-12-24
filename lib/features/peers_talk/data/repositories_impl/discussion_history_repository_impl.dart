import '../../../peers/domain/entities/peer_entity.dart';
import '../../../profile/domain/entities/profile_entity.dart';
import '../../domain/entities/discussion_failure.dart';
import '../../domain/entities/discussion_history_entity.dart';
import '../../domain/repositories/discussion_history_repository.dart';
import '../../talk_api.dart';
import '../datasources/discussion_history_data_source.dart';

class DiscussionHistoryRepositoryImpl implements DiscussionHistoryRepository {
  const DiscussionHistoryRepositoryImpl(
    this._dataSource, {
    this.searchPeers,
    this.getProfile,
  });
  final DiscussionHistoryDataSource _dataSource;
  final Future<List<PeerEntity>> Function(String name)? searchPeers;
  final Future<ProfileEntity> Function(String id)? getProfile;

  @override
  Future<DiscussionHistoryPageEntity> getPage(int page) async {
    try {
      return (await _dataSource.getPage(page)).toEntity();
    } on TalkError catch (error) {
      throw DiscussionFailure(error.message);
    }
  }

  @override
  Future<PeerEntity> getAttendee(PeerEntity attendee) async =>
      await _fromDirectory(attendee) ?? await _fromProfile(attendee);

  Future<PeerEntity?> _fromDirectory(PeerEntity attendee) async {
    final name = attendee.displayName.trim();
    if (searchPeers == null || name.isEmpty) return null;
    try {
      for (final peer in await searchPeers!(name)) {
        if (peer.id != attendee.id) continue;
        return attendee.copyWith(
          displayName: _filled(peer.displayName),
          profilePhotoUrl: _filled(peer.profilePhotoUrl),
          designation: _filled(peer.designation),
          companyName: _filled(peer.companyName),
          city: _filled(peer.city),
          category: _filled(peer.category),
          isOnline: peer.isOnline,
          isVerified: peer.isVerified,
          isPro: peer.isPro,
        );
      }
    } catch (_) {
      // Fall back to the member endpoint when directory search fails.
    }
    return null;
  }

  Future<PeerEntity> _fromProfile(PeerEntity attendee) async {
    if (getProfile == null) return attendee;
    final profile = await getProfile!(attendee.id);
    return attendee.copyWith(
      displayName: _filled(profile.displayName.trim()),
      profilePhotoUrl: profile.profilePhotoUrl,
      companyName: profile.companyName,
      designation: profile.designation,
      city: profile.city?.name,
      category: profile.businessCategory,
      isVerified: profile.isVerified,
      isPro: profile.isPro,
      isOnline: profile.isOnline,
      lifeImpactedCount: profile.lifeImpactedCount,
    );
  }

  static String? _filled(String? value) =>
      value == null || value.isEmpty ? null : value;
}
