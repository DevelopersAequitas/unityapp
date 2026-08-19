import 'package:flutter/material.dart';
import 'package:unity/models/event_model.dart';
import 'package:unity/theme/color/app_color.dart';

class EventCTAButton extends StatelessWidget {
  final EventModel event;
  final bool isRegisteringThisEvent;
  final bool isLive;
  final bool isRegistered;
  final bool isCirclePeer;
  final bool hasAnyCircle;
  final VoidCallback onRegisterTap;
  final VoidCallback onShowQRCodeTap;
  final VoidCallback onCancelAttendanceTap;
  final ValueChanged<String> onOpenUrl;

  const EventCTAButton({
    super.key,
    required this.event,
    required this.isRegisteringThisEvent,
    required this.isLive,
    required this.isRegistered,
    required this.isCirclePeer,
    required this.hasAnyCircle,
    required this.onRegisterTap,
    required this.onShowQRCodeTap,
    required this.onCancelAttendanceTap,
    required this.onOpenUrl,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isEnded = now.isAfter(event.endAt.toLocal());

    if (isEnded) {
      return ElevatedButton(
        onPressed: null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFF1F5F9),
          disabledBackgroundColor: const Color(0xFFF1F5F9),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: const Text(
          'Event Ended',
          style: TextStyle(
            color: Color(0xFF94A3B8),
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
          ),
        ),
      );
    }

    if (isRegisteringThisEvent) {
      return ElevatedButton(
        onPressed: null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1E293B),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: const Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
        ),
      );
    }

    final reg = event.userRegistration;
    final status = reg?.status?.toLowerCase() ?? '';
    final paymentStatus = reg?.paymentStatus?.toLowerCase() ?? '';
    final hasRegId =
        reg?.registrationId != null && reg!.registrationId!.trim().isNotEmpty;

    // Determine checkout URL specifically for completing payment
    final checkoutUrl =
        (reg?.checkoutUrl != null && reg!.checkoutUrl!.isNotEmpty)
        ? reg.checkoutUrl
        : null;

    final hasCheckoutUrl = checkoutUrl != null && checkoutUrl.isNotEmpty;

    final isPaidOrConfirmed =
        isRegistered ||
        reg?.isRegistered == true ||
        status == 'registered' ||
        status == 'confirmed' ||
        status == 'completed' ||
        status == 'attended' ||
        paymentStatus == 'paid' ||
        paymentStatus == 'completed' ||
        paymentStatus == 'success' ||
        paymentStatus == 'successful';

    // Check payment pending condition (ONLY IF HAS A REGISTRATION RECORD REQUIRING PAYMENT)
    final isPendingPayment =
        !isPaidOrConfirmed &&
        hasRegId &&
        (status == 'pending_payment' ||
            status == 'payment_pending' ||
            paymentStatus == 'pending' ||
            paymentStatus == 'unpaid') &&
        hasCheckoutUrl;

    // Check request pending condition (ONLY IF HAS A REGISTRATION/REQUEST RECORD)
    final isRequested =
        !isPaidOrConfirmed &&
        hasRegId &&
        (status == 'requested' ||
            status == 'pending' ||
            status == 'pending_approval');

    // Check approved condition
    final isApproved = !isPaidOrConfirmed && hasRegId && status == 'approved';

    // Check rejected condition
    final isRejected =
        status == 'rejected' || status == 'declined' || status == 'disapproved';

    // Check user fully registered/confirmed condition
    final isFullyRegistered = isPaidOrConfirmed;

    final isCrossCircle = hasAnyCircle && event.circle != null && !isCirclePeer;

    debugPrint(
      '[EventCTAButton] Title: "${event.title}", Status: "$status", PaymentStatus: "$paymentStatus", '
      'isPendingPayment: $isPendingPayment, isRequested: $isRequested, isRejected: $isRejected, isFullyRegistered: $isFullyRegistered, '
      'CheckoutUrl: "$checkoutUrl", MeetingUrl: "${event.onlineMeetingUrl}"',
    );

    // PRIORITY 0: Registration Request Rejected
    if (isRejected) {
      return ElevatedButton.icon(
        onPressed: null,
        icon: Icon(Icons.cancel_outlined, color: Colors.red.shade300, size: 18),
        label: Text(
          'Request Rejected',
          style: TextStyle(
            color: Colors.red.shade300,
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFEF2F2),
          disabledBackgroundColor: const Color(0xFFFEF2F2),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.red.shade200),
          ),
          elevation: 0,
        ),
      );
    }

    // PRIORITY 1: Payment Pending (HIGHEST PRIORITY)
    if (isPendingPayment) {
      return ElevatedButton.icon(
        onPressed: () {
          debugPrint('[EventCTAButton] Opening Payment URL: $checkoutUrl');
          onOpenUrl(checkoutUrl);
        },
        icon: const Icon(Icons.payment, color: Colors.white, size: 18),
        label: const Text(
          'Complete Payment',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFF59E0B),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
      );
    }

    // PRIORITY 2: Request Pending Approval
    if (isRequested) {
      return ElevatedButton.icon(
        onPressed: null,
        icon: const Icon(
          Icons.hourglass_empty,
          color: Colors.white70,
          size: 18,
        ),
        label: const Text(
          'Pending Approval',
          style: TextStyle(
            color: Colors.white70,
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF64748B),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
      );
    }

    // PRIORITY 3: Admin Approved -> Register / Pay
    if (isApproved) {
      if (hasCheckoutUrl) {
        return ElevatedButton.icon(
          onPressed: () {
            debugPrint(
              '[EventCTAButton] Opening Approved Payment URL: $checkoutUrl',
            );
            onOpenUrl(checkoutUrl);
          },
          icon: const Icon(Icons.payment, color: Colors.white, size: 18),
          label: const Text(
            'Complete Payment',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFF59E0B),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
          ),
        );
      }
      return ElevatedButton.icon(
        onPressed: onRegisterTap,
        icon: const Icon(Icons.app_registration, color: Colors.white, size: 18),
        label: const Text(
          'Register Now',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF00B574),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
      );
    }

    // PRIORITY 4: Fully Registered / Confirmed Attendance
    if (isFullyRegistered) {
      if (isLive &&
          event.onlineMeetingUrl != null &&
          event.onlineMeetingUrl!.isNotEmpty) {
        return ElevatedButton.icon(
          onPressed: () {
            debugPrint(
              '[EventCTAButton] Opening Online Meeting URL: ${event.onlineMeetingUrl}',
            );
            onOpenUrl(event.onlineMeetingUrl!);
          },
          icon: const Icon(Icons.sensors, color: Colors.white, size: 18),
          label: const Text(
            'Join Now — Live',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFF2E93),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
          ),
        );
      }

      // Show QR Code if QR checkin is enabled or by default for registered/attending members
      if (event.qrCheckinEnabled || status == 'attended' || isFullyRegistered) {
        return ElevatedButton.icon(
          onPressed: onShowQRCodeTap,
          icon: const Icon(Icons.qr_code, color: Colors.white, size: 18),
          label: const Text(
            'View QR Code',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColor.primary,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
          ),
        );
      } else {
        return ElevatedButton.icon(
          onPressed: null,
          icon: const Icon(
            Icons.check_circle_outline,
            color: Colors.white,
            size: 18,
          ),
          label: const Text(
            'Registered',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF10B981),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
          ),
        );
      }
    }

    // PRIORITY 5: Circle Peer (Member of this event's circle)
    if (isCirclePeer) {
      return Row(
        children: [
          Expanded(
            flex: 5,
            child: ElevatedButton(
              onPressed: onRegisterTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00B574),
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: const Text(
                "I'm Attending",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                ),
              ),
            ),
          ),
          // const SizedBox(width: 12),
          // Expanded(
          //   flex: 4,
          //   child: ElevatedButton(
          //     onPressed: onCancelAttendanceTap,
          //     style: ElevatedButton.styleFrom(
          //       backgroundColor: const Color(0xFFF1F5F9),
          //       foregroundColor: const Color(0xFF334155),
          //       padding: const EdgeInsets.symmetric(vertical: 14),
          //       shape: RoundedRectangleBorder(
          //         borderRadius: BorderRadius.circular(16),
          //       ),
          //       elevation: 0,
          //       side: const BorderSide(color: Color(0xFFE2E8F0)),
          //     ),
          //     child: const Text(
          //       "Can't Make It",
          //       style: TextStyle(
          //         color: Color(0xFF334155),
          //         fontWeight: FontWeight.w600,
          //         fontSize: 15,
          //       ),
          //     ),
          //   ),
          // ),
        ],
      );
    }

    // PRIORITY 6: Cross Circle or General Visitor / Peer (Default Booking)
    return ElevatedButton.icon(
      onPressed: onRegisterTap,
      icon: Icon(
        isCrossCircle ? Icons.bookmark_add_outlined : Icons.how_to_reg,
        color: Colors.white,
        size: 18,
      ),
      label: Text(
        event.isPaid ? 'Book Seat Now' : 'Register Now',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 13.5,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColor.success,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 0,
      ),
    );
  }
}
