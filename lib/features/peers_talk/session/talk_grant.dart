part of '../talk_api.dart';

class TalkGrant {
  TalkGrant._(
    this.session,
    this.app,
    this.channel,
    this.uid,
    this.token,
    this.expires,
    this.renew,
    this.role,
    this.publish,
  );
  final String session, app, channel, token, role;
  final int uid;
  final DateTime expires, renew;
  final bool publish;

  /// Open Mic sends no token while a Peer is alone in it. The audio starts when
  /// the next one joins.
  bool get waiting => token.isEmpty;
  factory TalkGrant.parse(Json data, {String? expected, DateTime? now}) {
    const invalid = TalkError('Your audio timed out. Try again.');
    String field(String name) {
      final v = data[name];
      if (v is! String || v.trim().isEmpty) throw invalid;
      return v.trim();
    }

    final session = segment(field('session_id')), role = field('role');
    final uid = data['rtc_uid'], allowed = data['can_publish_audio'];
    final expires = DateTime.tryParse(field('expires_at')),
        renew = DateTime.tryParse(field('renew_after'));
    if ((expected != null && session != expected) ||
        uid is! int ||
        uid <= 0 ||
        uid > 0xffffffff ||
        allowed is! bool ||
        !['host', 'speaker', 'moderator', 'listener'].contains(role) ||
        expires == null ||
        renew == null ||
        !expires.isUtc ||
        !renew.isUtc ||
        !expires.isAfter(now ?? DateTime.now()) ||
        !renew.isBefore(expires)) {
      throw invalid;
    }
    return TalkGrant._(
      session,
      field('app_id'),
      field('channel_name'),
      uid,
      data['agora_ready'] == false ? '' : field('token'),
      expires,
      renew,
      role,
      allowed,
    );
  }
  void verifyRenewal(TalkGrant next) {
    if (next.app != app ||
        next.session != session ||
        next.uid != uid ||
        next.channel != channel) {
      throw const TalkError('Your audio changed. Join the GD again.');
    }
  }
}
