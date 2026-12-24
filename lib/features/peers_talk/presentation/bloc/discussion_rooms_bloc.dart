import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/discussion_failure.dart';
import '../../domain/entities/discussion_rooms_page_entity.dart';
import '../../domain/usecases/get_discussion_industries_use_case.dart';
import '../../domain/usecases/get_discussion_rooms_use_case.dart';
import 'discussion_rooms_event.dart';
import 'discussion_rooms_page_merge.dart';
import 'discussion_rooms_signal.dart';
import 'discussion_rooms_state.dart';

class DiscussionRoomsBloc
    extends Bloc<DiscussionRoomsEvent, DiscussionRoomsState> {
  DiscussionRoomsBloc({
    required GetDiscussionRoomsUseCase getRooms,
    required GetDiscussionIndustriesUseCase getIndustries,
  }) : _getRooms = getRooms,
       _getIndustries = getIndustries,
       super(const DiscussionRoomsState()) {
    on<DiscussionRoomsStarted>(_onStarted);
    on<DiscussionRoomsRequested>((e, emit) => _load(emit, more: e.more));
    on<DiscussionRoomsFilterSelected>(_onFilterSelected);
    on<DiscussionRoomsSearchChanged>(_onSearchChanged);
    on<DiscussionRoomsRoomCreated>(_onRoomCreated);
    on<DiscussionRoomsFormRequested>(_onFormRequested);
  }

  final GetDiscussionRoomsUseCase _getRooms;
  final GetDiscussionIndustriesUseCase _getIndustries;
  Timer? _debounce;
  int _generation = 0;
  String? _linkedRoomId, _chapterId, _profileIndustryId;

  String? get _industryId =>
      (state.isIndustryKnown ? state.industry?.id : _profileIndustryId)?.trim();

  Future<void> _onStarted(
    DiscussionRoomsStarted event,
    Emitter<DiscussionRoomsState> emit,
  ) async {
    _linkedRoomId = event.linkedRoomId;
    _chapterId = event.chapterId;
    _profileIndustryId = event.profileIndustryId;
    if (_chapterId != null) {
      emit(state.copyWith(filter: DiscussionRoomFilter.chapter));
    }
    await Future.wait([_loadIndustries(emit), _load(emit)]);
  }

  Future<void> _onFilterSelected(
    DiscussionRoomsFilterSelected event,
    Emitter<DiscussionRoomsState> emit,
  ) async {
    if (event.filter == DiscussionRoomFilter.industry &&
        (_industryId ?? '').isEmpty) {
      _signal(emit, DiscussionRoomsNotice(state.missingIndustryMessage));
      return;
    }
    _debounce?.cancel();
    emit(state.copyWith(filter: event.filter));
    await _load(emit);
  }

  Future<void> _onSearchChanged(
    DiscussionRoomsSearchChanged event,
    Emitter<DiscussionRoomsState> emit,
  ) async {
    _debounce?.cancel();
    emit(state.copyWith(search: event.search.trim()));
    if (state.search.isEmpty) return _load(emit);
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => add(const DiscussionRoomsRequested()),
    );
  }

  Future<void> _onRoomCreated(
    DiscussionRoomsRoomCreated event,
    Emitter<DiscussionRoomsState> emit,
  ) {
    emit(state.withCreated(event.roomId, scheduled: event.scheduled));
    return _load(emit);
  }

  Future<void> _onFormRequested(
    DiscussionRoomsFormRequested event,
    Emitter<DiscussionRoomsState> emit,
  ) async {
    if (state.isPreparingForm) return;
    emit(state.copyWith(isPreparingForm: true));
    if (state.industries.isEmpty) await _loadIndustries(emit);
    if (!state.isIndustryKnown) await _load(emit);
    emit(state.copyWith(isPreparingForm: false));
    _signal(emit, const DiscussionRoomsFormReady());
  }

  Future<void> _loadIndustries(Emitter<DiscussionRoomsState> emit) async {
    try {
      emit(state.copyWith(industries: await _getIndustries()));
    } catch (_) {
      // Discovery still works without category metadata.
    }
  }

  Future<void> _load(
    Emitter<DiscussionRoomsState> emit, {
    bool more = false,
  }) async {
    final generation = ++_generation;
    emit(state.startLoading(more: more));
    try {
      final page = await _getRooms(
        filter: state.filter,
        search: state.search,
        cursor: state.cursor,
        industryId: _industryId,
        chapterId: _chapterId,
      ).timeout(const Duration(seconds: 25));
      if (generation != _generation) return;
      emit(state.withPage(page));
    } catch (error) {
      if (generation != _generation) return;
      emit(
        state.copyWith(
          status: DiscussionRoomsStatus.error,
          error: () => discussionErrorMessage(error),
        ),
      );
    }
    final linkedRoomId = _linkedRoomId;
    if (more || linkedRoomId == null) return;
    _linkedRoomId = null;
    _signal(emit, DiscussionRoomsLinkReady(linkedRoomId));
  }

  /// The next state never repeats the signal, so it is handled once.
  void _signal(
    Emitter<DiscussionRoomsState> emit,
    DiscussionRoomsSignal signal,
  ) {
    emit(state.copyWith(signal: signal));
    emit(state.copyWith());
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
