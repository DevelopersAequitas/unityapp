import 'dart:math';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../../domain/entities/group_meeting_params.dart';
import '../../domain/usecases/create_group_meeting_usecase.dart';
import '../../domain/usecases/get_group_meeting_config_usecase.dart';
import 'create_group_meeting_state.dart';

export 'create_group_meeting_state.dart';

/// The create flow: one draft, filled in step by step.
class CreateGroupMeetingCubit extends Cubit<CreateGroupMeetingState> {
  final CreateGroupMeetingUseCase createMeeting;
  final GetGroupMeetingConfigUseCase getConfig;

  /// Kept while the same meeting is sent again, so a retry never makes two.
  String _requestKey = _newKey();

  CreateGroupMeetingCubit({
    required this.createMeeting,
    required this.getConfig,
  }) : super(const CreateGroupMeetingState());

  static String _newKey() {
    final random = Random.secure();
    return List.generate(
      32,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
  }

  Future<void> loadConfig() async {
    emit(state.next());
    try {
      final config = await getConfig();
      if (isClosed) return;
      final draft = state.draft;
      final seats = draft.guestSeats.clamp(config.minGuests, config.maxGuests);
      emit(
        state.next(
          config: config,
          draft: draft.copyWith(
            guestSeats: seats,
            billing: config.billingModes.contains(draft.billing)
                ? draft.billing
                : config.billingModes.first,
          ),
        ),
      );
    } catch (e, st) {
      if (isClosed) return;
      emit(state.next(configError: AppErrorHandler.getDisplayMessage(e, st)));
    }
  }

  void typeChanged(GroupMeetingType type) => _edit(state.draft.withType(type));

  void hostChoiceChanged(String choice) =>
      _edit(state.draft.withHostChoice(choice));

  void titleChanged(String title) => _edit(state.draft.copyWith(title: title));

  void noteChanged(String note) => _edit(state.draft.copyWith(note: note));

  /// Picked Peers stay, since a number being typed passes through smaller ones.
  void seatsChanged(int seats) =>
      _edit(state.draft.copyWith(guestSeats: seats));

  void guestsChanged(List<GroupMeetingPeerEntity> guests) {
    final ids = guests.map((g) => g.id).toSet();
    final sponsors = state.draft.sponsorIds.where(ids.contains).toList();
    _edit(state.draft.copyWith(guests: guests, sponsorIds: sponsors));
  }

  void billingChanged(GroupMeetingBilling billing, List<String> sponsorIds) =>
      _edit(state.draft.copyWith(billing: billing, sponsorIds: sponsorIds));

  void timesChanged(List<DateTime> times) =>
      _edit(state.draft.copyWith(times: times));

  void placeChanged(GroupMeetingPlaceEntity place) =>
      _edit(state.draft.copyWith(place: place));

  void _edit(GroupMeetingDraft draft) {
    if (state.isSending || draft == state.draft) return;
    _requestKey = _newKey();
    emit(state.next(draft: draft));
  }

  void continued() {
    final config = state.config;
    if (config == null || state.step.isLast) return;
    final problem = state.draft.problemIn(state.step, config);
    emit(
      problem != null
          ? state.next(problem: problem)
          : state.next(step: GroupMeetingStep.values[state.step.index + 1]),
    );
  }

  void wentBack() {
    if (state.isSending || state.step.isFirst) return;
    emit(state.next(step: GroupMeetingStep.values[state.step.index - 1]));
  }

  void openedStep(GroupMeetingStep step) {
    if (!state.isSending) emit(state.next(step: step));
  }

  Future<void> send() async {
    final config = state.config;
    if (state.isSending || config == null) return;
    // A time can pass while the review is open.
    final incomplete = state.draft.firstIncomplete(config);
    if (incomplete != null) {
      final problem = state.draft.problemIn(incomplete, config);
      emit(state.next(step: incomplete, problem: problem));
      return;
    }
    emit(state.next(isSending: true));
    try {
      final created = await createMeeting(state.draft, requestKey: _requestKey);
      if (!isClosed) emit(state.next(created: created));
    } catch (e, st) {
      if (isClosed) return;
      emit(state.next(error: AppErrorHandler.getDisplayMessage(e, st)));
    }
  }
}
