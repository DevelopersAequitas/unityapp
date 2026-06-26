import 'package:equatable/equatable.dart';

abstract class AdsEvent extends Equatable {
  const AdsEvent();

  @override
  List<Object?> get props => [];
}

class FetchAdsEvent extends AdsEvent {
  final bool forceRefresh;

  const FetchAdsEvent({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}
