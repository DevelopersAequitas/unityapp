import '../../../../core/utils/app_date_formatter.dart';
import '../../domain/entities/event_registration_entity.dart';

class EventRegistrationModel extends EventRegistrationEntity {
  const EventRegistrationModel({
    required super.registrationId,
    super.eventId,
    super.occurrenceId,
    super.eventTitle,
    super.isSpeedNetworking,
    super.eventStatus,
    super.startAt,
    super.endAt,
    super.location,
    super.status = 'confirmed',
    super.paymentRequired = false,
    super.paymentStatus,
    super.paymentGateway,
    super.paymentUrl,
    super.checkoutUrl,
    super.razorpayOrderId,
    super.qrCodeUrl,
    super.qrToken,
    super.attendeeName,
    super.attendeeEmail,
    super.attendeePhone,
    super.attendeeCompany,
    super.attendeeDesignation,
    super.ticketPrice,
    super.currency,
    super.zohoInvoiceNumber,
    super.invoiceNumber,
    super.invoiceDate,
    super.invoicePdfUrl,
    super.razorpayPayload,
    super.registrationType,
    super.invitedByUserId,
    super.invitedByType,
  });

  factory EventRegistrationModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? eventMap;
    if (json['event'] is Map<String, dynamic>) {
      eventMap = json['event'] as Map<String, dynamic>;
    }
    Map<String, dynamic>? occurrenceMap;
    if (json['occurrence'] is Map<String, dynamic>) {
      occurrenceMap = json['occurrence'] as Map<String, dynamic>;
    }

    final registrationId = (json['registration_id'] ??
            json['request_id'] ??
            json['event_request_id'] ??
            json['attendance_request_id'] ??
            json['id'] ??
            '')
        .toString();
    final eventId = (json['event_id'] ??
            json['eventId'] ??
            eventMap?['id'] ??
            eventMap?['event_id'] ??
            occurrenceMap?['event_id'] ??
            occurrenceMap?['eventId'])
        ?.toString();
    final occurrenceId = (json['occurrence_id'] ??
            json['occurrenceId'] ??
            json['event_occurrence_id'] ??
            occurrenceMap?['id'] ??
            occurrenceMap?['occurrence_id'])
        ?.toString();
    final eventTitle = json['event_title']?.toString() ??
        json['title']?.toString() ??
        eventMap?['title']?.toString() ??
        eventMap?['name']?.toString() ??
        occurrenceMap?['title']?.toString();
    final typeSources = [json, eventMap, occurrenceMap]
        .whereType<Map<String, dynamic>>();
    final speedPattern = RegExp(
      r'\bspeed[ _-]+(networking|collaboration)\b',
      caseSensitive: false,
    );
    final isSpeedNetworking = typeSources.any((source) {
      final flag = source['is_speed_networking'];
      return flag == true || flag == 1 || flag == '1' || flag == 'true' ||
          ['event_type', 'event_category', 'mode', 'type']
              .any((key) => speedPattern.hasMatch(source[key]?.toString() ?? ''));
    }) || speedPattern.hasMatch(eventTitle ?? '');
    final eventStatus = (json['event_status'] ?? occurrenceMap?['status'] ??
            eventMap?['status'])
        ?.toString()
        .trim()
        .toLowerCase();

    final startAt = AppDateFormatter.parseEventDateTime(
        json['scheduled_start_time'] ??
        json['start_at'] ??
        json['start_datetime'] ??
        json['start_date'] ??
        occurrenceMap?['scheduled_start_time'] ??
        occurrenceMap?['start_at'] ??
        occurrenceMap?['start_datetime'] ??
        occurrenceMap?['start_date'] ??
        eventMap?['scheduled_start_time'] ??
        eventMap?['start_at'] ??
        eventMap?['start_datetime'] ??
        eventMap?['start_date']);
    final endAt = AppDateFormatter.parseEventDateTime(
        json['scheduled_end_time'] ??
        json['end_at'] ??
        json['end_datetime'] ??
        json['end_date'] ??
        occurrenceMap?['scheduled_end_time'] ??
        occurrenceMap?['end_at'] ??
        occurrenceMap?['end_datetime'] ??
        occurrenceMap?['end_date'] ??
        eventMap?['scheduled_end_time'] ??
        eventMap?['end_at'] ??
        eventMap?['end_datetime'] ??
        eventMap?['end_date']);
    final location = json['location']?.toString() ??
        json['location_text']?.toString() ??
        occurrenceMap?['location']?.toString() ??
        occurrenceMap?['location_text']?.toString() ??
        eventMap?['location']?.toString() ??
        eventMap?['location_text']?.toString();

    final isPaidFlag = json['is_paid'] == true ||
        json['is_paid'] == 1 ||
        json['paid'] == true ||
        json['payment_status']?.toString().toLowerCase() == 'paid' ||
        json['payment_status']?.toString().toLowerCase() == 'success' ||
        json['status']?.toString().toLowerCase() == 'paid';

    final effectivePaymentStatus = isPaidFlag ? 'paid' : json['payment_status']?.toString();
    final paymentGateway = json['payment_gateway']?.toString();
    final paymentUrl = json['payment_url']?.toString() ??
        json['checkout_url']?.toString() ??
        json['zoho_checkout_url']?.toString() ??
        json['zoho_payment_link_url']?.toString();
    final checkoutUrl = json['checkout_url']?.toString() ??
        json['payment_url']?.toString() ??
        json['zoho_payment_link_url']?.toString() ??
        json['zoho_checkout_url']?.toString();

    Map<String, dynamic>? razorpayPayload;
    if (json['razorpay'] is Map<String, dynamic>) {
      razorpayPayload = Map<String, dynamic>.from(json['razorpay'] as Map);
    } else if (json['razorpay_order_id'] != null || json['order_id'] != null) {
      final rzOrderId = (json['razorpay_order_id'] ?? json['order_id'])?.toString();
      if (rzOrderId != null && rzOrderId.isNotEmpty) {
        razorpayPayload = <String, dynamic>{
          'order_id': rzOrderId,
          'key': json['key_id'] ?? json['razorpay_key'] ?? json['key'] ?? '',
          'amount': ((double.tryParse(json['amount']?.toString() ?? '') ?? double.tryParse(json['ticket_price']?.toString() ?? '') ?? 0) * 100).round(),
          'name': json['name']?.toString() ?? 'Peers Global',
          'description': json['description']?.toString() ?? json['event_title']?.toString() ?? eventTitle ?? 'Event Registration',
          'currency': json['currency']?.toString() ?? 'INR',
        };
      }
    }

    final razorpayOrderId = json['razorpay_order_id']?.toString() ??
        razorpayPayload?['order_id']?.toString();

    final paymentRequired = !isPaidFlag &&
        (json['payment_required'] == true ||
            json['requires_payment'] == true ||
            effectivePaymentStatus == 'pending' ||
            razorpayPayload != null ||
            razorpayOrderId != null ||
            (checkoutUrl != null &&
                checkoutUrl.isNotEmpty &&
                effectivePaymentStatus != 'paid' &&
                effectivePaymentStatus != 'not_required'));

    final rawStatus = json['status'];
    String status;
    if (isPaidFlag) {
      status = 'confirmed';
    } else if (paymentRequired && (effectivePaymentStatus == 'pending' || effectivePaymentStatus != 'paid') && (checkoutUrl != null || razorpayOrderId != null)) {
      status = 'pending_payment';
    } else if (rawStatus is bool) {
      status = rawStatus ? 'confirmed' : 'pending_approval';
    } else if (rawStatus is String) {
      final s = rawStatus.toLowerCase();
      if (s == 'true' || s == 'confirmed' || s == 'registered' || s == 'attended' || s == 'completed' || s == 'paid') {
        status = paymentRequired && effectivePaymentStatus != 'paid' ? 'pending_payment' : 'confirmed';
      } else if (s == 'false' || s == 'pending' || s == 'pending_approval' || s == 'requested') {
        status = 'pending_approval';
      } else {
        status = s;
      }
    } else {
      final requestStatus = json['request_status']?.toString();
      final isRequestRequired = json['request_required'] == true;
      status = (requestStatus != null && requestStatus != 'not_requested')
          ? 'pending_approval'
          : (isRequestRequired ? 'pending_approval' : (paymentRequired ? 'pending_payment' : 'confirmed'));
    }

    final qrCodeUrl = json['qr_code_url']?.toString();
    final qrToken = json['qr_token']?.toString();

    final attendeeName = json['attendee_name']?.toString() ??
        json['visitor_name']?.toString() ??
        json['user_name']?.toString();
    final attendeeEmail = json['email']?.toString() ?? json['visitor_email']?.toString();
    final attendeePhone = json['phone']?.toString() ?? json['visitor_phone']?.toString();
    final attendeeCompany = json['visitor_company']?.toString() ?? json['company_name']?.toString();
    final attendeeDesignation = json['visitor_designation']?.toString() ?? json['designation']?.toString();

    final ticketPrice = json['amount']?.toString() ?? json['ticket_price']?.toString();
    final currency = json['currency']?.toString() ?? 'INR';

    final zohoInvoiceNumber = json['zoho_invoice_number']?.toString();
    final invoiceNumber = json['invoice_number']?.toString() ?? zohoInvoiceNumber;
    final invoiceDate = json['invoice_date']?.toString();
    final invoicePdfUrl = json['zoho_invoice_pdf_url']?.toString() ??
        json['invoice_pdf_url']?.toString() ??
        json['invoice_url']?.toString();

    final registrationType = json['registration_type']?.toString();
    final invitedByUserId = (json['invited_by_user_id'] ?? json['invited_by'])?.toString();
    final invitedByType = json['invited_by_type']?.toString();

    return EventRegistrationModel(
      registrationId: registrationId,
      eventId: eventId,
      occurrenceId: occurrenceId,
      eventTitle: eventTitle,
      isSpeedNetworking: isSpeedNetworking,
      eventStatus: eventStatus,
      startAt: startAt,
      endAt: endAt,
      location: location,
      status: status,
      paymentRequired: paymentRequired,
      paymentStatus: effectivePaymentStatus,
      paymentGateway: paymentGateway,
      paymentUrl: paymentUrl,
      checkoutUrl: checkoutUrl,
      razorpayOrderId: razorpayOrderId,
      qrCodeUrl: qrCodeUrl,
      qrToken: qrToken,
      attendeeName: attendeeName,
      attendeeEmail: attendeeEmail,
      attendeePhone: attendeePhone,
      attendeeCompany: attendeeCompany,
      attendeeDesignation: attendeeDesignation,
      ticketPrice: ticketPrice,
      currency: currency,
      zohoInvoiceNumber: zohoInvoiceNumber,
      invoiceNumber: invoiceNumber,
      invoiceDate: invoiceDate,
      invoicePdfUrl: invoicePdfUrl,
      razorpayPayload: razorpayPayload,
      registrationType: registrationType,
      invitedByUserId: invitedByUserId,
      invitedByType: invitedByType,
    );
  }
}
