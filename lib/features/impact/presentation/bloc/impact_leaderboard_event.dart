import 'package:equatable/equatable.dart';

abstract class ImpactLeaderboardEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class FetchImpactLeaderboard extends ImpactLeaderboardEvent {
  final bool isSilent;
  FetchImpactLeaderboard({this.isSilent = false});

  @override
  List<Object?> get props => [isSilent];
}
