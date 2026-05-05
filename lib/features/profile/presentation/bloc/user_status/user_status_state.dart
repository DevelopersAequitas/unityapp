import 'package:equatable/equatable.dart';

enum UserStatusStatus { initial, loading, loaded, error }

class UserStatusState extends Equatable {
  final UserStatusStatus status;
  final Map<String, bool> onlineUsers; // userId -> isOnline
  final String? errorMessage;

  const UserStatusState({
    this.status = UserStatusStatus.initial,
    this.onlineUsers = const {},
    this.errorMessage,
  });

  UserStatusState copyWith({
    UserStatusStatus? status,
    Map<String, bool>? onlineUsers,
    String? errorMessage,
  }) {
    return UserStatusState(
      status: status ?? this.status,
      onlineUsers: onlineUsers ?? this.onlineUsers,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, onlineUsers, errorMessage];
}
