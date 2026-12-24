import 'package:equatable/equatable.dart';

class EventRegistrationEntity extends Equatable {
  final String registrationId;
  final String? eventId;
  final String? occurrenceId;
  final String? eventTitle;
  final bool isSpeedNetworking;
  final String? eventStatus;
  final DateTime? startAt;
  final DateTime? endAt;
  final String? location;
  final String status; // 'confirmed', 'pending_payment', 'pending', 'rejected', 'checked_in'
  final bool paymentRequired;
  final String? paymentStatus; // 'paid', 'pending', 'failed'
  final String? paymentGateway;
  final String? paymentUrl;
  final String? checkoutUrl;
  final String? razorpayOrderId;
  final String? qrCodeUrl;
  final String? qrToken;
  final String? attendeeName;
  final String? attendeeEmail;
  final String? attendeePhone;
  final String? attendeeCompany;
  final String? attendeeDesignation;
  final String? ticketPrice;
  final String? currency;
  final String? zohoInvoiceNumber;
  final String? invoiceNumber;
  final String? invoiceDate;
  final String? invoicePdfUrl;
  final Map<String, dynamic>? razorpayPayload;
  final String? registrationType; // 'member', 'visitor', 'app_user_visitor', 'cross_circle_member'
  final String? invitedByUserId;
  final String? invitedByType;

  const EventRegistrationEntity({
    required this.registrationId,
    this.eventId,
    this.occurrenceId,
    this.eventTitle,
    this.isSpeedNetworking = false,
    this.eventStatus,
    this.startAt,
    this.endAt,
    this.location,
    this.status = 'confirmed',
    this.paymentRequired = false,
    this.paymentStatus,
    this.paymentGateway,
    this.paymentUrl,
    this.checkoutUrl,
    this.razorpayOrderId,
    this.qrCodeUrl,
    this.qrToken,
    this.attendeeName,
    this.attendeeEmail,
    this.attendeePhone,
    this.attendeeCompany,
    this.attendeeDesignation,
    this.ticketPrice,
    this.currency,
    this.zohoInvoiceNumber,
    this.invoiceNumber,
    this.invoiceDate,
    this.invoicePdfUrl,
    this.razorpayPayload,
    this.registrationType,
    this.invitedByUserId,
    this.invitedByType,
  });

  EventRegistrationEntity copyWith({
    String? registrationId,
    String? eventId,
    String? occurrenceId,
    String? eventTitle,
    bool? isSpeedNetworking,
    String? eventStatus,
    DateTime? startAt,
    DateTime? endAt,
    String? location,
    String? status,
    bool? paymentRequired,
    String? paymentStatus,
    String? paymentGateway,
    String? paymentUrl,
    String? checkoutUrl,
    String? razorpayOrderId,
    String? qrCodeUrl,
    String? qrToken,
    String? attendeeName,
    String? attendeeEmail,
    String? attendeePhone,
    String? attendeeCompany,
    String? attendeeDesignation,
    String? ticketPrice,
    String? currency,
    String? zohoInvoiceNumber,
    String? invoiceNumber,
    String? invoiceDate,
    String? invoicePdfUrl,
    Map<String, dynamic>? razorpayPayload,
    String? registrationType,
    String? invitedByUserId,
    String? invitedByType,
  }) {
    return EventRegistrationEntity(
      registrationId: registrationId ?? this.registrationId,
      eventId: eventId ?? this.eventId,
      occurrenceId: occurrenceId ?? this.occurrenceId,
      eventTitle: eventTitle ?? this.eventTitle,
      isSpeedNetworking: isSpeedNetworking ?? this.isSpeedNetworking,
      eventStatus: eventStatus ?? this.eventStatus,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      location: location ?? this.location,
      status: status ?? this.status,
      paymentRequired: paymentRequired ?? this.paymentRequired,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentGateway: paymentGateway ?? this.paymentGateway,
      paymentUrl: paymentUrl ?? this.paymentUrl,
      checkoutUrl: checkoutUrl ?? this.checkoutUrl,
      razorpayOrderId: razorpayOrderId ?? this.razorpayOrderId,
      qrCodeUrl: qrCodeUrl ?? this.qrCodeUrl,
      qrToken: qrToken ?? this.qrToken,
      attendeeName: attendeeName ?? this.attendeeName,
      attendeeEmail: attendeeEmail ?? this.attendeeEmail,
      attendeePhone: attendeePhone ?? this.attendeePhone,
      attendeeCompany: attendeeCompany ?? this.attendeeCompany,
      attendeeDesignation: attendeeDesignation ?? this.attendeeDesignation,
      ticketPrice: ticketPrice ?? this.ticketPrice,
      currency: currency ?? this.currency,
      zohoInvoiceNumber: zohoInvoiceNumber ?? this.zohoInvoiceNumber,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      invoicePdfUrl: invoicePdfUrl ?? this.invoicePdfUrl,
      razorpayPayload: razorpayPayload ?? this.razorpayPayload,
      registrationType: registrationType ?? this.registrationType,
      invitedByUserId: invitedByUserId ?? this.invitedByUserId,
      invitedByType: invitedByType ?? this.invitedByType,
    );
  }

  bool get isConfirmed {
    final s = status.toLowerCase().trim();
    final p = paymentStatus?.toLowerCase().trim();
    if (s == 'pending_payment' ||
        s == 'pending' ||
        s == 'requested' ||
        s == 'pending_approval' ||
        s == 'pending_admin_approval' ||
        s == 'pending_request' ||
        s == 'rejected' ||
        s == 'cancelled' ||
        s == 'false') {
      return false;
    }
    if (paymentRequired && p != 'paid' && p != 'success') {
      return false;
    }
    return p == 'paid' ||
        p == 'success' ||
        s == 'confirmed' ||
        s == 'checked_in' ||
        s == 'registered' ||
        s == 'true' ||
        s == 'completed' ||
        s == 'attended' ||
        s == 'paid';
  }

  bool get isPendingPayment =>
      !isConfirmed &&
      (status == 'pending_payment' ||
          paymentStatus == 'pending' ||
          (paymentRequired &&
              paymentStatus != 'paid' &&
              paymentStatus != 'success' &&
              !isPendingApproval));

  bool get isPendingApproval =>
      status == 'pending' ||
      status == 'pending_approval' ||
      status == 'pending_admin_approval' ||
      status == 'requested' ||
      status == 'false' ||
      status == 'pending_request';

  @override
  List<Object?> get props => [
        registrationId,
        eventId,
        occurrenceId,
        eventTitle,
        isSpeedNetworking,
        eventStatus,
        startAt,
        status,
        paymentRequired,
        paymentStatus,
        paymentUrl,
        qrCodeUrl,
        qrToken,
      ];
}
