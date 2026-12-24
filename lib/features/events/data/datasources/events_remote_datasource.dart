import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:unity_app/features/events/domain/entities/event_entity.dart';
import 'package:unity_app/features/events/domain/entities/user_registration_info.dart';
import '../../../../core/cache/app_cache_keys.dart';
import '../../../../core/cache/hive_cache_store.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/deep_link_service.dart';
import '../models/event_model.dart';
import '../models/event_registration_model.dart';

abstract class EventsRemoteDataSource {
  Future<Map<String, List<EventModel>>> getAllEvents({
    String? circleId,
    String? status,
  });

  Future<EventModel> getEventOccurrenceDetail({
    required String eventId,
    required String occurrenceId,
  });

  Future<EventRegistrationModel> registerEvent({
    required String eventId,
    required String occurrenceId,
    String? couponCode,
    String? reason,
    String? categoryId,
  });

  Future<EventRegistrationModel> registerVisitorEvent({
    required String eventId,
    required String occurrenceId,
    required Map<String, dynamic> visitorData,
    String? couponCode,
  });

  Future<EventRegistrationModel> registerVisitorEventAsUser({
    required String eventId,
    required String occurrenceId,
    String? couponCode,
  });

  Future<EventRegistrationModel> checkPaymentStatus(String registrationId);

  Future<EventRegistrationModel> verifyRazorpayPayment({
    required String registrationId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  });

  Future<List<EventRegistrationModel>> getMyEventsWithQr();

  Future<List<UserRegistrationInfo>> fetchMyRegistrations();

  Future<List<UserRegistrationInfo>> fetchMyRegistrationRequests();

  Future<EventTicketInfo> attendEvent(String eventId);

  Future<void> joinRequestEvent(String eventId, {String? note});

  Future<Map<String, dynamic>> createEventPaymentOrder(
    String eventId, {
    String? referralCode,
  });

  Future<EventTicketInfo> verifyEventPayment({
    required String eventId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  });

  Future<bool> submitEventFeedback({
    required String eventId,
    String? occurrenceId,
    required int rating,
    String? feedback,
    List<String>? tags,
    bool? wouldRecommend,
  });

  Future<Map<String, dynamic>?> getEventFeedback({
    required String eventId,
  });
}

class EventsRemoteDataSourceImpl implements EventsRemoteDataSource {
  final DioClient dioClient;

  EventsRemoteDataSourceImpl({required this.dioClient});

  @override
  Future<Map<String, List<EventModel>>> getAllEvents({
    String? circleId,
    String? status,
  }) async {
    final queryParams = <String, dynamic>{};
    if (circleId != null && circleId.isNotEmpty) {
      queryParams['circle_id'] = circleId;
    }
    if (status != null && status.isNotEmpty) {
      queryParams['status'] = status;
    }

    final futureEvents = dioClient.dio.get(
      ApiEndpoints.eventsAll,
      queryParameters: queryParams,
    );
    final futureMyRegs = fetchMyRegistrations();
    final futureMyRequests = fetchMyRegistrationRequests();

    final results = await Future.wait([
      futureEvents,
      futureMyRegs,
      futureMyRequests,
    ]);

    final response = results[0] as Response;
    final myRegs = results[1] as List<UserRegistrationInfo>;
    final myRequests = results[2] as List<UserRegistrationInfo>;

    final registrationsByOccId = <String, UserRegistrationInfo>{};
    final registrationsByEventId = <String, UserRegistrationInfo>{};

    for (final reg in myRegs) {
      if (reg.occurrenceId != null && reg.occurrenceId!.isNotEmpty) {
        registrationsByOccId[reg.occurrenceId!] = reg;
      }
      if (reg.eventId != null && reg.eventId!.isNotEmpty) {
        registrationsByEventId[reg.eventId!] = reg;
      }
    }

    for (final req in myRequests) {
      if (req.occurrenceId != null && req.occurrenceId!.isNotEmpty) {
        registrationsByOccId.putIfAbsent(req.occurrenceId!, () => req);
      }
      if (req.eventId != null && req.eventId!.isNotEmpty) {
        registrationsByEventId.putIfAbsent(req.eventId!, () => req);
      }
    }

    EventModel attachUserRegistration(EventModel model) {
      // Strictly match by occurrenceId only. Never inherit a request or registration
      // from a different occurrence under the same recurring event series.
      final reg = (model.occurrenceId.isNotEmpty
              ? registrationsByOccId[model.occurrenceId]
              : null) ??
          (model.occurrenceId.isEmpty ? registrationsByEventId[model.eventId] : null) ??
          model.userRegistration;
      return model.copyWith(userRegistration: reg);
    }

    final data = response.data;
    final result = <String, List<EventModel>>{
      'today': [],
      'live': [],
      'upcoming': [],
      'past': [],
      'all': [],
    };

    if (data is Map<String, dynamic>) {
      final inner = data['data'];
      if (inner is Map<String, dynamic>) {
        final todayList = (inner['today_events'] ?? inner['today']) as List<dynamic>? ?? [];
        final liveList = (inner['live_events'] ?? inner['live']) as List<dynamic>? ?? [];
        final upcomingList = (inner['upcoming_events'] ?? inner['upcoming']) as List<dynamic>? ?? [];
        final pastList = (inner['past_events'] ?? inner['past'] ?? inner['completed_events'] ?? inner['history_events'] ?? inner['previous_events']) as List<dynamic>? ?? [];

        final parsedToday = todayList
            .whereType<Map>()
            .map((e) => attachUserRegistration(EventModel.fromJson(Map<String, dynamic>.from(e), defaultGroup: 'today')))
            .toList();

        final parsedLive = liveList
            .whereType<Map>()
            .map((e) => attachUserRegistration(EventModel.fromJson(Map<String, dynamic>.from(e), defaultGroup: 'live')))
            .toList();

        final parsedUpcoming = upcomingList
            .whereType<Map>()
            .map((e) => attachUserRegistration(EventModel.fromJson(Map<String, dynamic>.from(e), defaultGroup: 'upcoming')))
            .toList();

        final parsedPast = pastList
            .whereType<Map>()
            .map((e) => attachUserRegistration(EventModel.fromJson(Map<String, dynamic>.from(e), defaultGroup: 'past')))
            .toList();

        final allRaw = [
          ...parsedLive,
          ...parsedToday,
          ...parsedUpcoming,
          ...parsedPast,
        ];

        final todayFinal = <EventModel>[];
        final liveFinal = <EventModel>[];
        final upcomingFinal = <EventModel>[];
        final pastFinal = <EventModel>[];
        final allFinal = <String, EventModel>{};

        for (final model in allRaw) {
          final key = model.occurrenceId.isNotEmpty ? model.occurrenceId : model.eventId;
          if (allFinal.containsKey(key)) continue;

          if (model.isEnded) {
            final pastModel = model.copyWith(groupStatus: 'past');
            allFinal[key] = pastModel;
            pastFinal.add(pastModel);
          } else {
            allFinal[key] = model;
            if (model.groupStatus == 'live') {
              liveFinal.add(model);
            } else if (model.groupStatus == 'today') {
              todayFinal.add(model);
            } else {
              upcomingFinal.add(model);
            }
          }
        }

        result['today'] = todayFinal;
        result['live'] = liveFinal;
        result['upcoming'] = upcomingFinal;
        result['past'] = pastFinal;
        result['all'] = allFinal.values.toList();
      } else if (inner is List<dynamic>) {
        final list = inner
            .whereType<Map<String, dynamic>>()
            .map((e) => attachUserRegistration(EventModel.fromJson(e)))
            .toList();
        final upcomingList = <EventModel>[];
        final pastList = <EventModel>[];
        for (final e in list) {
          if (e.isEnded) {
            pastList.add(e.copyWith(groupStatus: 'past'));
          } else {
            upcomingList.add(e);
          }
        }
        result['all'] = [...upcomingList, ...pastList];
        result['upcoming'] = upcomingList;
        result['past'] = pastList;
      }
    }
    return result;
  }

  @override
  Future<EventModel> getEventOccurrenceDetail({
    required String eventId,
    required String occurrenceId,
  }) async {
    final occTrimmed = occurrenceId.trim();

    try {
      final response = await dioClient.dio.get(
        ApiEndpoints.privateEventDetail(eventId),
      );
      final data = response.data;
      if (data is Map<String, dynamic> && data['data'] is Map<String, dynamic>) {
        return EventModel.fromJson(data['data'] as Map<String, dynamic>);
      }
      if (data is Map<String, dynamic>) {
        return EventModel.fromJson(data);
      }
    } catch (_) {
      // Fallback to legacy public occurrence endpoint if available
      if (occTrimmed.isNotEmpty && occTrimmed != eventId) {
        try {
          final occRes = await dioClient.dio.get(
            ApiEndpoints.publicEventOccurrence(eventId, occTrimmed),
          );
          final occData = occRes.data;
          if (occData is Map<String, dynamic> &&
              occData['data'] is Map<String, dynamic>) {
            return EventModel.fromJson(
              occData['data'] as Map<String, dynamic>,
            );
          }
        } catch (_) {}
      }
      rethrow;
    }

    throw DioException(
      requestOptions:
          RequestOptions(path: ApiEndpoints.privateEventDetail(eventId)),
      error: 'Could not load event details.',
    );
  }

  Future<String> _resolveOccurrenceId(String eventId, String occurrenceId) async {
    final trimmed = occurrenceId.trim();
    if (trimmed.isNotEmpty && trimmed != eventId) {
      return trimmed;
    }
    try {
      final res = await dioClient.dio.get(ApiEndpoints.privateEventDetail(eventId));
      final resData = res.data;
      if (resData is Map<String, dynamic> && resData['data'] is Map<String, dynamic>) {
        final rich = resData['data'] as Map<String, dynamic>;
        for (final listKey in ['upcoming_occurrences', 'occurrences']) {
          if (rich[listKey] is List) {
            final occs = rich[listKey] as List<dynamic>;
            for (final occ in occs) {
              if (occ is Map<String, dynamic>) {
                final oid = occ['occurrence_id']?.toString() ?? occ['id']?.toString();
                if (oid != null && oid.trim().isNotEmpty && oid.trim() != eventId) {
                  return oid.trim();
                }
              }
            }
          }
        }
      }
    } catch (_) {}
    return trimmed;
  }

  Future<String?> _getPendingEventReferralCode() async {
    final queued = DeepLinkService.instance.queuedReferralCode;
    if (queued != null && queued.trim().isNotEmpty) {
      return queued.trim().toUpperCase();
    }
    try {
      final code = await HiveCacheStore().get<String>(
        AppCacheBoxes.authBox,
        'pending_event_referral_code',
      ) ?? await HiveCacheStore().get<String>(
        AppCacheBoxes.authBox,
        'pending_referral_code',
      );
      if (code != null && code.trim().isNotEmpty) {
        return code.trim().toUpperCase();
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<EventRegistrationModel> registerEvent({
    required String eventId,
    required String occurrenceId,
    String? couponCode,
    String? reason,
    String? categoryId,
  }) async {
    final effectiveOccurrenceId = await _resolveOccurrenceId(eventId, occurrenceId);
    final refCode = await _getPendingEventReferralCode();
    final payload = <String, dynamic>{
      'source': 'app',
    };
    if (couponCode != null && couponCode.trim().isNotEmpty) {
      payload['coupon_code'] = couponCode.trim();
    }
    if (reason != null && reason.trim().isNotEmpty) {
      payload['reason'] = reason.trim();
    }
    if (categoryId != null && categoryId.trim().isNotEmpty) {
      payload['business_category_id'] = categoryId.trim();
      payload['category_id'] = categoryId.trim();
      payload['visitor_business_category_id'] = categoryId.trim();
    }
    if (refCode != null && refCode.trim().isNotEmpty) {
      final trimmed = refCode.trim().toUpperCase();
      payload['inviter_code'] = trimmed;
      payload['invited_by_referral_code'] = trimmed;
      final isUuid = RegExp(r'^[0-9a-fA-F\-]{36}$').hasMatch(trimmed);
      if (isUuid) {
        payload['invited_by_user_id'] = trimmed;
        payload['invited_by_type'] = 'circle_member_peer';
      }
    }

    final endpoint = ApiEndpoints.eventRegister(eventId, effectiveOccurrenceId);
    debugPrint('\n====================================================');
    debugPrint('🚀 [SUBMIT REQUEST / EVENT REGISTRATION]');
    debugPrint('📍 URL: $endpoint');
    debugPrint('📦 Payload: $payload');
    debugPrint('====================================================\n');

    try {
      final response = await dioClient.dio.post(
        endpoint,
        data: payload,
      );

      final data = response.data;
      debugPrint('✅ [SUBMIT REQUEST RESPONSE]: ${response.statusCode} -> $data');
      if (data is Map<String, dynamic> && data['data'] is Map<String, dynamic>) {
        final regData = Map<String, dynamic>.from(data['data'] as Map<String, dynamic>);
        regData['event_id'] ??= eventId;
        regData['occurrence_id'] ??= effectiveOccurrenceId;
        return EventRegistrationModel.fromJson(regData);
      }
      final map = data is Map<String, dynamic> ? Map<String, dynamic>.from(data) : <String, dynamic>{};
      map['event_id'] ??= eventId;
      map['occurrence_id'] ??= effectiveOccurrenceId;
      return EventRegistrationModel.fromJson(map);
    } on DioException catch (e) {
      final resData = e.response?.data;
      final statusCode = e.response?.statusCode;
      final errorStr = (resData is Map ? resData['message']?.toString() : e.message) ?? '';
      debugPrint('⚠️ [SUBMIT REQUEST ERROR]: Status $statusCode | Response: $resData');

      // If backend threw a 500 SQLSTATE / referral_code column error, retry with sanitized payload
      if (statusCode == 500 && (errorStr.contains('referral_code') || errorStr.contains('SQLSTATE'))) {
        try {
          final cleanPayload = Map<String, dynamic>.from(payload)
            ..remove('referral_code')
            ..remove('invited_by')
            ..remove('invited_by_type')
            ..remove('invited_by_user_id');

          debugPrint('🔄 [RETRYING SANITIZED SUBMIT REQUEST]: $cleanPayload');
          final retryResponse = await dioClient.dio.post(
            endpoint,
            data: cleanPayload,
          );
          final rData = retryResponse.data;
          if (rData is Map<String, dynamic> && rData['data'] is Map<String, dynamic>) {
            final regData = Map<String, dynamic>.from(rData['data'] as Map<String, dynamic>);
            regData['event_id'] ??= eventId;
            regData['occurrence_id'] ??= effectiveOccurrenceId;
            return EventRegistrationModel.fromJson(regData);
          }
          final rMap = rData is Map<String, dynamic> ? Map<String, dynamic>.from(rData) : <String, dynamic>{};
          rMap['event_id'] ??= eventId;
          rMap['occurrence_id'] ??= effectiveOccurrenceId;
          return EventRegistrationModel.fromJson(rMap);
        } catch (_) {}
      }

      if (statusCode == 403 || statusCode == 422) {
        // Fallback: Submit cross-circle registration request directly if supported
        try {
          final reqPayload = <String, dynamic>{
            'request_reason': reason != null && reason.trim().isNotEmpty
                ? reason.trim()
                : 'I want to attend this event as a cross-circle member.',
          };
          if (couponCode != null && couponCode.trim().isNotEmpty) {
            reqPayload['coupon_code'] = couponCode.trim();
          }
          if (categoryId != null && categoryId.trim().isNotEmpty) {
            reqPayload['business_category_id'] = categoryId.trim();
            reqPayload['category_id'] = categoryId.trim();
            reqPayload['visitor_business_category_id'] = categoryId.trim();
          }
          if (refCode != null && refCode.trim().isNotEmpty) {
            reqPayload['referral_code'] = refCode.trim();
            reqPayload['invited_by'] = refCode.trim();
            reqPayload['invited_by_type'] = 'circle_member_peer';
          }

          final reqEndpoint = ApiEndpoints.eventRegistrationRequest(eventId, effectiveOccurrenceId);
          debugPrint('\n====================================================');
          debugPrint('🚀 [SUBMIT CROSS-CIRCLE ATTENDANCE REQUEST]');
          debugPrint('📍 URL: $reqEndpoint');
          debugPrint('📦 Payload: $reqPayload');
          debugPrint('====================================================\n');

          final reqResponse = await dioClient.dio.post(
            reqEndpoint,
            data: reqPayload,
          );
          final reqData = reqResponse.data;
          debugPrint('✅ [CROSS-CIRCLE REQUEST RESPONSE]: ${reqResponse.statusCode} -> $reqData');
          if (reqData is Map<String, dynamic> && reqData['data'] is Map<String, dynamic>) {
            final inner = Map<String, dynamic>.from(reqData['data'] as Map<String, dynamic>);
            inner['event_id'] ??= eventId;
            inner['occurrence_id'] ??= effectiveOccurrenceId;
            inner['status'] ??= 'pending_approval';
            return EventRegistrationModel.fromJson(inner);
          }
          return EventRegistrationModel(
            registrationId: reqData?['data']?['request_id']?.toString() ?? '',
            eventId: eventId,
            occurrenceId: effectiveOccurrenceId,
            status: 'pending_approval',
            eventTitle: reqData?['message']?.toString() ?? 'Registration request submitted for admin approval.',
          );
        } catch (reqErr) {
          debugPrint('⚠️ [CROSS-CIRCLE REQUEST FAILED]: $reqErr');
        }

        if (resData is Map<String, dynamic>) {
          final inner = resData['data'] is Map<String, dynamic>
              ? resData['data']
              : (resData['errors'] is Map<String, dynamic> ? resData['errors'] : {});
          final reqStatus = inner['request_status']?.toString();
          final reqId = inner['request_id']?.toString() ?? '';
          final isRequestRequired = inner['request_required'] == true ||
              (resData['errors'] is Map && resData['errors']['request_required'] == true);
          final msg = resData['message']?.toString() ??
              'Registration request submitted for admin approval.';

          if (reqStatus == 'pending' ||
              reqStatus == 'not_requested' ||
              isRequestRequired ||
              resData['success'] == false) {
            return EventRegistrationModel(
              registrationId: reqId,
              eventId: eventId,
              occurrenceId: effectiveOccurrenceId,
              status: 'pending_approval',
              eventTitle: msg,
            );
          }
        }
      }
      rethrow;
    }
  }

  @override
  Future<EventRegistrationModel> registerVisitorEvent({
    required String eventId,
    required String occurrenceId,
    required Map<String, dynamic> visitorData,
    String? couponCode,
  }) async {
    final effectiveOccurrenceId = await _resolveOccurrenceId(eventId, occurrenceId);
    final refCode = await _getPendingEventReferralCode();
    final payload = Map<String, dynamic>.from(visitorData);
    payload['source'] = 'app';
    if (couponCode != null && couponCode.trim().isNotEmpty) {
      payload['coupon_code'] = couponCode.trim();
    }
    if (refCode != null && refCode.trim().isNotEmpty) {
      final trimmed = refCode.trim();
      final isUuid = RegExp(r'^[0-9a-fA-F\-]{36}$').hasMatch(trimmed);
      if (isUuid) {
        payload['invited_by_user_id'] ??= trimmed;
        payload['invited_by_type'] ??= 'circle_member_peer';
      }
    }

    final endpoint = ApiEndpoints.eventVisitorRegister(eventId, effectiveOccurrenceId);
    debugPrint('\n====================================================');
    debugPrint('🚀 [SUBMIT REQUEST / VISITOR EVENT REGISTRATION]');
    debugPrint('📍 URL: $endpoint');
    debugPrint('📦 Payload: $payload');
    debugPrint('====================================================\n');

    try {
      final response = await dioClient.dio.post(
        endpoint,
        data: payload,
      );

      final data = response.data;
      debugPrint('✅ [VISITOR REGISTRATION RESPONSE]: ${response.statusCode} -> $data');
      if (data is Map<String, dynamic> && data['data'] is Map<String, dynamic>) {
        return EventRegistrationModel.fromJson(data['data'] as Map<String, dynamic>);
      }
      return EventRegistrationModel.fromJson(data is Map<String, dynamic> ? data : {});
    } on DioException catch (e) {
      final resData = e.response?.data;
      final statusCode = e.response?.statusCode;
      debugPrint('⚠️ [VISITOR REGISTRATION ERROR]: Status $statusCode | Response: $resData');
      if (e.response?.statusCode == 403 && resData is Map<String, dynamic>) {
        final inner = resData['data'] is Map<String, dynamic>
            ? resData['data']
            : (resData['errors'] is Map<String, dynamic> ? resData['errors'] : {});
        final reqStatus = inner['request_status']?.toString();
        final reqId = inner['request_id']?.toString() ?? '';
        final msg = resData['message']?.toString();
        if (reqStatus == 'pending' || resData['success'] == false) {
          return EventRegistrationModel(
            registrationId: reqId,
            eventId: eventId,
            occurrenceId: effectiveOccurrenceId,
            status: 'pending_approval',
            eventTitle: msg,
          );
        }
      }
      rethrow;
    }
  }

  @override
  Future<EventRegistrationModel> registerVisitorEventAsUser({
    required String eventId,
    required String occurrenceId,
    String? couponCode,
  }) async {
    final effectiveOccurrenceId =
        await _resolveOccurrenceId(eventId, occurrenceId);
    final refCode = await _getPendingEventReferralCode();
    final payload = <String, dynamic>{
      'source': 'app',
    };
    if (couponCode != null && couponCode.trim().isNotEmpty) {
      payload['coupon_code'] = couponCode.trim();
    }
    if (refCode != null && refCode.trim().isNotEmpty) {
      final trimmed = refCode.trim();
      final isUuid = RegExp(r'^[0-9a-fA-F\-]{36}$').hasMatch(trimmed);
      if (isUuid) {
        payload['invited_by_user_id'] = trimmed;
        payload['invited_by_type'] = 'circle_member_peer';
      }
    }

    final response = await dioClient.dio.post(
      ApiEndpoints.eventVisitorRegisterAsUser(eventId, effectiveOccurrenceId),
      data: payload,
    );

    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] is Map<String, dynamic>) {
      final regData =
          Map<String, dynamic>.from(data['data'] as Map<String, dynamic>);
      regData['event_id'] ??= eventId;
      regData['occurrence_id'] ??= effectiveOccurrenceId;
      return EventRegistrationModel.fromJson(regData);
    }
    final map = data is Map<String, dynamic>
        ? Map<String, dynamic>.from(data)
        : <String, dynamic>{};
    map['event_id'] ??= eventId;
    map['occurrence_id'] ??= effectiveOccurrenceId;
    return EventRegistrationModel.fromJson(map);
  }

  @override
  Future<EventRegistrationModel> checkPaymentStatus(String registrationId) async {
    final response = await dioClient.dio.get(
      ApiEndpoints.eventPaymentStatus(registrationId),
    );
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] is Map<String, dynamic>) {
      return EventRegistrationModel.fromJson(data['data'] as Map<String, dynamic>);
    }
    throw DioException(
      requestOptions: response.requestOptions,
      error: 'Invalid response format for payment status.',
    );
  }

  @override
  Future<EventRegistrationModel> verifyRazorpayPayment({
    required String registrationId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final payload = <String, dynamic>{
      'razorpay_order_id': razorpayOrderId,
      'razorpay_payment_id': razorpayPaymentId,
      'razorpay_signature': razorpaySignature,
    };

    final endpoint = ApiEndpoints.eventRazorpayVerify(registrationId);
    debugPrint('\n====================================================');
    debugPrint('🚀 [VERIFY RAZORPAY PAYMENT REQUEST]');
    debugPrint('📍 URL: $endpoint');
    debugPrint('📦 Payload: $payload');
    debugPrint('====================================================\n');

    final response = await dioClient.dio.post(
      endpoint,
      data: payload,
    );

    final data = response.data;
    debugPrint('✅ [VERIFY PAYMENT RESPONSE]: ${response.statusCode} -> $data');
    if (data is Map<String, dynamic> && data['data'] is Map<String, dynamic>) {
      final regData =
          Map<String, dynamic>.from(data['data'] as Map<String, dynamic>);
      return EventRegistrationModel.fromJson(regData);
    }
    final map = data is Map<String, dynamic>
        ? Map<String, dynamic>.from(data)
        : <String, dynamic>{};
    return EventRegistrationModel.fromJson(map);
  }

  @override
  Future<List<EventRegistrationModel>> getMyEventsWithQr() async {
    try {
      final response = await dioClient.dio.get(
        ApiEndpoints.myRegistrations,
      );
      final data = response.data;
      List<dynamic> items = [];
      if (data is Map<String, dynamic>) {
        final inner = data['data'];
        if (inner is Map<String, dynamic>) {
          items = (inner['items'] ?? inner['registrations'] ?? inner['data']) as List<dynamic>? ?? [];
        } else if (inner is List) {
          items = inner;
        }
      } else if (data is List) {
        items = data;
      }
      final rows = items.whereType<Map<String, dynamic>>().toList();
      final unresolvedIds = <String>{};
      for (final row in rows) {
        final event = row['event'];
        final eventMap = event is Map<String, dynamic> ? event : null;
        final typeProvided = [row, eventMap].whereType<Map<String, dynamic>>().any(
          (source) => source.containsKey('event_type') ||
              source.containsKey('event_category') ||
              source.containsKey('is_speed_networking'),
        );
        final eventId = (row['event_id'] ?? eventMap?['id'])?.toString();
        if (!typeProvided && eventId != null && eventId.isNotEmpty) {
          unresolvedIds.add(eventId);
        }
      }
      final speedIds = unresolvedIds.isEmpty
          ? <String>{}
          : await _findSpeedNetworkingEventIds(unresolvedIds);
      return rows.map((row) {
        final nestedEvent = row['event'];
        final eventId = (row['event_id'] ??
                (nestedEvent is Map ? nestedEvent['id'] : null))
            ?.toString();
        if (speedIds.contains(eventId)) {
          return EventRegistrationModel.fromJson({
            ...row,
            'is_speed_networking': true,
          });
        }
        return EventRegistrationModel.fromJson(row);
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<Set<String>> _findSpeedNetworkingEventIds(Set<String> ids) async {
    final matches = <String>{};
    try {
      final response = await dioClient.dio
          .get(ApiEndpoints.eventsAll)
          .timeout(const Duration(seconds: 4));
      final payload = response.data;
      final data = payload is Map ? payload['data'] : payload;
      final groups = <List<dynamic>>[];
      if (data is Map) {
        for (final value in data.values) {
          if (value is List) groups.add(value);
        }
      } else if (data is List) {
        groups.add(data);
      }
      for (final group in groups) {
        for (final rawEvent in group) {
          if (rawEvent is! Map) continue;
          final event = Map<String, dynamic>.from(rawEvent);
          final nested = event['event'];
          final id = (event['event_id'] ?? event['id'] ??
                  (nested is Map ? nested['id'] : null))
              ?.toString();
          if (id != null && ids.contains(id) && EventModel.fromJson(event).isSpeedNetworking) {
            matches.add(id);
          }
        }
      }
    } catch (error) {
      // Keep existing registration and pass behavior if the optional lookup fails.
      debugPrint('[My Events] Could not resolve event type: ${error.runtimeType}');
    }
    return matches;
  }

  @override
  Future<List<UserRegistrationInfo>> fetchMyRegistrations() async {
    try {
      final response = await dioClient.dio.get(ApiEndpoints.myRegistrations);
      final data = response.data;
      List<dynamic> list = [];
      if (data is Map<String, dynamic>) {
        final inner = data['data'];
        if (inner is List) {
          list = inner;
        } else if (inner is Map<String, dynamic>) {
          list = (inner['items'] ?? inner['registrations'] ?? inner['data']) as List<dynamic>? ?? [];
        }
      } else if (data is List) {
        list = data;
      }
      return list
          .whereType<Map<String, dynamic>>()
          .map((e) => UserRegistrationInfo.fromJson(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<List<UserRegistrationInfo>> fetchMyRegistrationRequests() async {
    try {
      final response = await dioClient.dio.get(ApiEndpoints.myRegistrationRequests);
      final data = response.data;
      List<dynamic> list = [];
      if (data is Map<String, dynamic>) {
        final inner = data['data'];
        if (inner is List) {
          list = inner;
        } else if (inner is Map<String, dynamic>) {
          list = (inner['items'] ?? inner['requests'] ?? inner['data']) as List<dynamic>? ?? [];
        }
      } else if (data is List) {
        list = data;
      }
      return list
          .whereType<Map<String, dynamic>>()
          .map((e) => UserRegistrationInfo.fromJson(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<EventTicketInfo> attendEvent(String eventId) async {
    final endpoint = ApiEndpoints.eventAttend(eventId);
    final response = await dioClient.dio.post(endpoint, data: {});
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] is Map<String, dynamic>) {
      return EventTicketInfoModel.fromJson(
        data['data'] as Map<String, dynamic>,
      );
    }
    return EventTicketInfoModel.fromJson(
      data is Map<String, dynamic> ? data : {},
    );
  }

  @override
  Future<void> joinRequestEvent(String eventId, {String? note}) async {
    final endpoint = ApiEndpoints.eventJoinRequest(eventId);
    await dioClient.dio.post(
      endpoint,
      data: {
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
  }

  @override
  Future<Map<String, dynamic>> createEventPaymentOrder(
    String eventId, {
    String? referralCode,
  }) async {
    final endpoint = ApiEndpoints.eventPaymentOrder(eventId);
    final payload = <String, dynamic>{
      if (referralCode != null && referralCode.trim().isNotEmpty)
        'referral_code': referralCode.trim().toUpperCase(),
    };
    final response = await dioClient.dio.post(endpoint, data: payload);
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] is Map<String, dynamic>) {
      return Map<String, dynamic>.from(data['data'] as Map<String, dynamic>);
    }
    return Map<String, dynamic>.from(data is Map<String, dynamic> ? data : {});
  }

  @override
  Future<EventTicketInfo> verifyEventPayment({
    required String eventId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final endpoint = ApiEndpoints.eventPaymentVerify(eventId);
    final response = await dioClient.dio.post(
      endpoint,
      data: {
        'razorpay_order_id': razorpayOrderId,
        'razorpay_payment_id': razorpayPaymentId,
        'razorpay_signature': razorpaySignature,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] is Map<String, dynamic>) {
      return EventTicketInfoModel.fromJson(
        data['data'] as Map<String, dynamic>,
      );
    }
    return EventTicketInfoModel.fromJson(
      data is Map<String, dynamic> ? data : {},
    );
  }

  @override
  Future<bool> submitEventFeedback({
    required String eventId,
    String? occurrenceId,
    required int rating,
    String? feedback,
    List<String>? tags,
    bool? wouldRecommend,
  }) async {
    final payload = <String, dynamic>{
      'event_id': eventId,
      'rating': rating,
    };
    if (occurrenceId != null && occurrenceId.isNotEmpty) {
      payload['occurrence_id'] = occurrenceId;
    }
    if (feedback != null && feedback.trim().isNotEmpty) {
      payload['feedback'] = feedback.trim();
    }
    if (tags != null && tags.isNotEmpty) {
      payload['tags'] = tags;
    }
    if (wouldRecommend != null) {
      payload['would_recommend'] = wouldRecommend;
      payload['is_recommended'] = wouldRecommend;
    }

    try {
      final response = await dioClient.dio.post(
        ApiEndpoints.eventFeedback(eventId),
        data: payload,
      );
      final data = response.data;
      if (data is Map<String, dynamic> && data['success'] == false) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          error: data['message'] ?? 'Could not submit feedback.',
        );
      }
      return response.statusCode == 200 || response.statusCode == 201;
    } on DioException catch (e) {
      debugPrint('[EVENT FEEDBACK] Submit status: ${e.response?.statusCode}, body: ${e.response?.data}');
      final msg = (e.response?.data is Map<String, dynamic>
              ? (e.response!.data as Map)['message']?.toString()
              : '')
          ?.toLowerCase() ?? '';
      if (msg.contains('already') || msg.contains('duplicate')) {
        return true;
      }
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>?> getEventFeedback({
    required String eventId,
  }) async {
    try {
      final response = await dioClient.dio.get(
        ApiEndpoints.eventMyFeedback(eventId),
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        if (data['data'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(data['data'] as Map<String, dynamic>);
        }
        return Map<String, dynamic>.from(data);
      }
      return null;
    } on DioException catch (e) {
      debugPrint('[EVENT FEEDBACK] getEventFeedback error: ${e.response?.statusCode}');
      return null;
    } catch (e) {
      debugPrint('[EVENT FEEDBACK] getEventFeedback error: $e');
      return null;
    }
  }
}
