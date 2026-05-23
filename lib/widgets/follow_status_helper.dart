class FollowStatusHelper {
  static bool isFollowing(String? status) {
    if (status == null) return false;
    final s = status.toLowerCase();
    return s == 'following' || s == 'pending' || s == 'requested';
  }

  static bool isPending(String? status) {
    if (status == null) return false;
    final s = status.toLowerCase();
    return s == 'pending' || s == 'requested';
  }
}
