import 'package:equatable/equatable.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/models/post_model.dart';

abstract class ProfileState extends Equatable {
  const ProfileState();

  @override
  List<Object?> get props => [];
}

class ProfileInitial extends ProfileState {}

class ProfileLoading extends ProfileState {}

class ProfileSuccess extends ProfileState {
  final ProfileEntity profile;
  final List<PostModel> posts;
  final int totalConnections;
  final String? referralCode;
  final bool isLoadingPosts;
  final bool isLoadingConnections;
  final bool isRefreshingMembership;

  const ProfileSuccess({
    required this.profile,
    this.posts = const [],
    this.totalConnections = 0,
    this.referralCode,
    this.isLoadingPosts = false,
    this.isLoadingConnections = false,
    this.isRefreshingMembership = false,
  });

  ProfileSuccess copyWith({
    ProfileEntity? profile,
    List<PostModel>? posts,
    int? totalConnections,
    String? referralCode,
    bool? isLoadingPosts,
    bool? isLoadingConnections,
    bool? isRefreshingMembership,
  }) {
    return ProfileSuccess(
      profile: profile ?? this.profile,
      posts: posts ?? this.posts,
      totalConnections: totalConnections ?? this.totalConnections,
      referralCode: referralCode ?? this.referralCode,
      isLoadingPosts: isLoadingPosts ?? this.isLoadingPosts,
      isLoadingConnections: isLoadingConnections ?? this.isLoadingConnections,
      isRefreshingMembership: isRefreshingMembership ?? this.isRefreshingMembership,
    );
  }

  @override
  List<Object?> get props => [
        profile,
        posts,
        totalConnections,
        referralCode,
        isLoadingPosts,
        isLoadingConnections,
        isRefreshingMembership,
      ];
}

class ProfileError extends ProfileState {
  final String message;

  const ProfileError(this.message);

  @override
  List<Object?> get props => [message];
}
