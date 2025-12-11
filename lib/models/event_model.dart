class EventModel {
  final String id;
  final String title;
  final DateTime date;
  final String time;
  final String location;
  final String? address;
  final String? description;
  final String? imageUrl;
  final List<EventSpeaker>? speakers;
  final bool isOnline;
  final String? meetingLink;
  final bool isPast;

  EventModel({
    required this.id,
    required this.title,
    required this.date,
    required this.time,
    required this.location,
    this.address,
    this.description,
    this.imageUrl,
    this.speakers,
    this.isOnline = false,
    this.meetingLink,
    this.isPast = false,
  });
}

class EventSpeaker {
  final String id;
  final String name;
  final String title;
  final String? company;
  final String? avatarUrl;

  EventSpeaker({
    required this.id,
    required this.name,
    required this.title,
    this.company,
    this.avatarUrl,
  });
}

