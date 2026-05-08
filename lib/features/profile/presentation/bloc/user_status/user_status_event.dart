import 'package:equatable/equatable.dart';

abstract class UserStatusEvent extends Equatable {
  const UserStatusEvent();

  @override
  List<Object?> get props => [];
}

class UpdateMyStatus extends UserStatusEvent {
  final bool isOnline;
  const UpdateMyStatus({required this.isOnline});

  @override
  List<Object?> get props => [isOnline];
}

class FetchConnectionsStatus extends UserStatusEvent {
  const FetchConnectionsStatus();
}
