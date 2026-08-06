import 'package:unity/models/pagination_model.dart';
import '../entities/notification_item.dart';

abstract class NotificationRepository {
  Future<PaginatedResponse<NotificationItem>> getNotifications({
    int page = 1,
    int limit = 20,
  });
  Future<void> markAsRead(String id);
  Future<void> markAllAsRead();
  Future<void> clearAll();
}
