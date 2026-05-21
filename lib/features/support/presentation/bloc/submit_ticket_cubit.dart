import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/services/support_service.dart';

part 'submit_ticket_state.dart';



class SubmitTicketCubit extends Cubit<SubmitTicketState> {
  final SupportService _service;

  SubmitTicketCubit(this._service) : super(SubmitTicketInitial());

  Future<void> submit(Map<String, dynamic> payload) async {
    emit(SubmitTicketLoading());
    try {
      final res = await _service.submitTicket(payload);
      emit(SubmitTicketSuccess(res));
    } catch (e) {
      emit(SubmitTicketError(e.toString()));
    }
  }

  void reset() {
    emit(SubmitTicketInitial());
  }
}
