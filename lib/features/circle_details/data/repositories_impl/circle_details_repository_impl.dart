import 'package:unity/models/event_model.dart';
import '../../domain/entities/circle_details_entity.dart';
import '../../domain/repositories/circle_details_repository.dart';
import '../datasources/circle_details_remote_data_source.dart';

class CircleDetailsRepositoryImpl implements CircleDetailsRepository {
  final CircleDetailsRemoteDataSource remoteDataSource;

  static final Map<String, CircleDetailsEntity> _detailsCache = {};
  static final Map<String, List<CircleMemberEntity>> _membersCache = {};
  static final Map<String, bool> _pendingRequestsCache = {};
  static final Map<String, List<EventModel>> _pastEventsCache = {};

  static CircleDetailsEntity? getCachedDetails(String circleId) => _detailsCache[circleId];
  static List<CircleMemberEntity>? getCachedMembers(String circleId) => _membersCache[circleId];
  static bool? getCachedPendingRequest(String circleId) => _pendingRequestsCache[circleId];
  static List<EventModel>? getCachedPastEvents(String circleId) => _pastEventsCache[circleId];

  CircleDetailsRepositoryImpl(this.remoteDataSource);

  @override
  Future<CircleDetailsEntity> getCircleDetails(String circleId) async {
    if (_detailsCache.containsKey(circleId)) {
      return _detailsCache[circleId]!;
    }
    final result = await remoteDataSource.fetchCircleDetails(circleId);
    _detailsCache[circleId] = result;
    return result;
  }

  @override
  Future<List<CircleMemberEntity>> getCircleMembers(String circleId) async {
    if (_membersCache.containsKey(circleId)) {
      return _membersCache[circleId]!;
    }
    final result = await remoteDataSource.fetchCircleMembers(circleId);
    _membersCache[circleId] = result;
    return result;
  }

  @override
  Future<bool> hasActiveJoinRequest(String circleId) async {
    if (_pendingRequestsCache.containsKey(circleId)) {
      return _pendingRequestsCache[circleId]!;
    }
    final requests = await remoteDataSource.fetchMyJoinRequests();
    bool pending = false;
    for (final item in requests) {
      final String itemCircleId = (item['circle_id'] ?? '').toString();
      if (itemCircleId != circleId) continue;

      final String status = (item['status'] ?? '').toString();
      if (status.toLowerCase().startsWith('pending')) {
        pending = true;
        break;
      }
    }
    _pendingRequestsCache[circleId] = pending;
    return pending;
  }

  @override
  Future<List<EventModel>> getCirclePastEvents(String circleId) async {
    if (_pastEventsCache.containsKey(circleId) && _pastEventsCache[circleId] != null) {
      return _pastEventsCache[circleId]!;
    }
    try {
      final result = await remoteDataSource.fetchCirclePastEvents(circleId);
      _pastEventsCache[circleId] = result;
      return result;
    } catch (e) {
      _pastEventsCache[circleId] = <EventModel>[];
      return <EventModel>[];
    }
  }
}



