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
                  final file = await DefaultCacheManager().getSingleFile(imageUrl);
                  localPath = file.path;
                }

                if (context.mounted) Navigator.pop(context); // Dismiss loading dialog

                final title = _currentEvent.title;
                final date = _currentEvent.displayDate;
                final time = _currentEvent.displayTime;
                final venue = _currentEvent.locationText ?? _currentEvent.location?.venueName ?? '';
                final locationInfo = venue.isNotEmpty ? '\nLocation: $venue' : '';
                final shareText = 'Check out this event: "$title"\nDate: $date\nTime: $time$locationInfo\n\nJoin us on Peers Global Unity!';

                if (localPath != null) {
                  await SharePlus.instance.share(
                    ShareParams(
                      text: shareText,
                      files: [XFile(localPath)],
                    ),
                  );
                } else {
                  await SharePlus.instance.share(ShareParams(text: shareText));
                }
              } catch (e) {
                if (context.mounted) Navigator.pop(context); // Dismiss loading dialog
                final title = _currentEvent.title;
                final date = _currentEvent.displayDate;
                final time = _currentEvent.displayTime;
                final venue = _currentEvent.locationText ?? _currentEvent.location?.venueName ?? '';
                final locationInfo = venue.isNotEmpty ? '\nLocation: $venue' : '';
                final shareText = 'Check out this event: "$title"\nDate: $date\nTime: $time$locationInfo\n\nJoin us on Peers Global Unity!';
                
                await SharePlus.instance.share(ShareParams(text: shareText));
              }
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
            if (updatedEvent.userRegistration?.isRegistered !=
                _currentEvent.userRegistration?.isRegistered) {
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
                    // SizedBox(
                    //   width: double.infinity,
                    //   child: ElevatedButton.icon(
                    //     onPressed: () {
                    //       AppSnackBar.showInfo(context, 'Downloading event brochure...');
                    //     },
                    //     icon: const Icon(Icons.download, color: Color(0xFF1F2937)),
                    //     label: const Text(
                    //       'Download Event Brochure',
                    //       style: TextStyle(
                    //         color: Color(0xFF1F2937),
                    //         fontWeight: FontWeight.bold,
                    //       ),
                    //     ),
                    //     style: ElevatedButton.styleFrom(
                    //       backgroundColor: const Color(0xFFF3F4F6),
                    //       padding: const EdgeInsets.symmetric(vertical: 14),
                    //       shape: RoundedRectangleBorder(
                    //         borderRadius: BorderRadius.circular(12),
                    //       ),
                    //       elevation: 0,
                    //     ),
                    //   ),
                    // ),
                    // const SizedBox(height: 24),
                    Center(
                      child: Text(
                        widget.isCirclePeer
                            ? 'Free for Members'
                            : '₹${_currentEvent.ticketPrice} for Guests',
                        style: const TextStyle(
                          color: Color(0xFF4B5563),
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    BlocBuilder<EventBloc, EventBlocState>(
                      builder: (context, state) {
                        final isRegisteringGlobal =
                            state is EventLoaded && state.isRegistering;
                        final now = DateTime.now();
                        final isLive =
                            now.isAfter(_currentEvent.startAt) &&
                            now.isBefore(_currentEvent.endAt);

                        return SizedBox(
                          width: double.infinity,
                          child: EventCTAButton(
                            event: _currentEvent,
                            isRegisteringGlobal: isRegisteringGlobal,
                            isLive: isLive,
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
                        );
                      },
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
