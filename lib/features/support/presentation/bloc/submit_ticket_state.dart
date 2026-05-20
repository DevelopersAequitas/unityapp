part of 'submit_ticket_cubit.dart';

abstract class SubmitTicketState {}

class SubmitTicketInitial extends SubmitTicketState {}
class SubmitTicketLoading extends SubmitTicketState {}
class SubmitTicketSuccess extends SubmitTicketState {
  final Map<String, dynamic> data;
  SubmitTicketSuccess(this.data);
}
class SubmitTicketError extends SubmitTicketState {
  final String message;
  SubmitTicketError(this.message);
}
