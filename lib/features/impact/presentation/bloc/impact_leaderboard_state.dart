import 'package:equatable/equatable.dart';
import 'package:unity/features/impact/domain/entities/impact_member.dart';

abstract class ImpactLeaderboardState extends Equatable {
  @override
  List<Object?> get props => [];
}

class ImpactLeaderboardInitial extends ImpactLeaderboardState {}
class ImpactLeaderboardLoading extends ImpactLeaderboardState {}
class ImpactLeaderboardLoaded extends ImpactLeaderboardState {
  final List<ImpactMember> members;
  ImpactLeaderboardLoaded(this.members);
  @override
  List<Object?> get props => [members];
}
class ImpactLeaderboardError extends ImpactLeaderboardState {
  final String message;
  ImpactLeaderboardError(this.message);
  @override
  List<Object?> get props => [message];
}
