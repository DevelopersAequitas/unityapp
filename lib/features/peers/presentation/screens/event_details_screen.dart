import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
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
import 'package:unity/features/peers/presentation/widgets/events/event_cta_button.dart';

import 'package:share_plus/share_plus.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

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
    return BlocBuilder<EventBloc, EventBlocState>(
      builder: (context, state) {
        if (state is EventLoaded) {
          final match = state.events.firstWhere(
            (e) =>
                e.occurrenceId == _currentEvent.occurrenceId ||
                e.eventId == _currentEvent.eventId,
            orElse: () => _currentEvent,
          );
          _currentEvent = match;
        }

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
                icon: const Icon(
                  Icons.share_outlined,
                  color: Color(0xFF1F2937),
                ),
                onPressed: () async {
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) => const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  );

                  try {
                    final imageUrl = _currentEvent.resolvedImageUrl;
                    String? localPath;
                    if (imageUrl.startsWith('http')) {
                      final file = await DefaultCacheManager().getSingleFile(
                        imageUrl,
                      );
                      localPath = file.path;
                    }

                    if (context.mounted) {
                      Navigator.pop(context); // Dismiss loading dialog
                    }

                    final title = _currentEvent.title;
                    final date = _currentEvent.displayDate;
                    final time = _currentEvent.displayTime;
                    final venue =
                        _currentEvent.locationText ??
                        _currentEvent.location?.venueName ??
                        '';
                    final locationInfo = venue.isNotEmpty
                        ? '\nLocation: $venue'
                        : '';
                    final shareText =
                        'Check out this event: "$title"\nDate: $date\nTime: $time$locationInfo\n\nJoin us on Peers Global Unity!';

                    if (localPath != null) {
                      await SharePlus.instance.share(
                        ShareParams(text: shareText, files: [XFile(localPath)]),
                      );
                    } else {
                      await SharePlus.instance.share(
                        ShareParams(text: shareText),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      Navigator.pop(context); // Dismiss loading dialog
                    }
                    final title = _currentEvent.title;
                    final date = _currentEvent.displayDate;
                    final time = _currentEvent.displayTime;
                    final venue =
                        _currentEvent.locationText ??
                        _currentEvent.location?.venueName ??
                        '';
                    final locationInfo = venue.isNotEmpty
                        ? '\nLocation: $venue'
                        : '';
                    final shareText =
                        'Check out this event: "$title"\nDate: $date\nTime: $time$locationInfo\n\nJoin us on Peers Global Unity!';

                    await SharePlus.instance.share(
                      ShareParams(text: shareText),
                    );
                  }
                },
              ),
            ],
          ),
          body: SingleChildScrollView(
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
                EventDetailsWhatYoullGain(
                  whatYoullGain: _currentEvent.whatYoullGain,
                ),
                EventDetailsOrganizer(organizer: _currentEvent.organizer),

                // Brochure & RSVP Panel
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20.0,
                    vertical: 16.0,
                  ),
                  child: Column(
                    children: [
                      // Center(
                      //   child: Text(
                      //     widget.isCirclePeer
                      //         ? 'Free for Members'
                      //         : '₹${_currentEvent.ticketPrice} for Guests',
                      //     style: const TextStyle(
                      //       color: Color(0xFF4B5563),
                      //       fontWeight: FontWeight.bold,
                      //       fontSize: 15,
                      //     ),
                      //   ),
                      // ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: EventCTAButton(
                          event: _currentEvent,
                          isRegisteringThisEvent:
                              state is EventLoaded &&
                              state.isOccurrenceRegistering(
                                _currentEvent.occurrenceId,
                              ),
                          isLive:
                              DateTime.now().isAfter(_currentEvent.startAt) &&
                              DateTime.now().isBefore(_currentEvent.endAt),
                          isRegistered:
                              _currentEvent.userRegistration?.isRegistered ==
                              true,
                          isCirclePeer: widget.isCirclePeer,
                          hasAnyCircle: widget.hasAnyCircle,
                          onRegisterTap: widget.onRegisterTap,
                          onShowQRCodeTap: widget.onShowQRCodeTap,
                          onCancelAttendanceTap: widget.onCancelAttendanceTap,
                          onOpenUrl: widget.onOpenUrl,
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
