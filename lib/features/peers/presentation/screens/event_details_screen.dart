import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/models/event_model.dart';
import 'package:unity/features/peers/presentation/bloc/events/event_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/events/event_state.dart';

// Modular child widgets
import 'package:unity/features/peers/presentation/widgets/events/event_details_header.dart';
import 'package:unity/features/peers/presentation/widgets/events/event_details_about.dart';
import 'package:unity/features/peers/presentation/widgets/events/event_details_agenda.dart';
import 'package:unity/features/peers/presentation/widgets/events/event_details_speakers.dart';
import 'package:unity/features/peers/presentation/widgets/events/event_details_what_youll_gain.dart';
import 'package:unity/features/peers/presentation/widgets/events/event_details_organizer.dart';

class EventDetailsScreen extends StatefulWidget {
  final EventModel event;
  final bool isCirclePeer;
  final bool hasAnyCircle;
  final VoidCallback onRegisterTap;
  final VoidCallback onShowQRCodeTap;
  final VoidCallback onCancelAttendanceTap;
  final ValueChanged<String> onOpenUrl;

  const EventDetailsScreen({
    super.key,
    required this.event,
    required this.isCirclePeer,
    required this.hasAnyCircle,
    required this.onRegisterTap,
    required this.onShowQRCodeTap,
    required this.onCancelAttendanceTap,
    required this.onOpenUrl,
  });

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  late EventModel _currentEvent;

  @override
  void initState() {
    super.initState();
    _currentEvent = widget.event;
  }

  @override
  Widget build(BuildContext context) {
    final isRegistered = _currentEvent.userRegistration?.isRegistered == true;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SharedAppBar(
        backgroundColor: Colors.white,
        title: const Text(''),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F2937)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: Color(0xFF1F2937)),
            onPressed: () {
              AppSnackBar.showInfo(context, 'Event link copied to clipboard!');
            },
          ),
        ],
      ),
      body: BlocListener<EventBloc, EventBlocState>(
        listener: (context, state) {
          if (state is EventLoaded) {
            final updatedEvent = state.events.firstWhere(
              (e) => e.occurrenceId == _currentEvent.occurrenceId,
              orElse: () => _currentEvent,
            );
            if (updatedEvent.userRegistration?.isRegistered != _currentEvent.userRegistration?.isRegistered) {
              setState(() {
                _currentEvent = updatedEvent;
              });
            }
          }
        },
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EventDetailsHeader(
                event: _currentEvent,
                onOpenUrl: widget.onOpenUrl,
              ),
              EventDetailsAbout(description: _currentEvent.description),
              EventDetailsAgenda(agenda: _currentEvent.agenda),
              EventDetailsSpeakers(speakers: _currentEvent.speakers),
              EventDetailsWhatYoullGain(whatYoullGain: _currentEvent.whatYoullGain),
              EventDetailsOrganizer(organizer: _currentEvent.organizer),
              
              // Brochure & RSVP Panel
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          AppSnackBar.showInfo(context, 'Downloading event brochure...');
                        },
                        icon: const Icon(Icons.download, color: Color(0xFF1F2937)),
                        label: const Text(
                          'Download Event Brochure',
                          style: TextStyle(
                            color: Color(0xFF1F2937),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF3F4F6),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Center(
                      child: Text(
                        widget.isCirclePeer ? 'Free for Members' : '₹${_currentEvent.ticketPrice} for Guests',
                        style: const TextStyle(
                          color: Color(0xFF4B5563),
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isRegistered ? widget.onShowQRCodeTap : widget.onRegisterTap,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isRegistered ? const Color(0xFF6366F1) : const Color(0xFFFF2E93),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: isRegistered
                                ? Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: const [
                                      Icon(Icons.qr_code, color: Colors.white, size: 20),
                                      SizedBox(width: 8),
                                      Text(
                                        'View QR',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  )
                                : Text(
                                    widget.isCirclePeer ? "I'm Attendee" : "Register Now",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
