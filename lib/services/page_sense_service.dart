// PageSense integration removed. Provide no-op stubs so callers remain unchanged.

class PageSenseService {
  static Future<void> addUserInfo({
    required String email,
    String? firstName,
    String? phone,
  }) async {
    // No-op
    return;
  }

  static Future<void> addEvent(String eventName, {Map<String, dynamic>? attributes}) async {
    // No-op
    return;
  }
}
