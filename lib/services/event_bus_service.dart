import 'dart:async';

enum AppEventType {
  newChat,
  newNotification,
  newMeetingRequest,
  newConnectionRequest,
  refreshAll,
  showInAppNotification
}

class AppEvent {
  final AppEventType type;
  final dynamic data;

  AppEvent(this.type, {this.data});
}

class EventBusService {
  EventBusService._internal();
  static final EventBusService instance = EventBusService._internal();

  final _eventController = StreamController<AppEvent>.broadcast();

  Stream<AppEvent> get eventStream => _eventController.stream;

  void emit(AppEvent event) {
    _eventController.add(event);
  }

  void dispose() {
    _eventController.close();
  }
}
