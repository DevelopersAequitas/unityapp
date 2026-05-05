import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/domain/usecases/update_online_status_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_connections_online_status_usecase.dart';
import 'user_status_event.dart';
import 'user_status_state.dart';

class UserStatusBloc extends Bloc<UserStatusEvent, UserStatusState> {
  final UpdateOnlineStatusUseCase updateOnlineStatusUseCase;
  final GetConnectionsOnlineStatusUseCase getConnectionsOnlineStatusUseCase;
  Timer? _statusTimer;

  UserStatusBloc({
    required this.updateOnlineStatusUseCase,
    required this.getConnectionsOnlineStatusUseCase,
  }) : super(const UserStatusState()) {
    on<UpdateMyStatus>(_onUpdateMyStatus);
    on<FetchConnectionsStatus>(_onFetchConnectionsStatus);

    // Periodically fetch connections status
    _statusTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      add(const FetchConnectionsStatus());
    });
  }

  Future<void> _onUpdateMyStatus(
    UpdateMyStatus event,
    Emitter<UserStatusState> emit,
  ) async {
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
      for (final item in statuses) {
        final userId = item['user_id']?.toString();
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
    return super.close();
  }
}
