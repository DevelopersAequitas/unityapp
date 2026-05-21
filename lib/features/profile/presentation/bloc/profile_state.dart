import 'package:equatable/equatable.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/domain/entities/follower_entity.dart';
import 'package:unity/features/profile/domain/entities/activity_summary_entity.dart';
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
  final List<FollowerEntity> followers;
  final int totalConnections;
  final String? referralCode;
  final ActivitySummaryEntity? activitySummary;
  final bool isLoadingPosts;
  final bool isLoadingConnections;
  final bool isLoadingFollowers;
  final bool isLoadingActivitySummary;
  final bool isRefreshingMembership;
  final bool isDownloadingImage;
  final int totalFollowers;
  final bool isConnecting;
  final bool isActionLoading;

  const ProfileSuccess({
    required this.profile,
    this.posts = const [],
    this.followers = const [],
    this.totalConnections = 0,
    this.totalFollowers = 0,
    this.referralCode,
    this.activitySummary,
    this.isLoadingPosts = false,
    this.isLoadingConnections = false,
    this.isLoadingFollowers = false,
    this.isLoadingActivitySummary = false,
    this.isRefreshingMembership = false,
    this.isDownloadingImage = false,
    this.isConnecting = false,
    this.isActionLoading = false,
  });

  ProfileSuccess copyWith({
    ProfileEntity? profile,
    List<PostModel>? posts,
    List<FollowerEntity>? followers,
    int? totalConnections,
    int? totalFollowers,
    String? referralCode,
    ActivitySummaryEntity? activitySummary,
    bool? isLoadingPosts,
    bool? isLoadingConnections,
    bool? isLoadingFollowers,
    bool? isLoadingActivitySummary,
    bool? isRefreshingMembership,
    bool? isDownloadingImage,
    bool? isConnecting,
    bool? isActionLoading,
  }) {
    return ProfileSuccess(
      profile: profile ?? this.profile,
      posts: posts ?? this.posts,
      followers: followers ?? this.followers,
      totalConnections: totalConnections ?? this.totalConnections,
      totalFollowers: totalFollowers ?? this.totalFollowers,
      referralCode: referralCode ?? this.referralCode,
      activitySummary: activitySummary ?? this.activitySummary,
      isLoadingPosts: isLoadingPosts ?? this.isLoadingPosts,
      isLoadingConnections: isLoadingConnections ?? this.isLoadingConnections,
      isLoadingFollowers: isLoadingFollowers ?? this.isLoadingFollowers,
      isLoadingActivitySummary:
          isLoadingActivitySummary ?? this.isLoadingActivitySummary,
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
    followers,
    totalConnections,
    totalFollowers,
    referralCode,
    activitySummary,
    isLoadingPosts,
    isLoadingConnections,
    isLoadingFollowers,
    isLoadingActivitySummary,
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

class ProfileBlockSuccess extends ProfileState {
  final String message;

  const ProfileBlockSuccess(this.message);

  @override
  List<Object?> get props => [message];
}
