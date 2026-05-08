import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leadership_chat/data/datasources/leadership_chat_remote_datasource.dart';
import 'package:unity/features/leadership_chat/data/repositories_impl/leadership_chat_repository_impl.dart';
import 'package:unity/features/leadership_chat/domain/usecases/get_leadership_messages.dart';
import 'package:unity/features/leadership_chat/domain/usecases/leadership_chat_usecases.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_bloc.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_event.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_state.dart';
import 'package:unity/features/leadership_chat/presentation/widgets/leadership_app_bar.dart';
import 'package:unity/features/leadership_chat/presentation/widgets/leadership_chat_input.dart';
import 'package:unity/features/leadership_chat/presentation/widgets/leadership_message_list.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/voice_recording_service.dart';
import 'package:unity/theme/color/app_color.dart';

import 'package:unity/features/leadership_chat/data/datasources/leadership_chat_cache_service.dart';
// removed SharedAppBar import

class LeadershipChatScreen extends StatelessWidget {
  final CircleModel circle;

  const LeadershipChatScreen({super.key, required this.circle});

  @override
  Widget build(BuildContext context) {
    // Dependency Injection (Ideally handled by a DI container like get_it)
    final apiService = ApiService();
    final remoteDataSource = LeadershipChatRemoteDataSourceImpl(apiService);
    final repository = LeadershipChatRepositoryImpl(remoteDataSource);
    final cacheService = LeadershipChatCacheService();

    return BlocProvider(
      create: (context) => LeadershipChatBloc(
        getMessages: GetLeadershipMessages(repository),
        sendMessage: SendLeadershipMessage(repository),
        deleteMessages: DeleteLeadershipMessages(repository),
        getMembership: GetLeadershipMembership(repository),
        markAsRead: MarkLeadershipMessagesAsRead(repository),
        voiceService: VoiceRecordingService(),
        cacheService: cacheService,
      )..add(LoadLeadershipMessagesEvent(circleId: circle.id)),
      child: BlocBuilder<LeadershipChatBloc, LeadershipChatState>(
        builder: (context, state) {
          bool isSelectionMode = false;
          int selectedCount = 0;
          if (state is LeadershipChatLoaded) {
            isSelectionMode = state.isSelectionMode;
            selectedCount = state.selectedMessageIds.length;
          }

          return Scaffold(
            backgroundColor: const Color(0xFFF0F2F5),
            appBar: LeadershipAppBar(
              circle: circle,
              isSelectionMode: isSelectionMode,
              selectedCount: selectedCount,
            ),
            body: Column(
              children: [
                const Expanded(child: LeadershipMessageList()),
                if (state is LeadershipChatLoaded &&
                    state.canSendMessage &&
                    !isSelectionMode)
                  LeadershipChatInput(circleId: circle.id),
                if (state is LeadershipChatLoaded && !state.canSendMessage)
                  _ReadUserInfo(),
              ],
            ),
          );

        },
      ),
    );
  }
}

class _ReadUserInfo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.grey[100],
      child: const SafeArea(
        child: Text(
          'You can only read messages in this group.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColor.textSecondary, fontSize: 12),
        ),
      ),
    );
  }
}
