import 'dart:math';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../../domain/entities/group_meeting_params.dart';
import '../../domain/usecases/create_group_meeting_usecase.dart';
import '../../domain/usecases/get_group_meeting_config_usecase.dart';

class CreateTableState extends Equatable {
  /// Null until the admin settings are loaded.
  final GroupMeetingConfig? config;
  final String? configError;
  final GroupMeetingDraft draft;
  final bool isSending;
  final String? error;
  final GroupMeetingEntity? created;

  const CreateTableState({
    this.config,
    this.configError,
    this.draft = const GroupMeetingDraft(),
    this.isSending = false,
    this.error,
    this.created,
  });

  @override
  List<Object?> get props => [
    config,
    configError,
    draft,
    isSending,
    error,
    created,
  ];
}

class CreateTableCubit extends Cubit<CreateTableState> {
  final CreateGroupMeetingUseCase _create;
  final GetGroupMeetingConfigUseCase _getConfig;

  /// Kept while the same table is sent again, so a retry never makes two.
  String _requestKey = _newKey();

  CreateTableCubit({
    required CreateGroupMeetingUseCase createMeeting,
    required GetGroupMeetingConfigUseCase getConfig,
  }) : _create = createMeeting,
       _getConfig = getConfig,
       super(const CreateTableState());

  Future<void> loadConfig() async {
    emit(CreateTableState(draft: state.draft));
    try {
      final config = await _getConfig();
      if (isClosed) return;
      final draft = state.draft;
      emit(
        CreateTableState(
          config: config,
          draft: draft.copyWith(
            guestSeats: draft.guestSeats.clamp(
              config.minGuests,
              config.maxGuests,
            ),
            billing: config.billingModes.contains(draft.billing)
                ? draft.billing
                : config.billingModes.first,
          ),
        ),
      );
    } catch (e, st) {
      if (isClosed) return;
      emit(
        CreateTableState(
          draft: state.draft,
          configError: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }

  static String _newKey() {
    final random = Random.secure();
    return List.generate(
      32,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
  }

  void titleChanged(String title) => _edit(state.draft.copyWith(title: title));

  void noteChanged(String note) => _edit(state.draft.copyWith(note: note));

  /// Picked Peers stay, since a number being typed passes through smaller ones.
  /// The review asks the host to sort out a mismatch.
  void seatsChanged(int seats) =>
      _edit(state.draft.copyWith(guestSeats: seats));

  void guestsChanged(List<GroupMeetingPeerEntity> guests) => _edit(
    state.draft.copyWith(guests: guests, sponsorIds: _sponsorsAmong(guests)),
  );

  void billingChanged(GroupMeetingBilling billing, List<String> sponsorIds) =>
      _edit(state.draft.copyWith(billing: billing, sponsorIds: sponsorIds));

  void timesChanged(List<DateTime> times) =>
      _edit(state.draft.copyWith(times: times));

  void placeChanged(GroupMeetingPlaceEntity place) =>
      _edit(state.draft.copyWith(place: place));

  Future<void> send() async {
    if (state.isSending) return;
    final draft = state.draft;
    final config = state.config;
    emit(CreateTableState(config: config, draft: draft, isSending: true));
    try {
      final created = await _create(draft, requestKey: _requestKey);
      if (isClosed) return;
      emit(CreateTableState(config: config, draft: draft, created: created));
    } catch (e, st) {
      if (isClosed) return;
      emit(
        CreateTableState(
          config: config,
          draft: draft,
          error: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }

  List<String> _sponsorsAmong(List<GroupMeetingPeerEntity> guests) {
    final ids = guests.map((g) => g.id).toSet();
    return state.draft.sponsorIds.where(ids.contains).toList();
  }

  void _edit(GroupMeetingDraft draft) {
    if (state.isSending || draft == state.draft) return;
    _requestKey = _newKey();
    emit(CreateTableState(config: state.config, draft: draft));
  }
}
