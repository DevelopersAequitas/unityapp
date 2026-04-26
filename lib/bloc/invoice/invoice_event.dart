import 'package:equatable/equatable.dart';

abstract class InvoiceEvent extends Equatable {
  const InvoiceEvent();

  @override
  List<Object?> get props => [];
}

class FetchInvoicesEvent extends InvoiceEvent {
  const FetchInvoicesEvent();
}

class FetchInvoiceDetailEvent extends InvoiceEvent {
  final String invoiceId;
  const FetchInvoiceDetailEvent(this.invoiceId);

  @override
  List<Object?> get props => [invoiceId];
}

class DownloadInvoiceEvent extends InvoiceEvent {
  final String invoiceId;
  final String invoiceNumber;

  const DownloadInvoiceEvent({
    required this.invoiceId,
    required this.invoiceNumber,
  });

  @override
  List<Object?> get props => [invoiceId, invoiceNumber];
}
