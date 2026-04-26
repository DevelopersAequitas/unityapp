import 'package:equatable/equatable.dart';
import 'package:unity/models/invoice.dart';

abstract class InvoiceState extends Equatable {
  const InvoiceState();

  @override
  List<Object?> get props => [];
}

class InvoiceInitial extends InvoiceState {}

class InvoiceLoading extends InvoiceState {}

class InvoicesLoaded extends InvoiceState {
  final List<Invoice> invoices;
  const InvoicesLoaded(this.invoices);

  @override
  List<Object?> get props => [invoices];
}

class InvoiceDetailLoaded extends InvoiceState {
  final InvoiceDetail invoiceDetail;
  const InvoiceDetailLoaded(this.invoiceDetail);

  @override
  List<Object?> get props => [invoiceDetail];
}

class InvoiceError extends InvoiceState {
  final String message;
  const InvoiceError(this.message);

  @override
  List<Object?> get props => [message];
}

class DownloadInProgress extends InvoiceState {}

class DownloadComplete extends InvoiceState {
  final String path;
  final String fileName;
  const DownloadComplete({required this.path, required this.fileName});

  @override
  List<Object?> get props => [path, fileName];
}
