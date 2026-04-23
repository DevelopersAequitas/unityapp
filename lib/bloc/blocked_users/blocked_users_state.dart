part of 'blocked_users_bloc.dart';

abstract class BlockedUsersState extends Equatable {
  const BlockedUsersState();
  
  @override
  List<Object?> get props => [];
}

class BlockedUsersInitial extends BlockedUsersState {}

class BlockedUsersLoading extends BlockedUsersState {}

class BlockedUsersLoaded extends BlockedUsersState {
  final List<dynamic> blockedPeers;
  const BlockedUsersLoaded(this.blockedPeers);

  @override
  List<Object?> get props => [blockedPeers];
}

class BlockedUsersError extends BlockedUsersState {
  final String message;
  const BlockedUsersError(this.message);

  @override
  List<Object?> get props => [message];
}

class UnblockingInProgress extends BlockedUsersState {
  final String peerId;
  const UnblockingInProgress(this.peerId);

  @override
  List<Object?> get props => [peerId];
}

class UnblockSuccess extends BlockedUsersState {
  final String name;
  const UnblockSuccess(this.name);

  @override
  List<Object?> get props => [name];
}
