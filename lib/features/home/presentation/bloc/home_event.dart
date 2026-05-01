import 'package:equatable/equatable.dart';

abstract class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

class FetchHomeStats extends HomeEvent {
  final bool silent;
  const FetchHomeStats({this.silent = false});

  @override
  List<Object?> get props => [silent];
}

class UpdateHomeStats extends HomeEvent {
  final int? connectionRequestsCount;
  final int? meetingRequestsCount;
  final int? chatUnreadCount;
  final int? unreadNotificationsCount;
  final int? totalImpactCount;

  const UpdateHomeStats({
    this.connectionRequestsCount,
    this.meetingRequestsCount,
    this.chatUnreadCount,
    this.unreadNotificationsCount,
    this.totalImpactCount,
  });

  @override
  List<Object?> get props => [
        connectionRequestsCount,
        meetingRequestsCount,
        chatUnreadCount,
        unreadNotificationsCount,
        totalImpactCount,
      ];
}

class StartAutoRefresh extends HomeEvent {
  const StartAutoRefresh();
}

class StopAutoRefresh extends HomeEvent {
  const StopAutoRefresh();
}

class IncrementChatCount extends HomeEvent {
  const IncrementChatCount();
}

class IncrementNotificationCount extends HomeEvent {
  const IncrementNotificationCount();
}

class IncrementMeetingCount extends HomeEvent {
  const IncrementMeetingCount();
}

class IncrementConnectionCount extends HomeEvent {
  const IncrementConnectionCount();
}

class RefreshHomeStatsEvent extends HomeEvent {
  const RefreshHomeStatsEvent();
}
