part of '../talk_api.dart';

typedef Json = Map<String, dynamic>;
List<Json> rows(dynamic value) =>
    value is List ? value.whereType<Json>().toList() : [];
String segment(dynamic id) {
  if (id is! String || !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(id)) {
    throw const TalkError('This GD link isn’t valid.');
  }
  return id;
}

List<Json> responseItems(Json response, String key) {
  final content = response[key] ?? response['items'] ?? response['data'];
  return rows(content is Json ? content['data'] ?? content['items'] : content);
}

int responseLastPage(Json data, String key) {
  final inner = data[key];
  final meta =
      data['pagination'] ??
      data['meta'] ??
      (inner is Json ? inner['pagination'] ?? inner : data);
  return int.tryParse(meta is Json ? meta['last_page'].toString() : '') ?? 1;
}

class TalkError implements Exception {
  const TalkError(this.message, {this.code = '', this.status});
  final String message, code;
  final int? status;
  bool get terminal =>
      status == 401 ||
      status == 404 ||
      [
        'PARTICIPANT_REMOVED',
        'ROOM_FORBIDDEN',
        'SESSION_ENDED',
        'SESSION_NOT_FOUND',
      ].contains(code);
  @override
  String toString() => message;
}

String _failureMessage(int status, String code, String backendMessage) =>
    switch (status) {
      401 => 'Your login expired. Please sign in again.',
      403 =>
        (code == 'ROOM_FORBIDDEN' || code.startsWith('ACTIVITY_')) &&
                backendMessage.isNotEmpty
            ? backendMessage
            : 'You no longer have permission for this action.',
      404 => 'This GD isn’t available.',
      409 =>
        code == 'SESSION_ENDED'
            ? 'This GD has ended.'
            : 'This GD changed or is full. Refresh and try again.',
      422 =>
        backendMessage.isNotEmpty
            ? backendMessage
            : 'Check the GD details and try again.',
      429 => 'Please wait before trying again.',
      503 => 'Audio isn’t available. Try again later.',
      _ => 'We couldn’t load Group Discussion. Try again.',
    };
