class Invoice {
  final String invoiceId;
  final String invoiceNumber;
  final String? date;
  final String? dueDate;
  final String status;
  final String currencyCode;
  final double total;
  final double balance;
  final String customerName;
  final String? subscriptionId;
  final String? invoiceUrl;
  final String? pdfUrl;
  final String createdTime;

  Invoice({
    required this.invoiceId,
    required this.invoiceNumber,
    this.date,
    this.dueDate,
    required this.status,
    required this.currencyCode,
    required this.total,
    required this.balance,
    required this.customerName,
    this.subscriptionId,
    this.invoiceUrl,
    this.pdfUrl,
    required this.createdTime,
  });

  factory Invoice.fromJson(Map<String, dynamic> json) {
    final invId = (json['id'] ?? json['invoice_id'] ?? '').toString();
    final invNum = (json['invoice_number'] ?? '').toString();
    final dateStr = (json['invoice_date'] ?? json['date'] ?? '').toString();
    final statusStr = (json['payment_status'] ?? json['status'] ?? '').toString();
    final totalVal = (json['total_amount'] ?? json['total'] ?? 0);
    final totalNum = (totalVal is num) ? totalVal.toDouble() : double.tryParse(totalVal.toString()) ?? 0.0;
    final balVal = (json['balance'] ?? 0);
    final balNum = (balVal is num) ? balVal.toDouble() : double.tryParse(balVal.toString()) ?? 0.0;

    return Invoice(
      invoiceId: invId,
      invoiceNumber: invNum,
      date: dateStr.isNotEmpty ? dateStr : null,
      dueDate: json['due_date']?.toString(),
      status: statusStr,
      currencyCode: json['currency_code']?.toString() ?? 'INR',
      total: totalNum,
      balance: balNum,
      customerName: json['customer_name']?.toString() ?? json['plan_name']?.toString() ?? '',
      subscriptionId: json['subscription_id']?.toString(),
      invoiceUrl: json['download_url']?.toString() ?? json['invoice_url']?.toString(),
      pdfUrl: json['pdf_url']?.toString() ?? json['download_url']?.toString(),
      createdTime: json['created_time']?.toString() ?? json['paid_at']?.toString() ?? dateStr,
    );
  }
}

class InvoiceDetail extends Invoice {
  final String? paymentStatus;
  final String? customerId;
  final BillingAddress? billingAddress;
  final List<dynamic>? lineItems;
  final double subtotal;
  final double tax;
  final String? notes;
  final String? terms;
  final String? downloadPdfUrl;
  final String? lastPaymentDate;

  InvoiceDetail({
    required super.invoiceId,
    required super.invoiceNumber,
    super.date,
    super.dueDate,
    required super.status,
    required super.currencyCode,
    required super.total,
    required super.balance,
    required super.customerName,
    super.subscriptionId,
    super.invoiceUrl,
    super.pdfUrl,
    required super.createdTime,
    this.paymentStatus,
    this.customerId,
    this.billingAddress,
    this.lineItems,
    required this.subtotal,
    required this.tax,
    this.notes,
    this.terms,
    this.downloadPdfUrl,
    this.lastPaymentDate,
  });

  factory InvoiceDetail.fromJson(Map<String, dynamic> json) {
    return InvoiceDetail(
      invoiceId: json['invoice_id'] ?? '',
      invoiceNumber: json['invoice_number'] ?? '',
      date: json['date'],
      dueDate: json['due_date'],
      status: json['status'] ?? '',
      paymentStatus: json['payment_status'],
      currencyCode: json['currency_code'] ?? 'INR',
      customerName: json['customer_name'] ?? '',
      customerId: json['customer_id'],
      subscriptionId: json['subscription_id'],
      billingAddress: json['billing_address'] != null
          ? BillingAddress.fromJson(json['billing_address'])
          : null,
      lineItems: json['line_items'] ?? [],
      subtotal: (json['subtotal'] ?? 0).toDouble(),
      tax: (json['tax'] ?? 0).toDouble(),
      total: (json['total'] ?? 0).toDouble(),
      balance: (json['balance'] ?? 0).toDouble(),
      notes: json['notes'],
      terms: json['terms'],
      invoiceUrl: json['invoice_url'],
      pdfUrl: json['pdf_url'],
      downloadPdfUrl: json['download_pdf_url'],
      createdTime: json['created_time'] ?? '',
      lastPaymentDate: json['last_payment_date'],
    );
  }
}

class BillingAddress {
  final String attention;
  final String address;
  final String street2;
  final String city;
  final String state;
  final String zip;
  final String country;

  BillingAddress({
    required this.attention,
    required this.address,
    required this.street2,
    required this.city,
    required this.state,
    required this.zip,
    required this.country,
  });

  factory BillingAddress.fromJson(Map<String, dynamic> json) {
    return BillingAddress(
      attention: json['attention'] ?? '',
      address: json['address'] ?? '',
      street2: json['street2'] ?? '',
      city: json['city'] ?? '',
      state: json['state'] ?? '',
      zip: json['zip'] ?? '',
      country: json['country'] ?? '',
    );
  }

  String get fullAddress {
    List<String> parts = [];
    if (address.isNotEmpty) parts.add(address);
    if (street2.isNotEmpty) parts.add(street2);
    if (city.isNotEmpty) parts.add(city);
    if (state.isNotEmpty) parts.add(state);
    if (zip.isNotEmpty) parts.add(zip);
    if (country.isNotEmpty) parts.add(country);
    return parts.join(', ');
  }
}
