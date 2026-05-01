abstract class HomeRepository {
  Future<int> getConnectionRequestsCount();
  Future<int> getPendingMeetingCount();
  Future<int> getChatUnreadCount();
  Future<int> getUnreadNotificationsCount();
  Future<int> getTotalImpactCount();
  Future<Map<String, dynamic>> getProfile();
}
