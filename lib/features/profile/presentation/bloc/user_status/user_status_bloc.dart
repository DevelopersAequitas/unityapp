import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/domain/usecases/update_online_status_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_connections_online_status_usecase.dart';
import 'user_status_event.dart';
import 'user_status_state.dart';
import 'package:unity/services/auth_storage.dart';

class UserStatusBloc extends Bloc<UserStatusEvent, UserStatusState> with WidgetsBindingObserver {
  final UpdateOnlineStatusUseCase updateOnlineStatusUseCase;
  final GetConnectionsOnlineStatusUseCase getConnectionsOnlineStatusUseCase;
  final AuthStorage _authStorage = AuthStorage();
  Timer? _statusTimer;
  String? _myUserId;

  UserStatusBloc({
    required this.updateOnlineStatusUseCase,
    required this.getConnectionsOnlineStatusUseCase,
  }) : super(const UserStatusState()) {
    on<UpdateMyStatus>(_onUpdateMyStatus);
    on<FetchConnectionsStatus>(_onFetchConnectionsStatus);

    // Periodically fetch connections status
    _statusTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      add(const FetchConnectionsStatus());
    });
    
    // Initialize current user ID
    _initMyUserId();
    
    // Register lifecycle observer
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      add(const UpdateMyStatus(isOnline: true));
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      add(const UpdateMyStatus(isOnline: false));
    }
  }

  Future<void> _initMyUserId() async {
    _myUserId = await _authStorage.getUserId();
    // ignore: invalid_use_of_visible_for_testing_member
    emit(state.copyWith(myUserId: _myUserId));
  }

  Future<void> _onUpdateMyStatus(
    UpdateMyStatus event,
    Emitter<UserStatusState> emit,
  ) async {
    // Update locally for instant UI feedback
    if (_myUserId != null) {
      final updatedMap = Map<String, bool>.from(state.onlineUsers);
      updatedMap[_myUserId!] = event.isOnline;
      emit(state.copyWith(onlineUsers: updatedMap));
    }

    try {
      await updateOnlineStatusUseCase(event.isOnline);
    } catch (e) {
      // Background status updates are best-effort
    }
  }

  Future<void> _onFetchConnectionsStatus(
    FetchConnectionsStatus event,
    Emitter<UserStatusState> emit,
  ) async {
    // emit(state.copyWith(status: UserStatusStatus.loading)); // Don't show loading for periodic updates
    try {
      final statuses = await getConnectionsOnlineStatusUseCase();
      final Map<String, bool> onlineMap = {};
      
      // Keep current user's status if we have it
      if (_myUserId != null && state.onlineUsers.containsKey(_myUserId)) {
        onlineMap[_myUserId!] = state.onlineUsers[_myUserId!]!;
      }

      for (final item in statuses) {
        final userId = item['user_id']?.toString();
        // Fallback to false if is_online is null/missing (old users)
        final isOnline = item['is_online'] == true;
        if (userId != null) {
          onlineMap[userId] = isOnline;
        }
      }
      emit(state.copyWith(
        status: UserStatusStatus.loaded,
        onlineUsers: onlineMap,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: UserStatusStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }

  @override
  Future<void> close() {
    _statusTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    return super.close();
  }
}
