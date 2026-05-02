import 'package:equatable/equatable.dart';
import 'package:unity/models/profile_model.dart';

class HomeState extends Equatable {
  final int connectionRequestsCount;
  final int meetingRequestsCount;
  final int chatUnreadCount;
  final int unreadNotificationsCount;
  final int totalImpactCount;
  final UserProfile? profile;
  final bool isLoading;

  const HomeState({
    this.connectionRequestsCount = 0,
    this.meetingRequestsCount = 0,
    this.chatUnreadCount = 0,
    this.unreadNotificationsCount = 0,
    this.totalImpactCount = 0,
    this.profile,
    this.isLoading = false,
  });

  HomeState copyWith({
    int? connectionRequestsCount,
    int? meetingRequestsCount,
    int? chatUnreadCount,
    int? unreadNotificationsCount,
    int? totalImpactCount,
    UserProfile? profile,
    bool? isLoading,
  }) {
    return HomeState(
      connectionRequestsCount:
          connectionRequestsCount ?? this.connectionRequestsCount,
      meetingRequestsCount: meetingRequestsCount ?? this.meetingRequestsCount,
      chatUnreadCount: chatUnreadCount ?? this.chatUnreadCount,
      unreadNotificationsCount:
          unreadNotificationsCount ?? this.unreadNotificationsCount,
      totalImpactCount: totalImpactCount ?? this.totalImpactCount,
      profile: profile ?? this.profile,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  List<Object?> get props => [
        connectionRequestsCount,
        meetingRequestsCount,
        chatUnreadCount,
        unreadNotificationsCount,
        totalImpactCount,
        profile,
        isLoading,
      ];
}
