import 'package:equatable/equatable.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/models/member_model.dart';

abstract class ChatListState extends Equatable {
  const ChatListState();

  @override
  List<Object?> get props => [];
}

class ChatListInitial extends ChatListState {}

class ChatListLoading extends ChatListState {}

class ChatListLoaded extends ChatListState {
  final List<MemberListItem> users;
  final List<MemberListItem> filteredUsers;
  final Map<String, Chat> chatByUserId;
  final String searchQuery;
  final bool isOpeningChat;
  final String? error;

  const ChatListLoaded({
    required this.users,
    required this.filteredUsers,
    required this.chatByUserId,
    this.searchQuery = '',
    this.isOpeningChat = false,
    this.error,
  });

  ChatListLoaded copyWith({
    List<MemberListItem>? users,
    List<MemberListItem>? filteredUsers,
    Map<String, Chat>? chatByUserId,
    String? searchQuery,
    bool? isOpeningChat,
    String? error,
  }) {
    return ChatListLoaded(
      users: users ?? this.users,
      filteredUsers: filteredUsers ?? this.filteredUsers,
      chatByUserId: chatByUserId ?? this.chatByUserId,
      searchQuery: searchQuery ?? this.searchQuery,
      isOpeningChat: isOpeningChat ?? this.isOpeningChat,
      error: error,
    );
  }

  @override
  List<Object?> get props => [users, filteredUsers, chatByUserId, searchQuery, isOpeningChat, error];
}

class ChatListError extends ChatListState {
  final String message;
  const ChatListError(this.message);

  @override
  List<Object?> get props => [message];
}

class OpenChatSuccess extends ChatListState {
  final Chat chat;
  const OpenChatSuccess(this.chat);

  @override
  List<Object?> get props => [chat];
}
