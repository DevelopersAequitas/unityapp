import 'package:equatable/equatable.dart';

abstract class NotificationEvent extends Equatable {
  const NotificationEvent();
  @override
  List<Object?> get props => [];
}

class FetchNotificationsEvent extends NotificationEvent {
  final bool isRefresh;
  const FetchNotificationsEvent({this.isRefresh = false});
  @override
  List<Object?> get props => [isRefresh];
}

class LoadMoreNotificationsEvent extends NotificationEvent {
  const LoadMoreNotificationsEvent();
}

class MarkNotificationAsReadEvent extends NotificationEvent {
  final String id;
  const MarkNotificationAsReadEvent(this.id);
  @override
  List<Object?> get props => [id];
}

class ClearAllNotificationsEvent extends NotificationEvent {}

class MarkAllNotificationsAsReadEvent extends NotificationEvent {}

class MarkNotificationsByChatIdEvent extends NotificationEvent {
  final String chatId;
  const MarkNotificationsByChatIdEvent(this.chatId);
  @override
  List<Object?> get props => [chatId];
}
