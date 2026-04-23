import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/services/circle_leadership_chat_service.dart';
import 'package:unity/services/circle_chat_cache_service.dart';

// Events
abstract class LeadershipCirclesEvent extends Equatable {
  const LeadershipCirclesEvent();
  @override
  List<Object?> get props => [];
}

class FetchLeadershipCirclesEvent extends LeadershipCirclesEvent {}

// States
abstract class LeadershipCirclesState extends Equatable {
  const LeadershipCirclesState();
  @override
  List<Object?> get props => [];
}

class LeadershipCirclesInitial extends LeadershipCirclesState {}
class LeadershipCirclesLoading extends LeadershipCirclesState {}
class LeadershipCirclesLoaded extends LeadershipCirclesState {
  final List<CircleModel> circles;
  const LeadershipCirclesLoaded(this.circles);
  @override
  List<Object?> get props => [circles];
}
class LeadershipCirclesError extends LeadershipCirclesState {
  final String message;
  const LeadershipCirclesError(this.message);
  @override
  List<Object?> get props => [message];
}

// Bloc
class LeadershipCirclesBloc extends Bloc<LeadershipCirclesEvent, LeadershipCirclesState> {
  final CircleService _circleService;
  final CircleLeadershipChatService _leadershipService;
  final CircleChatCacheService _cacheService;

  LeadershipCirclesBloc({
    required CircleService circleService,
    required CircleLeadershipChatService leadershipService,
    required CircleChatCacheService cacheService,
  }) : _circleService = circleService,
       _leadershipService = leadershipService,
       _cacheService = cacheService,
       super(LeadershipCirclesInitial()) {
    on<FetchLeadershipCirclesEvent>(_onFetchCircles);
  }

  Future<void> _onFetchCircles(
    FetchLeadershipCirclesEvent event,
    Emitter<LeadershipCirclesState> emit,
  ) async {
    final cachedCircles = _cacheService.getCachedLeadershipCircles();
    if (cachedCircles.isNotEmpty && state is LeadershipCirclesInitial) {
      emit(LeadershipCirclesLoaded(cachedCircles));
    } else if (state is! LeadershipCirclesLoaded) {
      emit(LeadershipCirclesLoading());
    }

    try {
      final allJoinedCircles = await _circleService.fetchMyCircles();
      final List<CircleModel> leadershipCircles = [];

      // Check each circle's leadership status in parallel for better performance
      final checks = allJoinedCircles.map((circle) async {
        try {
          final data = await _leadershipService.getLeadershipMembers(circle.id);
          if (data['current_user']?['is_leadership_member'] == true) {
            // Also fetch last message if possible
            final msgData = await _leadershipService.getMessages(circle.id, page: 1);
            final items = msgData['messages'] as List;
            if (items.isNotEmpty) {
               final lastMsg = items.first;
               return circle.copyWith(
                 lastMessage: '${lastMsg.sender.name}: ${lastMsg.messageText}',
                 lastMessageTime: lastMsg.createdAt,
               );
            }
            return circle;
          }
        } catch (_) {}
        return null;
      });

      final results = await Future.wait(checks);
      leadershipCircles.addAll(results.whereType<CircleModel>());

      _cacheService.setCachedLeadershipCircles(leadershipCircles);
      emit(LeadershipCirclesLoaded(leadershipCircles));
    } catch (e) {
      if (state is! LeadershipCirclesLoaded) {
        emit(LeadershipCirclesError(e.toString()));
      }
    }
  }
}
