import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/discussion_chat_entity.dart';
import '../../domain/entities/discussion_failure.dart';
import '../../domain/usecases/get_chat_messages_use_case.dart';
import '../../domain/usecases/react_to_chat_message_use_case.dart';
import '../../domain/usecases/send_chat_message_use_case.dart';
import '../../domain/usecases/watch_chat_access_use_case.dart';
import 'discussion_chat_event.dart';
import 'discussion_chat_state.dart';

typedef _Emit = Emitter<DiscussionChatState>;

class DiscussionChatBloc
    extends Bloc<DiscussionChatEvent, DiscussionChatState> {
  DiscussionChatBloc({
    required WatchChatAccessUseCase watchAccess,
    required GetChatMessagesUseCase getMessages,
    required SendChatMessageUseCase send,
    required ReactToChatMessageUseCase react,
  }) : _getMessages = getMessages,
       super(const DiscussionChatState()) {
    on<ChatStarted>((event, emit) {
      _timer ??= Timer.periodic(
        const Duration(seconds: 12),
        (_) => add(const ChatPageRequested()),
      );
      return emit.onEach(
        watchAccess(),
        onData: (access) => _onAccess(access, emit),
      );
    });
    on<ChatPageRequested>((event, emit) => _load(event.page, emit));
    on<ChatPinToggled>(
      (event, emit) => emit(state.copyWith(isPinning: !state.isPinning)),
    );
    on<ChatMessageSubmitted>((event, emit) async {
      final text = event.text.trim();
      if (text.isEmpty) return;
      await _submit(emit, () async {
        await send(text, pinned: state.isPinning);
        emit(
          state.copyWith(
            isPinning: false,
            outcome: const ChatMessageAccepted(),
          ),
        );
      });
    });
    on<ChatReactionToggled>(
      (event, emit) => _submit(emit, () => react(event.messageId, event.emoji)),
    );
  }

  final GetChatMessagesUseCase _getMessages;
  Timer? _timer;
  bool _loading = false, _reloads = false;

  void _onAccess(ChatAccessEntity access, _Emit emit) {
    final hasNews = access.revision != state.access.revision;
    emit(
      state.copyWith(
        access: access,
        isPinning: access.canPin && state.isPinning,
      ),
    );
    if (!access.isAvailable) {
      _timer?.cancel();
    } else if (hasNews) {
      add(const ChatPageRequested());
    }
  }

  Future<void> _load(int page, _Emit emit) async {
    if (!state.access.isAvailable) return;
    if (_loading) {
      _reloads = true;
      return;
    }
    _loading = true;
    // Background refreshes stay silent so the list does not flicker.
    if (page > 1 || state.pages.isEmpty) {
      emit(state.copyWith(status: DiscussionChatStatus.loading));
    }
    try {
      final result = await _getMessages(page);
      if (state.access.isAvailable) {
        emit(
          state.copyWith(
            status: DiscussionChatStatus.success,
            pages: {...state.pages, page: result.messages}
              ..removeWhere((number, _) => number > result.lastPage),
            lastPage: result.lastPage,
            loadCount: state.loadCount + 1,
            error: '',
          ),
        );
      }
    } catch (error) {
      emit(
        state.copyWith(
          status: DiscussionChatStatus.error,
          loadCount: state.loadCount + 1,
          error: discussionErrorMessage(error),
        ),
      );
    } finally {
      _loading = false;
    }
    if (!_reloads || emit.isDone) return;
    _reloads = false;
    await _load(1, emit);
  }

  Future<void> _submit(_Emit emit, Future<void> Function() action) async {
    if (state.isSending || !state.access.isAvailable) return;
    emit(state.copyWith(isSending: true));
    try {
      await action();
      if (emit.isDone) return;
      await _load(1, emit);
      emit(state.copyWith(isSending: false, outcome: const ChatListUpdated()));
    } catch (error) {
      emit(
        state.copyWith(
          isSending: false,
          outcome: ChatProblem(discussionErrorMessage(error)),
        ),
      );
    }
    emit(state.copyWith());
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
