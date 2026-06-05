import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/invoice/invoice_bloc.dart';
import 'package:unity/bloc/invoice/invoice_event.dart';
import 'package:unity/bloc/invoice/invoice_state.dart';
import 'package:unity/models/invoice.dart';
import 'package:unity/services/invoice_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/invoice_widgets/index.dart'; // New modular widgets
import 'package:share_plus/share_plus.dart';

class InvoiceDetailScreen extends StatelessWidget {
  final String invoiceId;

  const InvoiceDetailScreen({super.key, required this.invoiceId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => InvoiceBloc(invoiceService: InvoiceService())
        ..add(FetchInvoiceDetailEvent(invoiceId)),
      child: Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: SharedAppBar(
          backgroundColor: AppColor.background,
          elevation: 0,
          title: Text(
            'Invoice Details',
            style: AppTypography.title.copyWith(color: AppColor.textHeading),
          ),
        ),
        body: BlocListener<InvoiceBloc, InvoiceState>(
          listener: (context, state) {
            if (state is DownloadInProgress) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Downloading to Downloads folder...'), duration: Duration(seconds: 1)),
              );
            } else if (state is DownloadComplete) {
              _showDownloadSuccess(context, state.fileName, state.path);
            } else if (state is InvoiceError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.message), backgroundColor: Colors.red),
              );
            }
          },
          child: BlocBuilder<InvoiceBloc, InvoiceState>(
            // We don't want to rebuild the main content view when downloading
            buildWhen: (previous, current) => current is! DownloadInProgress && current is! DownloadComplete,
            builder: (context, state) {
              if (state is InvoiceLoading) {
                return const InvoiceDetailShimmer();
              } else if (state is InvoiceDetailLoaded) {
                return _InvoiceDetailContentView(invoice: state.invoiceDetail);
              } else if (state is InvoiceError) {
                return InvoiceDetailErrorView(
                  invoiceId: invoiceId,
                  onRetry: () => context.read<InvoiceBloc>().add(FetchInvoiceDetailEvent(invoiceId)),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
        bottomNavigationBar: const DownloadButtonBar(),
      ),
    );
  }

  void _showDownloadSuccess(BuildContext context, String fileName, String path) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('✅ Successfully stored in Downloads:'),
            Text(fileName, style: const TextStyle(fontSize: 10, color: Colors.white70)),
          ],
        ),
        backgroundColor: Colors.green.shade700,
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'OPEN',
          textColor: Colors.white,
          onPressed: () => SharePlus.instance.share(ShareParams(files: [XFile(path)])),
        ),
      ),
    );
  }
}

/// The main content of the invoice detail screen
class _InvoiceDetailContentView extends StatelessWidget {
  final InvoiceDetail invoice;
  const _InvoiceDetailContentView({required this.invoice});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InvoiceHeaderCard(invoice: invoice),
          const SizedBox(height: 20),
          
          InvoiceDetailSection(
            title: 'Billing Information',
            children: [
              InvoiceDetailRow(label: 'Customer', value: invoice.customerName),
              if (invoice.billingAddress != null)
                InvoiceDetailRow(label: 'Address', value: invoice.billingAddress!.fullAddress),
              InvoiceDetailRow(label: 'Due Date', value: invoice.dueDate ?? 'N/A'),
            ],
          ),
          
          const SizedBox(height: 20),
          
          InvoiceDetailSection(
            title: 'Payment Summary',
            children: [
              InvoiceDetailRow(label: 'Subtotal', value: '${invoice.currencyCode} ${invoice.subtotal.toStringAsFixed(2)}'),
              InvoiceDetailRow(label: 'Tax', value: '${invoice.currencyCode} ${invoice.tax.toStringAsFixed(2)}'),
              const Divider(),
              InvoiceDetailRow(label: 'Total', value: '${invoice.currencyCode} ${invoice.total.toStringAsFixed(2)}', isBold: true),
            ],
          ),
          
          const SizedBox(height: 20),
          
          if (invoice.notes != null && invoice.notes!.isNotEmpty)
            InvoiceDetailSection(title: 'Notes', children: [Text(invoice.notes!, style: AppTypography.bodySmall)]),
            
          const SizedBox(height: 20),
          
          if (invoice.terms != null && invoice.terms!.isNotEmpty)
            InvoiceDetailSection(title: 'Terms & Conditions', children: [Text(invoice.terms!, style: AppTypography.bodySmall)]),

          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
