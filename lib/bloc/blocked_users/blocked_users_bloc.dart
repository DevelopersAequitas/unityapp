import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:unity/services/peer_service.dart';

part 'blocked_users_event.dart';
part 'blocked_users_state.dart';

class BlockedUsersBloc extends Bloc<BlockedUsersEvent, BlockedUsersState> {
  final PeerService _peerService;

  BlockedUsersBloc({required PeerService peerService})
      : _peerService = peerService,
        super(BlockedUsersInitial()) {
    on<FetchBlockedUsers>(_onFetchBlockedUsers);
    on<UnblockUser>(_onUnblockUser);
  }

  Future<void> _onFetchBlockedUsers(
    FetchBlockedUsers event,
    Emitter<BlockedUsersState> emit,
  ) async {
    emit(BlockedUsersLoading());
    try {
      final peers = await _peerService.getBlockedPeers();
      emit(BlockedUsersLoaded(peers));
    } catch (e) {
      emit(BlockedUsersError(e.toString()));
    }
  }

  Future<void> _onUnblockUser(
    UnblockUser event,
    Emitter<BlockedUsersState> emit,
  ) async {
    final currentState = state;
    if (currentState is! BlockedUsersLoaded) return;

    final currentPeers = List<dynamic>.from(currentState.blockedPeers);
    emit(UnblockingInProgress(event.peerId));

    try {
      final success = await _peerService.unblockPeer(event.peerId);
      if (success) {
        currentPeers.removeWhere((p) => p['id'] == event.peerId);
        emit(UnblockSuccess(event.name));
        emit(BlockedUsersLoaded(currentPeers));
      } else {
        emit(const BlockedUsersError('Failed to unblock user'));
        emit(BlockedUsersLoaded(currentPeers));
      }
    } catch (e) {
      emit(BlockedUsersError(e.toString()));
      emit(BlockedUsersLoaded(currentPeers));
    }
  }
}
