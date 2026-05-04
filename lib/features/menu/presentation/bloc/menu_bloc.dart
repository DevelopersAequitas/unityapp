import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/menu/presentation/bloc/menu_event.dart';
import 'package:unity/features/menu/presentation/bloc/menu_state.dart';
import 'package:unity/services/p2p_meeting_service.dart';

class MenuBloc extends Bloc<MenuEvent, MenuState> {
  final P2PMeetingService _meetingService = P2PMeetingService();

  MenuBloc() : super(MenuInitial()) {
    on<LoadMenuData>(_onLoadMenuData);
    on<RefreshMeetingCount>(_onRefreshMeetingCount);
  }

  Future<void> _onLoadMenuData(LoadMenuData event, Emitter<MenuState> emit) async {
    emit(MenuLoading());
    try {
      final count = await _meetingService.getPendingMeetingCount();
      emit(MenuLoaded(meetingRequestsCount: count));
    } catch (e) {
      emit(MenuError(e.toString()));
    }
  }

  Future<void> _onRefreshMeetingCount(RefreshMeetingCount event, Emitter<MenuState> emit) async {
    try {
      final count = await _meetingService.getPendingMeetingCount();
      if (state is MenuLoaded) {
        emit((state as MenuLoaded).copyWith(meetingRequestsCount: count));
      } else {
        emit(MenuLoaded(meetingRequestsCount: count));
      }
    } catch (_) {}
  }
}

extension MenuLoadedExtension on MenuLoaded {
  MenuLoaded copyWith({int? meetingRequestsCount}) {
    return MenuLoaded(
      meetingRequestsCount: meetingRequestsCount ?? this.meetingRequestsCount,
    );
  }
}
