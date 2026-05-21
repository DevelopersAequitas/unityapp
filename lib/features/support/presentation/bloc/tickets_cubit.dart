import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/services/support_service.dart';

part 'tickets_state.dart';

class TicketsCubit extends Cubit<TicketsState> {
  final SupportService _service;

  TicketsCubit(this._service) : super(TicketsInitial());

  Future<void> loadTickets() async {
    emit(TicketsLoading());
    try {
      final res = await _service.getTickets();
      emit(TicketsSuccess(res));
    } catch (e) {
      emit(TicketsError(e.toString()));
    }
  }
}
