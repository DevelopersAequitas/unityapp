import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/my_circles/my_circles_event.dart';
import 'package:unity/bloc/my_circles/my_circles_state.dart';
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/circle_chat_cache_service.dart';
import 'package:unity/services/circle_chat_service.dart';
import 'package:unity/services/circle_service.dart';

class MyCirclesBloc extends Bloc<MyCirclesEvent, MyCirclesState> {
  final CircleService _circleService;
  final CircleChatService _chatService;
  final CircleChatCacheService _cacheService;

  MyCirclesBloc({
    required CircleService circleService,
    required CircleChatService chatService,
    required CircleChatCacheService cacheService,
  })  : _circleService = circleService,
        _chatService = chatService,
        _cacheService = cacheService,
        super(MyCirclesInitial()) {
    on<FetchMyCirclesEvent>(_onFetchMyCircles);
    on<LoadMoreCirclesEvent>(_onLoadMoreCircles);
  }

  Future<void> _onFetchMyCircles(
    FetchMyCirclesEvent event,
    Emitter<MyCirclesState> emit,
  ) async {
    // 1. Emit cached circles first for instant UI response if not loaded yet
    if (state is! MyCirclesLoaded) {
      try {
        final cachedCircles = await _circleService.getCachedMyCircles();
        if (cachedCircles.isNotEmpty) {
          emit(MyCirclesLoaded(
            circles: cachedCircles,
            currentPage: 1,
            hasReachedMax: true,
            isFetchingMore: false,
          ));
        }
      } catch (_) {}
    }

    if (state is! MyCirclesLoaded) {
      emit(MyCirclesLoading());
    }

    try {
      // Note: CircleService.fetchMyCircles currently doesn't support pagination on backend.
      // We'll treat it as page 1 and set hasReachedMax to true for now.
      final circles = await _circleService.fetchMyCircles();
      
      final List<CircleModel> updatedCircles = [];
      
      for (final circle in circles) {
        try {
          final chatResult = await _chatService.getMessages(circle.id, page: 1);
          final List<CircleChatMessage> messages = chatResult['messages'] as List<CircleChatMessage>;
          
          if (messages.isNotEmpty) {
            final lastMsg = messages.reduce((a, b) => a.createdAt.isAfter(b.createdAt) ? a : b);
            final unreadCount = messages.where((m) => !m.isReadByMe && !m.isMine).length;
            
            updatedCircles.add(circle.copyWith(
              lastMessage: '${lastMsg.sender.name}: ${lastMsg.messageText}',
              lastMessageTime: lastMsg.createdAt,
              unreadCount: unreadCount,
            ));
          } else {
            updatedCircles.add(circle);
          }
        } catch (_) {
          updatedCircles.add(circle);
        }
      }

      // Sort: newest message first. If no message, put at bottom.
      updatedCircles.sort((a, b) {
        if (a.lastMessageTime == null && b.lastMessageTime == null) return 0;
        if (a.lastMessageTime == null) return 1;
        if (b.lastMessageTime == null) return -1;
        return b.lastMessageTime!.compareTo(a.lastMessageTime!);
      });

      _cacheService.setCachedCircles(updatedCircles);
      emit(MyCirclesLoaded(
        circles: updatedCircles,
        currentPage: 1,
        hasReachedMax: true, // Assuming one page for now as per current Service
        isFetchingMore: false,
      ));
    } catch (e) {
      if (state is! MyCirclesLoaded) {
        emit(MyCirclesError(e.toString()));
      }
    }
  }

  Future<void> _onLoadMoreCircles(
    LoadMoreCirclesEvent event,
    Emitter<MyCirclesState> emit,
  ) async {
    // If we already have backend support for /my-circles?page=N, implement it here.
    // For now, it's a no-op as fetchMyCircles returns all.
  }
}

