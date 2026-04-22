import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/my_circles/my_circles_event.dart';
import 'package:unity/bloc/my_circles/my_circles_state.dart';
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/circle_chat_service.dart';
import 'package:unity/services/circle_service.dart';

class MyCirclesBloc extends Bloc<MyCirclesEvent, MyCirclesState> {
  final CircleService _circleService;
  final CircleChatService _chatService;

  MyCirclesBloc({
    required CircleService circleService,
    required CircleChatService chatService,
  })  : _circleService = circleService,
        _chatService = chatService,
        super(MyCirclesInitial()) {
    on<FetchMyCirclesEvent>(_onFetchMyCircles);
  }

  Future<void> _onFetchMyCircles(
    FetchMyCirclesEvent event,
    Emitter<MyCirclesState> emit,
  ) async {
    emit(MyCirclesLoading());
    try {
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

      emit(MyCirclesLoaded(updatedCircles));
    } catch (e) {
      emit(MyCirclesError(e.toString()));
    }
  }
}
