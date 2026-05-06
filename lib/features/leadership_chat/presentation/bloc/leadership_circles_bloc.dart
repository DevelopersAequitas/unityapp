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
  final int currentPage;
  final bool hasReachedMax;
  final bool isFetchingMore;

  const LeadershipCirclesLoaded({
    required this.circles,
    this.currentPage = 1,
    this.hasReachedMax = false,
    this.isFetchingMore = false,
  });

  LeadershipCirclesLoaded copyWith({
    List<CircleModel>? circles,
    int? currentPage,
    bool? hasReachedMax,
    bool? isFetchingMore,
  }) {
    return LeadershipCirclesLoaded(
      circles: circles ?? this.circles,
      currentPage: currentPage ?? this.currentPage,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      isFetchingMore: isFetchingMore ?? this.isFetchingMore,
    );
  }

  @override
  List<Object?> get props => [circles, currentPage, hasReachedMax, isFetchingMore];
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
class LoadMoreLeadershipCirclesEvent extends LeadershipCirclesEvent {}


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
    on<LoadMoreLeadershipCirclesEvent>(_onLoadMoreCircles);
  }

  Future<void> _onFetchCircles(FetchLeadershipCirclesEvent event, Emitter<LeadershipCirclesState> emit) async {
    final cachedCircles = _cacheService.getCachedCircles();
    if (cachedCircles.isNotEmpty) {
      emit(LeadershipCirclesLoaded(circles: cachedCircles));
    } else {
      emit(LeadershipCirclesLoading());
    }
    
    try {
      // Use the standard myCircles endpoint which is /circles/my
      final allJoinedCircles = await _circleService.fetchMyCircles();
      
      final results = await Future.wait(allJoinedCircles.map((circle) async {
        try {
          final data = await _repository.getLeadershipMembers(circle.id);
          
          // The API might return { "current_user": { ... } } or just the user object
          // or it might be wrapped in { "data": { ... } }
          final currentUser = data['current_user'] ?? data['user'] ?? data['member'] ?? data;
          
          if (currentUser is! Map) return null;

          final bool isLeadershipMember = 
              currentUser['is_leadership_member'] == true || 
              currentUser['is_leadership_member']?.toString() == '1' ||
              currentUser['is_director'] == true ||
              currentUser['is_director']?.toString() == '1' ||
              currentUser['is_founder'] == true ||
              currentUser['is_founder']?.toString() == '1' ||
              data['is_leadership_member'] == true ||
              data['is_leadership_member']?.toString() == '1';
          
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
              // If messages fail to load, still show the circle as a leadership circle
              return circle;
            }
            return circle;
          }
        } catch (e) {
          // 403 Forbidden is expected for circles where user isn't a leader
          // Any other error should be logged but not crash the whole list
        }
        return null;
      }));

      final List<CircleModel> leadershipCircles = results.whereType<CircleModel>().toList();
      
      // Sort by last message time if available
      leadershipCircles.sort((a, b) {
        if (a.lastMessageTime == null) return 1;
        if (b.lastMessageTime == null) return -1;
        return b.lastMessageTime!.compareTo(a.lastMessageTime!);
      });

      _cacheService.setCachedCircles(leadershipCircles);
      emit(LeadershipCirclesLoaded(
        circles: leadershipCircles,
        currentPage: 1,
        hasReachedMax: true,
        isFetchingMore: false,
      ));
    } catch (e) {
      emit(LeadershipCirclesError('Failed to fetch circles: $e'));
    }
  }

  Future<void> _onLoadMoreCircles(LoadMoreLeadershipCirclesEvent event, Emitter<LeadershipCirclesState> emit) async {
    // Placeholder for future pagination support
  }
}

