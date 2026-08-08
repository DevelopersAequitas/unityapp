import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:unity/models/event_model.dart';
import 'package:unity/services/event_service.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'dart:ui' as ui;
import 'dart:async';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:unity/features/peers/presentation/bloc/events/event_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/events/event_event.dart';

class EventPassScreen extends StatefulWidget {
  final EventModel event;

  const EventPassScreen({super.key, required this.event});

  @override
  State<EventPassScreen> createState() => _EventPassScreenState();
}

class _EventPassScreenState extends State<EventPassScreen> with WidgetsBindingObserver {
  final EventService _eventService = EventService();
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _registrationData;
  String? _svgContent;

  final GlobalKey _passKey = GlobalKey();
  bool _isSaving = false;
  bool _isSharing = false;

  Timer? _pollingTimer;

  Future<String?> _capturePassImage() async {
    try {
      final boundary =
          _passKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return null;

      final buffer = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final file = await File(
        '${tempDir.path}/event_pass_${widget.event.occurrenceId}.png',
      ).create();
      await file.writeAsBytes(buffer);
      return file.path;
    } catch (e) {
      debugPrint('Error capturing pass image: $e');
      return null;
    }
  }

  Future<void> _downloadPass() async {
    if (_isSaving || _isSharing) return;
    setState(() {
      _isSaving = true;
    });

    try {
      final path = await _capturePassImage();
      if (path == null) {
        throw Exception('Failed to generate pass image');
      }

      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        final granted = await Gal.requestAccess();
        if (!granted) {
          throw Exception('Gallery access denied');
        }
      }

      await Gal.putImage(path);
      if (mounted) {
        AppSnackBar.showSuccess(context, 'Pass downloaded to Gallery!');
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(
          context,
          'Failed to download pass: ${e.toString().replaceAll('Exception: ', '')}',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _sharePass() async {
    if (_isSaving || _isSharing) return;
    setState(() {
      _isSharing = true;
    });

    try {
      final path = await _capturePassImage();
      if (path == null) {
        throw Exception('Failed to generate pass image');
      }

      final eventTitle = widget.event.title;
      final displayTime = _formatDateTimeString(
        _registrationData?['start_at']?.toString(),
      );
      final shareText =
          'Check out my Event Pass for "$eventTitle" on $displayTime!';

      await SharePlus.instance.share(
        ShareParams(text: shareText, files: [XFile(path)]),
      );
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Failed to share pass: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSharing = false;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadRegistrationDetails();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollingTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Instantly refresh when user navigates back to the app from browser/zoho payment link
      _loadRegistrationDetails();
    }
  }

  void _startPollingIfNeeded(String? status, String? registrationId) {
    _pollingTimer?.cancel();
    final lowerStatus = status?.toLowerCase() ?? '';
    if (registrationId != null &&
        (lowerStatus.contains('pending') ||
         lowerStatus.contains('payment') ||
         lowerStatus == 'requested')) {
      _pollingTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
        await _checkPaymentStatus(registrationId);
      });
    }
  }

  Future<void> _checkPaymentStatus(String registrationId) async {
    try {
      final result = await _eventService.checkPaymentStatus(registrationId);
      if (result['success'] == true && result['data'] != null) {
        final data = result['data'] as Map<String, dynamic>;
        final newStatus = data['status']?.toString();
        final newPaymentStatus = data['payment_status']?.toString();

        if (newStatus?.toLowerCase() == 'registered' ||
            newStatus?.toLowerCase() == 'confirmed' ||
            newPaymentStatus?.toLowerCase() == 'paid') {
          _pollingTimer?.cancel();
          _loadRegistrationDetails();
          if (mounted) {
            context.read<EventBloc>().add(const FetchEventsEvent(forceRefresh: true));
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking payment status: $e');
    }
  }

  Future<void> _loadRegistrationDetails() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _svgContent = null;
    });

    final regId = widget.event.userRegistration?.registrationId;
    Map<String, dynamic>? paymentStatusData;

    if (regId != null && regId.isNotEmpty) {
      try {
        final paymentResult = await _eventService.checkPaymentStatus(regId);
        if (paymentResult['success'] == true && paymentResult['data'] != null) {
          paymentStatusData = paymentResult['data'] as Map<String, dynamic>;
        }
      } catch (e) {
        debugPrint('Error fetching payment status directly: $e');
      }
    }

    try {
      final result = await _eventService.fetchMyRegistrations();
      if (!mounted) return;

      Map<String, dynamic>? match;
      if (result['success'] == true && result['data'] != null) {
        final data = result['data'] as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];

        // 1. First priority: exact match by registration_id
        if (regId != null && regId.isNotEmpty) {
          match = items.firstWhere(
            (item) =>
                item is Map<String, dynamic> &&
                item['registration_id']?.toString() == regId,
            orElse: () => null,
          ) as Map<String, dynamic>?;
        }

        // 2. Second priority: match by occurrence_id (specific recurring date instance)
        if (match == null && widget.event.occurrenceId.isNotEmpty) {
          match = items.firstWhere(
            (item) =>
                item is Map<String, dynamic> &&
                item['occurrence_id']?.toString() == widget.event.occurrenceId,
            orElse: () => null,
          ) as Map<String, dynamic>?;
        }

        // 3. Fallback: match by event_id if no specific occurrence matched
        if (match == null && widget.event.eventId.isNotEmpty) {
          match = items.firstWhere(
            (item) =>
                item is Map<String, dynamic> &&
                item['event_id']?.toString() == widget.event.eventId,
            orElse: () => null,
          ) as Map<String, dynamic>?;
        }
      }

      final Map<String, dynamic> combined = {};
      if (match != null) {
        combined.addAll(match);
      }
      if (paymentStatusData != null) {
        // Overlay real-time payment status details
        combined['status'] = paymentStatusData['status'] ?? combined['status'];
        combined['payment_status'] = paymentStatusData['payment_status'] ?? combined['payment_status'];
        combined['qr_code_url'] = paymentStatusData['qr_code_url'] ?? combined['qr_code_url'];
        combined['registration_id'] = paymentStatusData['registration_id'] ?? combined['registration_id'];
        combined['qr_code_svg'] = paymentStatusData['qr_code_svg'] ?? combined['qr_code_svg'];
        combined['qr_token'] = paymentStatusData['qr_token'] ?? combined['qr_token'];
      }

      final effectiveQrUrl = combined['qr_code_url']?.toString() ??
          widget.event.userRegistration?.qrCodeUrl ??
          '';

      String? svgString = combined['qr_code_svg']?.toString();
      if ((svgString == null || svgString.isEmpty) &&
          effectiveQrUrl.isNotEmpty &&
          effectiveQrUrl.toLowerCase().contains('.svg')) {
        try {
          final response = await http.get(Uri.parse(effectiveQrUrl));
          if (response.statusCode == 200) {
            svgString = response.body
                .replaceAll(
                  RegExp(r'<metadata[^>]*>[\s\S]*?<\/metadata>'),
                  '',
                )
                .replaceAll(RegExp(r'<metadata\s*/?>'), '');
          }
        } catch (e) {
          debugPrint('Error loading SVG contents: $e');
        }
      }

      setState(() {
        _registrationData = combined.isNotEmpty ? combined : null;
        _svgContent = svgString;
        _isLoading = false;
      });

      final effectiveRegId = combined['registration_id']?.toString() ?? regId;
      final currentStatus = combined['status']?.toString() ??
          widget.event.userRegistration?.status;
      _startPollingIfNeeded(currentStatus, effectiveRegId);
    } catch (e) {
      if (!mounted) return;
      final Map<String, dynamic> combined = {};
      if (paymentStatusData != null) {
        combined.addAll(paymentStatusData);
      }
      final effectiveQrUrl = combined['qr_code_url']?.toString() ??
          widget.event.userRegistration?.qrCodeUrl ??
          '';
      String? svgString;
      if (effectiveQrUrl.isNotEmpty &&
          effectiveQrUrl.toLowerCase().contains('.svg')) {
        try {
          final response = await http.get(Uri.parse(effectiveQrUrl));
          if (response.statusCode == 200) {
            svgString = response.body
                .replaceAll(
                  RegExp(r'<metadata[^>]*>[\s\S]*?<\/metadata>'),
                  '',
                )
                .replaceAll(RegExp(r'<metadata\s*/?>'), '');
          }
        } catch (err) {
          debugPrint('Error loading fallback SVG contents: $err');
        }
      }

      setState(() {
        _registrationData = combined.isNotEmpty ? combined : null;
        _svgContent = svgString;
        _isLoading = false;
      });

      final effectiveRegId = combined['registration_id']?.toString() ?? regId;
      final currentStatus = combined['status']?.toString() ??
          widget.event.userRegistration?.status;
      _startPollingIfNeeded(currentStatus, effectiveRegId);
    }
  }

  String _formatDateTimeString(String? startAtStr) {
    // If we have displayDate and displayTime pre-formatted from backend on widget.event, use them to avoid UTC offsets
    if (widget.event.displayDate.isNotEmpty) {
      if (widget.event.displayTime.isNotEmpty) {
        return '${widget.event.displayDate}, ${widget.event.displayTime}';
      }
      return widget.event.displayDate;
    }
    if (startAtStr == null) return widget.event.displayDate;
    try {
      final parsed = DateTime.parse(startAtStr);
      return DateFormat('EEE, d MMM yyyy, h:mm a').format(parsed);
    } catch (_) {
      return widget.event.displayDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    final registrationId =
        _registrationData?['registration_id']?.toString() ??
        widget.event.userRegistration?.registrationId ??
        'PG-${widget.event.occurrenceId.substring(0, 8).toUpperCase()}';

    final qrCodeUrl =
        _registrationData?['qr_code_url']?.toString() ??
        widget.event.userRegistration?.qrCodeUrl ??
        '';
    final status =
        _registrationData?['status']?.toString() ??
        widget.event.userRegistration?.status ??
        'registered';
    final isConfirmed =
        status.toLowerCase() == 'registered' ||
        status.toLowerCase() == 'confirmed';

    final displayLocation =
        _registrationData?['location_text']?.toString() ??
        widget.event.location?.venueName ??
        widget.event.location?.text ??
        'Circle Conclave';

    final displayTime = _formatDateTimeString(
      _registrationData?['start_at']?.toString() ??
          widget.event.startAt.toIso8601String(),
    );
    final attendeeType =
        _registrationData?['attendee_type']?.toString() ?? 'member';

    return Scaffold(
      backgroundColor: const Color(0xFFF0FDF4),
      appBar: SharedAppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Event Pass',
              style: TextStyle(
                color: Color(0xFF0F172A),
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              'Show at venue entrance',
              style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF00C590)),
            )
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Color(0xFFEF4444),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loadRegistrationDetails,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00C590),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Retry',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadRegistrationDetails,
              color: const Color(0xFF00C590),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 24.0,
                ),
                child: Column(
                  children: [
                    // Status Tag
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isConfirmed
                            ? const Color(0xFF00C590)
                            : const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.circle,
                            color: isConfirmed
                                ? Colors.white
                                : const Color(0xFF64748B),
                            size: 8,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isConfirmed
                                ? 'Confirmed Attendance'
                                : status.toUpperCase(),
                            style: TextStyle(
                              color: isConfirmed
                                  ? Colors.white
                                  : const Color(0xFF1E293B),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Main White Pass Card
                    RepaintBoundary(
                      key: _passKey,
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(32),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 8,
                              spreadRadius: 2,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Text(
                              _registrationData?['title']?.toString() ??
                                  widget.event.title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // DateTime & Location
                            Text.rich(
                              TextSpan(
                                children: [
                                  const WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: Icon(
                                      Iconsax.calendar5,
                                      color: Color(0xFF64748B),
                                      size: 16,
                                    ),
                                  ),
                                  const WidgetSpan(child: SizedBox(width: 8)),
                                  TextSpan(
                                    text: displayTime,
                                    style: const TextStyle(
                                      color: Color(0xFF475569),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text.rich(
                              TextSpan(
                                children: [
                                  const WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: Icon(
                                      Iconsax.location5,
                                      color: Color(0xFF64748B),
                                      size: 16,
                                    ),
                                  ),
                                  const WidgetSpan(child: SizedBox(width: 8)),
                                  TextSpan(
                                    text: displayLocation,
                                    style: const TextStyle(
                                      color: Color(0xFF475569),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 24),

                            // QR Container
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFF),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: const Color(0xFFEEF2FF),
                                ),
                              ),
                              child: Center(
                                child: _buildQRCodeWidget(
                                  qrCodeUrl,
                                  registrationId,
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Booking ID Card
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFF),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                children: [
                                  const Text(
                                    'Booking ID',
                                    style: TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  SelectableText(
                                    registrationId,
                                    style: const TextStyle(
                                      color: Color(0xFF0F172A),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Member Pass Profile Banner
                            BlocBuilder<ProfileBloc, ProfileState>(
                              builder: (context, state) {
                                String initials = 'PK';
                                String name = 'Unity Member';
                                if (state is ProfileSuccess) {
                                  name = state.profile.fullName;
                                  final parts = name.trim().split(
                                    RegExp(r'\s+'),
                                  );
                                  initials = parts.length > 1
                                      ? (parts[0][0] +
                                                parts[parts.length - 1][0])
                                            .toUpperCase()
                                      : parts[0][0].toUpperCase();
                                }

                                return Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5F3FF),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 20,
                                        backgroundColor: const Color(
                                          0xFF6366F1,
                                        ),
                                        child: Text(
                                          initials,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${attendeeType.toUpperCase()} PASS',
                                              style: const TextStyle(
                                                color: Color(0xFF1E1B4B),
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                            Text(
                                              name,
                                              style: const TextStyle(
                                                color: Color(0xFF4F46E5),
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: (_isSaving || _isSharing)
                                ? null
                                : _downloadPass,
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Color(0xFF1F2937),
                                    ),
                                  )
                                : const Icon(
                                    Icons.download,
                                    color: Color(0xFF1F2937),
                                    size: 18,
                                  ),
                            label: Text(
                              _isSaving ? 'Saving...' : 'Download',
                              style: const TextStyle(
                                color: Color(0xFF1F2937),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                              ),
                              elevation: 0,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: (_isSaving || _isSharing)
                                ? null
                                : _sharePass,
                            icon: _isSharing
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Color(0xFF1F2937),
                                    ),
                                  )
                                : const Icon(
                                    Icons.share,
                                    color: Color(0xFF1F2937),
                                    size: 18,
                                  ),
                            label: Text(
                              _isSharing ? 'Sharing...' : 'Share',
                              style: const TextStyle(
                                color: Color(0xFF1F2937),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                              ),
                              elevation: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Check-in Instructions
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 6,
                            spreadRadius: 0,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Check-in Instructions',
                            style: TextStyle(
                              color: Color(0xFF0F172A),
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildInstructionItem(
                            '1',
                            'Arrive at the venue 15 minutes before the event starts',
                          ),
                          const SizedBox(height: 12),
                          _buildInstructionItem(
                            '2',
                            'Show this QR code at the registration desk',
                          ),
                          const SizedBox(height: 12),
                          _buildInstructionItem(
                            '3',
                            'Collect your event kit and name badge',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildQRCodeWidget(String url, String fallbackRegistrationId) {
    debugPrint(
      '[EventPassScreen] _buildQRCodeWidget -> url: "$url", fallbackRegistrationId: "$fallbackRegistrationId"',
    );

    if (_svgContent != null && _svgContent!.isNotEmpty) {
      return SvgPicture.string(_svgContent!, width: 200, height: 200);
    }

    final effectiveData = url.isNotEmpty ? url : fallbackRegistrationId;

    if (url.isNotEmpty &&
        url.toLowerCase().contains('.svg') &&
        url.startsWith('http')) {
      return SvgPicture.network(
        url,
        width: 200,
        height: 200,
        placeholderBuilder: (BuildContext context) => const SizedBox(
          width: 200,
          height: 200,
          child: Center(
            child: CircularProgressIndicator(color: Color(0xFF00C590)),
          ),
        ),
      );
    }

    if (url.isNotEmpty && url.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: url,
        width: 200,
        height: 200,
        placeholder: (context, url) => const SizedBox(
          width: 200,
          height: 200,
          child: Center(
            child: CircularProgressIndicator(color: Color(0xFF00C590)),
          ),
        ),
        errorWidget: (context, errorUrl, error) {
          debugPrint(
            '[EventPassScreen] CachedNetworkImage error: $error. Falling back to vector QrImageView for data: $effectiveData',
          );
          return QrImageView(
            data: effectiveData.isNotEmpty ? effectiveData : 'PG-EVENT-PASS',
            version: QrVersions.auto,
            size: 200.0,
            backgroundColor: Colors.white,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: Color(0xFF00C590),
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: Color(0xFF0F172A),
            ),
          );
        },
      );
    }

    // Direct local high-res vector QR code generation via qr_flutter
    return QrImageView(
      data: effectiveData.isNotEmpty ? effectiveData : 'PG-EVENT-PASS',
      version: QrVersions.auto,
      size: 200.0,
      backgroundColor: Colors.white,
      eyeStyle: const QrEyeStyle(
        eyeShape: QrEyeShape.square,
        color: Color(0xFF00C590),
      ),
      dataModuleStyle: const QrDataModuleStyle(
        dataModuleShape: QrDataModuleShape.square,
        color: Color(0xFF0F172A),
      ),
    );
  }

  Widget _buildInstructionItem(String step, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 10,
          backgroundColor: const Color(0xFFECFDF5),
          child: Text(
            step,
            style: const TextStyle(
              color: Color(0xFF059669),
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Color(0xFF475569),
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
