import 'package:equatable/equatable.dart';
import '../../../peers/domain/entities/peer_entity.dart';

enum PeerSearchStatus { initial, loading, success, error }

class PeerSearchState extends Equatable {
  const PeerSearchState({
    this.status = PeerSearchStatus.initial,
    this.query = '',
    this.results = const [],
    this.notice,
  });
  final PeerSearchStatus status;
  final String query;
  final List<PeerEntity> results;

  /// Why nobody can be shown, when it is not a failed search.
  final String? notice;

  bool get isSearching => status == PeerSearchStatus.loading;
  bool get hasFailed => status == PeerSearchStatus.error;

  @override
  List<Object?> get props => [status, query, results, notice];
}
