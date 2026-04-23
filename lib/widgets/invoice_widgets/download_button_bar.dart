import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/invoice/invoice_bloc.dart';
import 'package:unity/bloc/invoice/invoice_event.dart';
import 'package:unity/bloc/invoice/invoice_state.dart';
import 'package:unity/theme/color/app_color.dart';

class DownloadButtonBar extends StatelessWidget {
  const DownloadButtonBar({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<InvoiceBloc, InvoiceState>(
      buildWhen: (p, c) => c is InvoiceDetailLoaded || c is DownloadInProgress,
      builder: (context, state) {
        if (state is InvoiceDetailLoaded || state is DownloadInProgress) {
          final invoice = state is InvoiceDetailLoaded ? state.invoiceDetail : null;
          final isLoading = state is DownloadInProgress;

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: isLoading
                      ? null
                      : () => context.read<InvoiceBloc>().add(
                            DownloadInvoiceEvent(
                              invoiceId: invoice!.invoiceId,
                              invoiceNumber: invoice.invoiceNumber,
                            ),
                          ),
                  icon: isLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.download_rounded, color: Colors.white),
                  label: Text(
                    isLoading ? 'Downloading...' : 'Download & Save Invoice',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 4,
                  ),
                ),
              ),
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}
