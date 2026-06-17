import 'package:flutter/material.dart';
import 'package:unity/models/event_model.dart';

class EventCTAButton extends StatelessWidget {
  final EventModel event;
  final bool isRegisteringGlobal;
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
    required this.isRegisteringGlobal,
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
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: const Text(
          'Event Ended',
          style: TextStyle(
            color: Color(0xFF94A3B8),
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
      );
    }

    if (isRegisteringGlobal) {
      return ElevatedButton(
        onPressed: null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1E293B),
          padding: const EdgeInsets.symmetric(vertical: 14),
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

    final hasCheckoutUrl =
        event.userRegistration?.checkoutUrl != null &&
        event.userRegistration!.checkoutUrl!.isNotEmpty;
    final isPendingPayment =
        event.userRegistration?.status == 'pending_payment' ||
        event.userRegistration?.paymentStatus == 'pending';
    final isRequested =
        event.userRegistration?.status == 'requested' ||
        event.userRegistration?.status == 'pending' ||
        event.userRegistration?.status == 'pending_approval';

    final isGlobalOrStateEvent = 
        event.eventType.toLowerCase().contains('global') ||
        event.eventType.toLowerCase().contains('state') ||
        (event.eventCategory != null && (
          event.eventCategory!.toLowerCase().contains('global') ||
          event.eventCategory!.toLowerCase().contains('national') ||
          event.eventCategory!.toLowerCase().contains('state')
        ));
        
    final bypassReason = isGlobalOrStateEvent || hasCheckoutUrl;

    final isCrossCircle = event.circle != null && !isCirclePeer && !bypassReason;

    if (isCrossCircle) {
      if (isRegistered) {
        if (isLive && event.onlineMeetingUrl != null) {
          return ElevatedButton.icon(
            onPressed: () => onOpenUrl(event.onlineMeetingUrl!),
            icon: const Icon(Icons.sensors, color: Colors.white, size: 18),
            label: const Text(
              'Join Now — Live',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF2E93),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
          );
        }

        if (event.qrCheckinEnabled) {
          return ElevatedButton.icon(
            onPressed: onShowQRCodeTap,
            icon: const Icon(Icons.qr_code, color: Colors.white, size: 18),
            label: const Text(
              'View QR Code',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              padding: const EdgeInsets.symmetric(vertical: 14),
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
                fontSize: 15,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
          );
        }
      }

    if (isPendingPayment && (hasCheckoutUrl || event.zohoFormUrl != null)) {
      return ElevatedButton.icon(
        onPressed: () => onOpenUrl(
          hasCheckoutUrl
              ? event.userRegistration!.checkoutUrl!
              : event.zohoFormUrl!,
        ),
        icon: const Icon(Icons.payment, color: Colors.white, size: 18),
        label: const Text(
          'Complete Payment',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFF59E0B),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
      );
    }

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
            fontSize: 15,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF64748B),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
      );
    }

    if (event.userRegistration?.status == 'approved') {
      return ElevatedButton.icon(
        onPressed: onRegisterTap,
        icon: const Icon(Icons.app_registration, color: Colors.white, size: 18),
        label: const Text(
          'Register Now',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF00B574),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
      );
    }

    return ElevatedButton.icon(
      onPressed: onRegisterTap,
      icon: const Icon(Icons.bookmark_add_outlined, color: Colors.white, size: 18),
      label: const Text(
        'Book Seat',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF6366F1),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 0,
      ),
    );
  }

  if (isRequested) {
    return ElevatedButton.icon(
      onPressed: null,
      icon: const Icon(
        Icons.hourglass_empty,
        color: Colors.white70,
        size: 18,
      ),
      label: const Text(
        'Pending',
        style: TextStyle(
          color: Colors.white70,
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF64748B),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 0,
      ),
    );
  }

    // 1. Circle Member Flow (User is a member of the event's circle)
    if (isCirclePeer) {
      if (isRegistered) {
        return ElevatedButton.icon(
          onPressed: onShowQRCodeTap,
          icon: const Icon(
            Icons.check_circle_outline,
            color: Colors.white,
            size: 20,
          ),
          label: const Text(
            'View QR Code',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00B574),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
          ),
        );
      } else {
        return Row(
          children: [
            Expanded(
              flex: 5,
              child: ElevatedButton(
                onPressed: onRegisterTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00B574),
                  padding: const EdgeInsets.symmetric(vertical: 14),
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
                    fontSize: 15,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 4,
              child: ElevatedButton(
                onPressed: onCancelAttendanceTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF1F5F9),
                  foregroundColor: const Color(0xFF334155),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                child: const Text(
                  "Can't Make It",
                  style: TextStyle(
                    color: Color(0xFF334155),
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        );
      }
    }

    // 2. Non-Member / Visitor / Guest Flow
    if (isRegistered) {
      if (isLive && event.onlineMeetingUrl != null) {
        return ElevatedButton.icon(
          onPressed: () => onOpenUrl(event.onlineMeetingUrl!),
          icon: const Icon(Icons.sensors, color: Colors.white, size: 18),
          label: const Text(
            'Join Now — Live',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFF2E93),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
          ),
        );
      }

      if (isPendingPayment && (hasCheckoutUrl || event.zohoFormUrl != null)) {
        return ElevatedButton.icon(
          onPressed: () => onOpenUrl(
            hasCheckoutUrl
                ? event.userRegistration!.checkoutUrl!
                : event.zohoFormUrl!,
          ),
          icon: const Icon(Icons.payment, color: Colors.white, size: 18),
          label: const Text(
            'Complete Payment',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFF59E0B),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
          ),
        );
      }

      if (event.qrCheckinEnabled) {
        return ElevatedButton.icon(
          onPressed: onShowQRCodeTap,
          icon: const Icon(Icons.qr_code, color: Colors.white, size: 18),
          label: const Text(
            'View QR Code',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6366F1),
            padding: const EdgeInsets.symmetric(vertical: 14),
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
              fontSize: 15,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF10B981),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
          ),
        );
      }
    }

    if (isLive && event.onlineMeetingUrl != null) {
      return ElevatedButton.icon(
        onPressed: () => onOpenUrl(event.onlineMeetingUrl!),
        icon: const Icon(Icons.sensors, color: Colors.white, size: 18),
        label: const Text(
          'Join Now — Live',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFF2E93),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
      );
    }

    if (event.availableSeats != null &&
        event.availableSeats! > 0 &&
        hasAnyCircle) {
      return ElevatedButton(
        onPressed: onRegisterTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6366F1),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: Text(
          event.isPaid
              ? 'Book Seat · ₹${event.ticketPrice} · ${event.availableSeats} Left'
              : 'Register · Free · ${event.availableSeats} Seats Left',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
      );
    } else {
      return ElevatedButton(
        onPressed: onRegisterTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6366F1),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: Text(
          event.isPaid
              ? 'Book Seat · ₹${event.ticketPrice}'
              : 'Register · Free',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
      );
    }
  }
}
