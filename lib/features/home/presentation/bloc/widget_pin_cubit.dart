import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/home_widget_pin_service.dart';

class WidgetPinState extends Equatable {
  /// Null until the phone has been asked.
  final bool? canPin;

  /// A message to show once, after the member tapped Add.
  final String? notice;

  const WidgetPinState({this.canPin, this.notice});

  @override
  List<Object?> get props => [canPin, notice];
}

/// Knows whether this phone can add a widget by itself, and asks it to.
class WidgetPinCubit extends Cubit<WidgetPinState> {
  final HomeWidgetPinService _service;

  WidgetPinCubit([this._service = const HomeWidgetPinService()])
    : super(const WidgetPinState());

  Future<void> load() async =>
      emit(WidgetPinState(canPin: await _service.canPin()));

  /// Adds [widget]: scan_card, record_meeting, todo or near_me.
  Future<void> add(String widget) async {
    final canPin = state.canPin ?? await _service.canPin();
    final accepted = canPin && await _service.pin(widget);
    emit(
      WidgetPinState(
        canPin: canPin,
        notice: accepted
            ? 'Choose where to put it on your home screen.'
            : canPin
            ? 'Your phone did not open the add box. Follow the steps below.'
            : 'This phone cannot add it from here. Follow the steps below.',
      ),
    );
  }
}
