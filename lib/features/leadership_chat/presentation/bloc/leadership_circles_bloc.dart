import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:unity/features/leadership_chat/domain/repositories/leadership_chat_repository.dart';
import 'package:unity/features/leadership_chat/data/datasources/leadership_chat_cache_service.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/circle_service.dart';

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

abstract class LeadershipCirclesEvent extends Equatable {
  const LeadershipCirclesEvent();
  @override
  List<Object?> get props => [];
}
class FetchLeadershipCirclesEvent extends LeadershipCirclesEvent {}

class LeadershipCirclesBloc extends Bloc<LeadershipCirclesEvent, LeadershipCirclesState> {
  final CircleService _circleService;
  final LeadershipChatRepository _repository;
  final LeadershipChatCacheService _cacheService;

  LeadershipCirclesBloc({
    required CircleService circleService,
    required LeadershipChatRepository repository,
    required LeadershipChatCacheService cacheService,
  }) : _circleService = circleService,
       _repository = repository,
       _cacheService = cacheService,
       super(LeadershipCirclesInitial()) {
    on<FetchLeadershipCirclesEvent>(_onFetchCircles);
  }

  Future<void> _onFetchCircles(FetchLeadershipCirclesEvent event, Emitter<LeadershipCirclesState> emit) async {
    final cachedCircles = _cacheService.getCachedCircles();
    if (cachedCircles.isNotEmpty) {
      emit(LeadershipCirclesLoaded(cachedCircles));
      return;
    }

    emit(LeadershipCirclesLoading());
    try {
      final allJoinedCircles = await _circleService.fetchMyCircles();
      final results = await Future.wait(allJoinedCircles.map((circle) async {
        try {
          final data = await _repository.getLeadershipMembers(circle.id);
          final currentUser = data['current_user'] ?? data;
          
          final bool isLeadershipMember = (currentUser is Map) && 
              (currentUser['is_leadership_member'] == true || 
               currentUser['is_leadership_member']?.toString() == '1' ||
               data['is_leadership_member'] == true ||
               data['is_leadership_member']?.toString() == '1');
          
          if (isLeadershipMember) {
            try {
              final messages = await _repository.getMessages(circle.id, page: 1);
              if (messages.isNotEmpty) {
                final lastMsg = messages.first;
                return circle.copyWith(
                  lastMessage: '${lastMsg.senderName}: ${lastMsg.messageText}',
                  lastMessageTime: lastMsg.createdAt,
                );
              }
            } catch (e) {
              return circle;
            }
            return circle;
          }
        } catch (e) {}
        return null;
      }));

      final List<CircleModel> leadershipCircles = results.whereType<CircleModel>().toList();
      _cacheService.setCachedCircles(leadershipCircles);
      emit(LeadershipCirclesLoaded(leadershipCircles));
    } catch (e) {
      emit(LeadershipCirclesError('Failed to fetch circles: $e'));
    }
  }
}
