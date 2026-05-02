import '../entities/notification_item.dart';
import '../repositories/notification_repository.dart';

class GetNotificationsUseCase {
  final NotificationRepository repository;
  GetNotificationsUseCase(this.repository);

  Future<List<NotificationItem>> execute() {
    return repository.getNotifications();
  }
}

class MarkNotificationAsReadUseCase {
  final NotificationRepository repository;
  MarkNotificationAsReadUseCase(this.repository);

  Future<void> execute(String id) {
    return repository.markAsRead(id);
  }
}

class ClearAllNotificationsUseCase {
  final NotificationRepository repository;
  ClearAllNotificationsUseCase(this.repository);

  Future<void> execute() {
    return repository.clearAll();
  }
}

class MarkAllNotificationsAsReadUseCase {
  final NotificationRepository repository;
  MarkAllNotificationsAsReadUseCase(this.repository);

  Future<void> execute() {
    return repository.markAllAsRead();
  }
}
