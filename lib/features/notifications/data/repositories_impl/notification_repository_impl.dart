import 'package:unity/models/pagination_model.dart';
import '../../domain/entities/notification_item.dart';
import '../../domain/repositories/notification_repository.dart';
import '../datasources/notification_remote_data_source.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  final NotificationRemoteDataSource remoteDataSource;
  NotificationRepositoryImpl(this.remoteDataSource);

  @override
  Future<PaginatedResponse<NotificationItem>> getNotifications({
    int page = 1,
    int limit = 20,
  }) async {
    final response = await remoteDataSource.getNotifications(
      page: page,
      limit: limit,
    );
    return PaginatedResponse<NotificationItem>(
      items: response.items,
      pagination: response.pagination,
      success: response.success,
      message: response.message,
    );
  }

  @override
  Future<void> markAsRead(String id) {
    return remoteDataSource.markAsRead(id);
  }

  @override
  Future<void> markAllAsRead() {
    return remoteDataSource.markAllAsRead();
  }

  @override
  Future<void> clearAll() {
    return remoteDataSource.clearAll();
  }
}
