import 'dart:convert';
import 'package:unity/models/invoice.dart';
import 'package:unity/services/api_service.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'dart:io';

class InvoiceService {
  final ApiService _apiService = ApiService();

  Future<List<Invoice>> getAllInvoices() async {
    try {
      final response = await _apiService.get('/billing/invoices');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final List<dynamic> items = data['data']['items'] ?? [];
          return items.map((item) => Invoice.fromJson(item)).toList();
        } else {
          throw Exception(data['message'] ?? 'Failed to load invoices');
        }
      } else {
        throw Exception(_apiService.extractErrorMessage(response));
      }
    } catch (e) {
      throw Exception('Failed to load invoices: $e');
    }
  }

  Future<InvoiceDetail> getInvoiceDetail(String invoiceId) async {
    try {
      final response = await _apiService.get('/billing/invoices/$invoiceId');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return InvoiceDetail.fromJson(data['data']);
        } else {
          throw Exception(data['message'] ?? 'Failed to load invoice details');
        }
      } else {
        throw Exception(_apiService.extractErrorMessage(response));
      }
    } catch (e) {
      throw Exception('Failed to load invoice details: $e');
    }
  }

  String getInvoicePdfUrl(String invoiceId) {
    return '${ApiService.baseUrl}/billing/invoices/$invoiceId/pdf';
  }

  Future<String> downloadInvoicePdf(String invoiceId, String fileName) async {
    try {
      final token = await _apiService.getToken();
      final url = getInvoicePdfUrl(invoiceId);
      
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/pdf',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Download failed (${response.statusCode})');
      }

      Directory? downloadsDir;
      if (Platform.isAndroid) {
        downloadsDir = Directory('/storage/emulated/0/Download');
        if (!await downloadsDir.exists()) {
          downloadsDir = await getExternalStorageDirectory();
        }
      } else if (Platform.isIOS) {
        downloadsDir = await getApplicationDocumentsDirectory();
      } else {
        downloadsDir = await getDownloadsDirectory();
      }

      if (downloadsDir == null) {
        throw Exception('Could not access device download folder');
      }

      final sanitizedFileName = fileName.replaceAll('/', '_');
      final filePath = '${downloadsDir.path}/$sanitizedFileName';
      final file = File(filePath);
      await file.writeAsBytes(response.bodyBytes);
      
      return filePath;
    } catch (e) {
      throw Exception('Download failed: $e');
    }
  }
}
