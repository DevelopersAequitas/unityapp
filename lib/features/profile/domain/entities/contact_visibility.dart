import 'profile_entity.dart';

String maskContactEmail(String email) {
  final parts = email.split('@');
  if (parts.length != 2 || parts.first.isEmpty || parts.last.isEmpty) {
    return '***';
  }
  final user = parts.first;
  final masked = user.length <= 2
      ? '${user[0]}*'
      : '${user[0]}***${user[user.length - 1]}';
  return '$masked@${parts.last}';
}

String maskContactPhone(String phone) {
  final number = phone.replaceAll(RegExp(r'\s+'), '');
  if (number.length <= 6) return '*' * number.length;
  final prefix = number.startsWith('+') ? 3 : 2;
  return number.substring(0, prefix) +
      '*' * (number.length - prefix - 3) +
      number.substring(number.length - 3);
}

enum ContactVisibility {
  everyone(
    'everyone',
    'Everyone',
    'All Peers can see your phone number and email.',
  ),
  connected(
    'connected_only',
    'Connected Only',
    'Only Peers you are connected with.',
  ),
  hidden('hidden', 'Hidden', 'No other Peer can see your contact details.');

  const ContactVisibility(this.value, this.label, this.description);
  final String value;
  final String label;
  final String description;

  static ContactVisibility parse(String? raw) =>
      switch (raw?.trim().toLowerCase()) {
        'everyone' || 'public' || 'anyone' => everyone,
        'connected_only' ||
        'connections' ||
        'connections_only' ||
        'connected' ||
        'contacts' ||
        'contact_only' ||
        'contacts_only' => connected,
        null || '' => everyone,
        _ => hidden,
      };
}

extension ProfileContactAccess on ProfileEntity {
  bool get connectedToViewer => const {
    'connected',
    'approved',
    'accepted',
    'is_connected',
  }.contains(connectionStatus.trim().toLowerCase());

  String get peerLocation => [if (connectedToViewer) city?.name, state, country]
      .whereType<String>()
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .join(', ');

  bool allowsContact(ProfileEntity? viewer) {
    if (isBlocked || isBlockedByMe || isBlockedByPeer) return false;
    if (id.isNotEmpty && viewer?.id == id) return true;
    return switch (ContactVisibility.parse(contactVisibility)) {
      ContactVisibility.everyone => true,
      ContactVisibility.connected => connectedToViewer,
      ContactVisibility.hidden => false,
    };
  }
}
