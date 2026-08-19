import 'package:unity/models/event_model.dart';
import '../../domain/entities/circle_details_entity.dart';
import '../../domain/entities/circle_category_status_entity.dart';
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

  static final Map<String, List<ClosedCategoryEntity>> _closedCategoriesCache = {};
  static final Map<String, List<OpenCategoryNodeEntity>> _openCategoriesCache = {};

  static List<ClosedCategoryEntity>? getCachedClosedCategories(String circleId) => _closedCategoriesCache[circleId];
  static List<OpenCategoryNodeEntity>? getCachedOpenCategories(String circleId) => _openCategoriesCache[circleId];

  static void clearCircleCache([String? circleId]) {
    if (circleId != null) {
      _detailsCache.remove(circleId);
      _membersCache.remove(circleId);
      _pendingRequestsCache.remove(circleId);
      _pastEventsCache.remove(circleId);
      _closedCategoriesCache.remove(circleId);
      _openCategoriesCache.remove(circleId);
    } else {
      _detailsCache.clear();
      _membersCache.clear();
      _pendingRequestsCache.clear();
      _pastEventsCache.clear();
      _closedCategoriesCache.clear();
      _openCategoriesCache.clear();
    }
  }

  @override
  Future<List<EventModel>> getCirclePastEvents(String circleId) async {
    try {
      final result = await remoteDataSource.fetchCirclePastEvents(circleId);
      _pastEventsCache[circleId] = result;
      return result;
    } catch (e) {
      if (_pastEventsCache.containsKey(circleId) &&
          _pastEventsCache[circleId] != null) {
        return _pastEventsCache[circleId]!;
      }
      return <EventModel>[];
    }
  }

  @override
  Future<List<ClosedCategoryEntity>> getClosedCategories(String circleId) async {
    try {
      final result = await remoteDataSource.fetchClosedCategories(circleId);
      _closedCategoriesCache[circleId] = result;
      return result;
    } catch (e) {
      if (_closedCategoriesCache.containsKey(circleId)) {
        return _closedCategoriesCache[circleId]!;
      }
      rethrow;
    }
  }

  @override
  Future<List<OpenCategoryNodeEntity>> getOpenCategories(String circleId) async {
    try {
      final result = await remoteDataSource.fetchOpenCategories(circleId);
      _openCategoriesCache[circleId] = result;
      return result;
    } catch (e) {
      if (_openCategoriesCache.containsKey(circleId)) {
        return _openCategoriesCache[circleId]!;
      }
      rethrow;
    }
  }
}



