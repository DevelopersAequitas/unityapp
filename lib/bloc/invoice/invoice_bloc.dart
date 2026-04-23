import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/invoice/invoice_event.dart';
import 'package:unity/bloc/invoice/invoice_state.dart';
import 'package:unity/services/invoice_service.dart';

class InvoiceBloc extends Bloc<InvoiceEvent, InvoiceState> {
  final InvoiceService _invoiceService;

  InvoiceBloc({required InvoiceService invoiceService})
      : _invoiceService = invoiceService,
        super(InvoiceInitial()) {
    on<FetchInvoicesEvent>(_onFetchInvoices);
    on<FetchInvoiceDetailEvent>(_onFetchInvoiceDetail);
    on<DownloadInvoiceEvent>(_onDownloadInvoice);
  }

  Future<void> _onFetchInvoices(
    FetchInvoicesEvent event,
    Emitter<InvoiceState> emit,
  ) async {
    emit(InvoiceLoading());
    try {
      final invoices = await _invoiceService.getAllInvoices();
      emit(InvoicesLoaded(invoices));
    } catch (e) {
      emit(InvoiceError(e.toString()));
    }
  }

  Future<void> _onFetchInvoiceDetail(
    FetchInvoiceDetailEvent event,
    Emitter<InvoiceState> emit,
  ) async {
    emit(InvoiceLoading());
    try {
      final detail = await _invoiceService.getInvoiceDetail(event.invoiceId);
      emit(InvoiceDetailLoaded(detail));
    } catch (e) {
      emit(InvoiceError(e.toString()));
    }
  }

  Future<void> _onDownloadInvoice(
    DownloadInvoiceEvent event,
    Emitter<InvoiceState> emit,
  ) async {
    // We emit DownloadInProgress but we should keep the background data if we're on a detail screen
    // However, Bloc transitions are usually exclusive. 
    // To avoid flashing, we can check if current state is InvoiceDetailLoaded
    final currentState = state;
    emit(DownloadInProgress());
    
    try {
      final fileName = 'Invoice_${event.invoiceNumber}.pdf';
      final path = await _invoiceService.downloadInvoicePdf(event.invoiceId, fileName);
      emit(DownloadComplete(path: path, fileName: fileName));
      
      // After success, we might want to restore the previous state so the UI doesn't stay "Complete"
      if (currentState is InvoiceDetailLoaded) {
        emit(currentState);
      }
    } catch (e) {
      emit(InvoiceError(e.toString()));
      // Restore previous state if it was loaded
      if (currentState is InvoiceDetailLoaded) {
        emit(currentState);
      }
    }
  }
}
