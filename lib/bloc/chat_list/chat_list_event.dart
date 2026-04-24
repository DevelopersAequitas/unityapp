import 'package:equatable/equatable.dart';
import 'package:unity/models/member_model.dart';

abstract class ChatListEvent extends Equatable {
  const ChatListEvent();

  @override
  List<Object?> get props => [];
}

class FetchChatList extends ChatListEvent {
  final bool showLoading;
  const FetchChatList({this.showLoading = true});

  @override
  List<Object?> get props => [showLoading];
}

class SearchChatList extends ChatListEvent {
  final String query;
  const SearchChatList(this.query);

  @override
  List<Object?> get props => [query];
}

class OpenChatRequested extends ChatListEvent {
  final MemberListItem user;
  const OpenChatRequested(this.user);

  @override
  List<Object?> get props => [user];
}

// Event for periodic silent refreshes
class RefreshChatListSilently extends ChatListEvent {}

class LoadMoreChatList extends ChatListEvent {}

