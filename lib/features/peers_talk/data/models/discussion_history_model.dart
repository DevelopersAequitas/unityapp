import '../../../peers/domain/entities/peer_entity.dart';
import '../../domain/entities/discussion_history_entity.dart';
import '../../talk_api.dart';

class DiscussionHistoryModel {
  const DiscussionHistoryModel({required this.records, required this.lastPage});
  final List<DiscussionRecordModel> records;
  final int lastPage;

  factory DiscussionHistoryModel.fromJson(Json json) => DiscussionHistoryModel(
    records: responseItems(
      json,
      'sessions',
    ).map(DiscussionRecordModel.fromJson).toList(growable: false),
    lastPage: responseLastPage(json, 'sessions'),
  );

  DiscussionHistoryPageEntity toEntity() => DiscussionHistoryPageEntity(
    records: records.map((record) => record.toEntity()).toList(growable: false),
    lastPage: lastPage,
  );
}

class DiscussionRecordModel {
  const DiscussionRecordModel({
    required this.name,
    required this.attendees,
    this.attendeeCount,
    this.startedAt,
    this.durationSeconds,
  });
  final String name;
  final List<Json> attendees;
  final int? attendeeCount, durationSeconds;
  final DateTime? startedAt;

  factory DiscussionRecordModel.fromJson(Json json) {
    final room = json['room'];
    final created = json['is_creator'] == true;
    final attendees = created && json['attendees'] is List
        ? rows(json['attendees'])
        : null;
    return DiscussionRecordModel(
      name:
          (json['room_name'] ??
                  (room is Json ? room['name'] : null) ??
                  json['name'] ??
                  'Group Discussion')
              .toString(),
      attendees: attendees ?? const [],
      attendeeCount: created
          ? int.tryParse(json['attendees_count'].toString()) ??
                attendees?.length
          : null,
      startedAt: DateTime.tryParse(json['started_at'].toString())?.toLocal(),
      durationSeconds: int.tryParse(json['duration_seconds'].toString()),
    );
  }

  DiscussionRecordEntity toEntity() => DiscussionRecordEntity(
    name: name,
    attendees: attendees.map(_attendee).toList(growable: false),
    attendeeCount: attendeeCount,
    startedAt: startedAt,
    duration: durationSeconds == null
        ? null
        : Duration(seconds: durationSeconds!),
  );

  static PeerEntity _attendee(Json json) => PeerEntity(
    id: json['id']?.toString() ?? '',
    displayName: json['display_name']?.toString() ?? 'Peer',
    profilePhotoUrl: json['profile_photo_url']?.toString(),
    companyName: json['company_name']?.toString(),
    designation: json['designation']?.toString(),
    city: json['city']?.toString(),
    category: json['category']?.toString(),
    isVerified: json['is_verified'] == true,
    isPro: json['is_pro'] == true,
    isOnline: json['is_online'] == true,
    lifeImpactedCount: int.tryParse(json['life_impacted_count'].toString()),
  );
}
