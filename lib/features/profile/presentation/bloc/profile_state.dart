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
  final bool isLoadingFollowers;
  final bool isRefreshingMembership;
  final bool isDownloadingImage;
  final int totalFollowers;
  final bool isConnecting;
  final bool isActionLoading;

  const ProfileSuccess({
    required this.profile,
    this.posts = const [],
    this.totalConnections = 0,
    this.totalFollowers = 0,
    this.referralCode,
    this.isLoadingPosts = false,
    this.isLoadingConnections = false,
    this.isLoadingFollowers = false,
    this.isRefreshingMembership = false,
    this.isDownloadingImage = false,
    this.isConnecting = false,
    this.isActionLoading = false,
  });

  ProfileSuccess copyWith({
    ProfileEntity? profile,
    List<PostModel>? posts,
    int? totalConnections,
    int? totalFollowers,
    String? referralCode,
    bool? isLoadingPosts,
    bool? isLoadingConnections,
    bool? isLoadingFollowers,
    bool? isRefreshingMembership,
    bool? isDownloadingImage,
    bool? isConnecting,
    bool? isActionLoading,
  }) {
    return ProfileSuccess(
      profile: profile ?? this.profile,
      posts: posts ?? this.posts,
      totalConnections: totalConnections ?? this.totalConnections,
      totalFollowers: totalFollowers ?? this.totalFollowers,
      referralCode: referralCode ?? this.referralCode,
      isLoadingPosts: isLoadingPosts ?? this.isLoadingPosts,
      isLoadingConnections: isLoadingConnections ?? this.isLoadingConnections,
      isLoadingFollowers: isLoadingFollowers ?? this.isLoadingFollowers,
      isRefreshingMembership:
          isRefreshingMembership ?? this.isRefreshingMembership,
      isDownloadingImage: isDownloadingImage ?? this.isDownloadingImage,
      isConnecting: isConnecting ?? this.isConnecting,
      isActionLoading: isActionLoading ?? this.isActionLoading,
    );
  }

  @override
  List<Object?> get props => [
    profile,
    posts,
    totalConnections,
    totalFollowers,
    referralCode,
    isLoadingPosts,
    isLoadingConnections,
    isLoadingFollowers,
    isRefreshingMembership,
    isDownloadingImage,
    isConnecting,
    isActionLoading,
  ];
}

class ProfileError extends ProfileState {
  final String message;

  const ProfileError(this.message);

  @override
  List<Object?> get props => [message];
}
