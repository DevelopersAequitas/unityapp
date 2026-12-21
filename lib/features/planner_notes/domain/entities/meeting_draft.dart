import 'package:equatable/equatable.dart';

/// A recording kept on the phone while a meeting is not saved yet.
class DraftClip extends Equatable {
  final String path;
  final int seconds;

  /// Set once the recording has been uploaded.
  final String? url;

  const DraftClip({required this.path, required this.seconds, this.url});

  bool get isUploaded => url != null;

  DraftClip uploaded(String url) =>
      DraftClip(path: path, seconds: seconds, url: url);

  Map<String, dynamic> toJson() => {
    'path': path,
    'seconds': seconds,
    'url': url,
  };

  factory DraftClip.fromJson(Map<String, dynamic> json) => DraftClip(
    path: json['path'] as String? ?? '',
    seconds: (json['seconds'] as num?)?.toInt() ?? 0,
    url: json['url'] as String?,
  );

  @override
  List<Object?> get props => [path, seconds, url];
}

/// A meeting that was started but not saved: what was typed and recorded. It
/// stays on the phone until the meeting is saved or thrown away.
class MeetingDraft extends Equatable {
  final String title;
  final String body;
  final DateTime startedAt;
  final List<DraftClip> clips;

  const MeetingDraft({
    required this.title,
    required this.startedAt,
    this.body = '',
    this.clips = const [],
  });

  /// True when there is something worth keeping.
  bool get hasContent => body.trim().isNotEmpty || clips.isNotEmpty;

  MeetingDraft copyWith({
    String? title,
    String? body,
    List<DraftClip>? clips,
  }) => MeetingDraft(
    title: title ?? this.title,
    body: body ?? this.body,
    startedAt: startedAt,
    clips: clips ?? this.clips,
  );

  Map<String, dynamic> toJson() => {
    'title': title,
    'body': body,
    'started_at': startedAt.toIso8601String(),
    'clips': [for (final c in clips) c.toJson()],
  };

  factory MeetingDraft.fromJson(Map<String, dynamic> json) => MeetingDraft(
    title: json['title'] as String? ?? '',
    body: json['body'] as String? ?? '',
    startedAt:
        DateTime.tryParse(json['started_at'] as String? ?? '') ??
        DateTime.now(),
    clips: [
      for (final c in (json['clips'] as List? ?? const []))
        if (c is Map) DraftClip.fromJson(Map<String, dynamic>.from(c)),
    ],
  );

  @override
  List<Object?> get props => [title, body, startedAt, clips];
}
