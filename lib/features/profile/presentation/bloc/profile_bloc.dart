import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/domain/entities/activity_summary_entity.dart';
import 'package:unity/features/profile/domain/entities/follower_entity.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/domain/usecases/get_my_followers_count_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_profile_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_user_posts_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_member_detail_usecase.dart';
import 'package:unity/features/profile/domain/usecases/refresh_membership_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_my_connections_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_referral_code_usecase.dart';
import 'package:unity/features/profile/domain/usecases/generate_referral_code_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_cached_profile_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_joined_circles_usecase.dart';
import 'package:unity/features/profile/domain/usecases/follow_user_usecase.dart';
import 'package:unity/features/profile/domain/usecases/unfollow_user_usecase.dart';
import 'package:unity/features/profile/domain/usecases/connect_user_usecase.dart';
import 'package:unity/features/profile/domain/usecases/block_user_usecase.dart';
import 'package:unity/features/profile/domain/usecases/unblock_user_usecase.dart';
import 'package:unity/features/profile/domain/usecases/remove_connection_usecase.dart';
import 'package:unity/features/profile/domain/usecases/cancel_connection_request_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_followers_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_activity_summary_usecase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/models/connection_model.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/services/database_service.dart';
import 'package:unity/features/profile/data/models/profile_model.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:unity/features/profile/data/repositories_impl/profile_repository_impl.dart';
import 'package:unity/services/auth_storage.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  static ProfileBloc create() {
    final dataSource = ProfileRemoteDataSourceImpl();
    final repository = ProfileRepositoryImpl(remoteDataSource: dataSource);
    return ProfileBloc(
      getProfileUseCase: GetProfileUseCase(repository),
      getUserPostsUseCase: GetUserPostsUseCase(repository),
      getMemberDetailUseCase: GetMemberDetailUseCase(repository),
      refreshMembershipUseCase: RefreshMembershipUseCase(repository),
      getMyConnectionsUseCase: GetMyConnectionsUseCase(repository),
      getReferralCodeUseCase: GetReferralCodeUseCase(repository),
      generateReferralCodeUseCase: GenerateReferralCodeUseCase(repository),
      getCachedProfileUseCase: GetCachedProfileUseCase(repository),
      getJoinedCirclesUseCase: GetJoinedCirclesUseCase(repository: repository),
      getMyFollowersCountUseCase: GetMyFollowersCountUseCase(repository),
      followUserUseCase: FollowUserUseCase(repository),
      unfollowUserUseCase: UnfollowUserUseCase(repository),
      connectUserUseCase: ConnectUserUseCase(repository),
      blockUserUseCase: BlockUserUseCase(repository),
      unblockUserUseCase: UnblockUserUseCase(repository),
      removeConnectionUseCase: RemoveConnectionUseCase(repository),
      cancelConnectionRequestUseCase: CancelConnectionRequestUseCase(
        repository,
      ),
      getFollowersUseCase: GetFollowersUseCase(repository),
      getActivitySummaryUseCase: GetActivitySummaryUseCase(repository),
    );
  }

  final GetProfileUseCase getProfileUseCase;
  final GetUserPostsUseCase getUserPostsUseCase;
  final GetMemberDetailUseCase getMemberDetailUseCase;
  final RefreshMembershipUseCase refreshMembershipUseCase;
  final GetMyConnectionsUseCase getMyConnectionsUseCase;
  final GetReferralCodeUseCase getReferralCodeUseCase;
  final GenerateReferralCodeUseCase generateReferralCodeUseCase;
  final GetCachedProfileUseCase getCachedProfileUseCase;
  final GetJoinedCirclesUseCase getJoinedCirclesUseCase;
  final GetMyFollowersCountUseCase getMyFollowersCountUseCase;
  final FollowUserUseCase followUserUseCase;
  final UnfollowUserUseCase unfollowUserUseCase;
  final ConnectUserUseCase connectUserUseCase;
  final BlockUserUseCase blockUserUseCase;
  final UnblockUserUseCase unblockUserUseCase;
  final RemoveConnectionUseCase removeConnectionUseCase;
  final CancelConnectionRequestUseCase cancelConnectionRequestUseCase;
  final GetFollowersUseCase getFollowersUseCase;
  final GetActivitySummaryUseCase getActivitySummaryUseCase;

  ProfileBloc({
    required this.getProfileUseCase,
    required this.getUserPostsUseCase,
    required this.getMemberDetailUseCase,
    required this.refreshMembershipUseCase,
    required this.getMyConnectionsUseCase,
    required this.getReferralCodeUseCase,
    required this.generateReferralCodeUseCase,
    required this.getCachedProfileUseCase,
    required this.getJoinedCirclesUseCase,
    required this.getMyFollowersCountUseCase,
    required this.followUserUseCase,
    required this.unfollowUserUseCase,
    required this.connectUserUseCase,
    required this.blockUserUseCase,
    required this.unblockUserUseCase,
    required this.removeConnectionUseCase,
    required this.cancelConnectionRequestUseCase,
    required this.getFollowersUseCase,
    required this.getActivitySummaryUseCase,
  }) : super(ProfileInitial()) {
    debugPrint('DEBUG: ProfileBloc constructed: $hashCode');
    on<LoadProfileEvent>(_onLoadProfile);
    on<RefreshMembershipEvent>(_onRefreshMembership);
    on<LoadReferralEvent>(_onLoadReferral);
    on<SetDownloadingImageEvent>(_onSetDownloadingImage);
    on<ToggleFollowEvent>(_onToggleFollow);
    on<ConnectUserEvent>(_onConnectUser);
    on<BlockUserEvent>(_onBlockUser);
    on<UnblockUserEvent>(_onUnblockUser);
    on<RemoveConnectionEvent>(_onRemoveConnection);
    on<CancelConnectionRequestEvent>(_onCancelConnectionRequest);
    on<SetInitialFollowStatus>(_onSetInitialFollowStatus);
    on<FetchFollowersEvent>(_onFetchFollowers);
    on<FetchActivitySummaryEvent>(_onFetchActivitySummary);
  }

  void _onSetInitialFollowStatus(
    SetInitialFollowStatus event,
    Emitter<ProfileState> emit,
  ) {
    final currentState = state;
    if (currentState is ProfileSuccess) {
      emit(
        currentState.copyWith(
          profile: currentState.profile.copyWith(
            isFollowing: event.isFollowing,
          ),
        ),
      );
    }
  }

  void _onSetDownloadingImage(
    SetDownloadingImageEvent event,
    Emitter<ProfileState> emit,
  ) {
    if (state is ProfileSuccess) {
      emit(
        (state as ProfileSuccess).copyWith(
          isDownloadingImage: event.isDownloading,
        ),
      );
    }
  }

  Future<void> _onToggleFollow(
    ToggleFollowEvent event,
    Emitter<ProfileState> emit,
  ) async {
    debugPrint(
      'DEBUG: ProfileBloc(${hashCode}) ToggleFollowEvent for userId: ${event.userId}',
    );
    final currentState = state;
    if (currentState is! ProfileSuccess) {
      debugPrint(
        'DEBUG: State is not ProfileSuccess, ignoring toggle follow event',
      );
      return;
    }
    final isTargetingCurrentProfile =
        currentState.profile.id.trim().toLowerCase() ==
        event.userId.trim().toLowerCase();

    if (!isTargetingCurrentProfile) {
      debugPrint(
        'DEBUG: Target ID does not match current profile, ignoring toggle follow',
      );
      return;
    }

    final wasFollowing = currentState.profile.isFollowing;

    // Optimistic update
    debugPrint(
      'DEBUG: Performing optimistic follow toggle update in ProfileBloc',
    );
    final updatedProfile = currentState.profile.copyWith(
      isFollowing: !wasFollowing,
      followersCount: wasFollowing
          ? (currentState.profile.followersCount - 1).clamp(0, 999999)
          : currentState.profile.followersCount + 1,
    );
    emit(currentState.copyWith(profile: updatedProfile, isActionLoading: true));

    try {
      if (wasFollowing) {
        debugPrint(
          'DEBUG: Calling Unfollow API from ProfileBloc for ${event.userId}',
        );
        await unfollowUserUseCase(event.userId);
        debugPrint('DEBUG: Unfollow API success in ProfileBloc');
      } else {
        debugPrint(
          'DEBUG: Calling Follow API from ProfileBloc for ${event.userId}',
        );
        await followUserUseCase(event.userId);
        debugPrint('DEBUG: Follow API success in ProfileBloc');
      }
      final s = state;
      if (s is ProfileSuccess &&
          s.profile.id.trim().toLowerCase() ==
              event.userId.trim().toLowerCase()) {
        emit(s.copyWith(isActionLoading: false));
      }
    } catch (e) {
      debugPrint('DEBUG: Follow/Unfollow API FAILED in ProfileBloc: $e');
      // Rollback on error
      final rollbackState = state;
      if (rollbackState is ProfileSuccess &&
          rollbackState.profile.id.trim().toLowerCase() ==
              event.userId.trim().toLowerCase()) {
        final rolledBackProfile = rollbackState.profile.copyWith(
          isFollowing: wasFollowing,
          followersCount: wasFollowing
              ? rollbackState.profile.followersCount + 1
              : (rollbackState.profile.followersCount - 1).clamp(0, 999999),
        );
        emit(
          rollbackState.copyWith(
            profile: rolledBackProfile,
            isActionLoading: false,
          ),
        );
      }
    }
  }

  Future<void> _onConnectUser(
    ConnectUserEvent event,
    Emitter<ProfileState> emit,
  ) async {
    final currentState = state;
    final isTargetingCurrentProfile =
        currentState is ProfileSuccess &&
        currentState.profile.id == event.userId;

    if (isTargetingCurrentProfile) {
      final updatedProfile = currentState.profile.copyWith(
        connectionStatus: 'pending',
      );
      emit(currentState.copyWith(profile: updatedProfile, isConnecting: true));
    }

    try {
      await connectUserUseCase(event.userId);

      final s = state;
      if (isTargetingCurrentProfile && s is ProfileSuccess) {
        final detail = await getMemberDetailUseCase(event.userId);
        emit(s.copyWith(profile: detail, isConnecting: false));
      }
    } catch (e) {
      final s = state;
      if (isTargetingCurrentProfile && s is ProfileSuccess) {
        emit(s.copyWith(isConnecting: false));
      }
    }
  }

  Future<void> _onBlockUser(
    BlockUserEvent event,
    Emitter<ProfileState> emit,
  ) async {
    try {
      await blockUserUseCase(event.userId);
      final currentState = state;
      String userName = 'User';
      if (currentState is ProfileSuccess) {
        userName = currentState.profile.fullName;
      }
      emit(ProfileBlockSuccess('$userName blocked successfully'));
    } catch (e) {
      emit(ProfileError(e.toString()));
    }
  }

  Future<void> _onUnblockUser(
    UnblockUserEvent event,
    Emitter<ProfileState> emit,
  ) async {
    try {
      await unblockUserUseCase(event.userId);
      final currentState = state;
      if (currentState is ProfileSuccess) {
        if (currentState.profile.id == event.userId) {
          add(LoadProfileEvent(isOwnProfile: false, userId: event.userId));
        } else if (currentState.profile.isOwnProfile) {
          add(const LoadProfileEvent(isOwnProfile: true));
        }
      }
    } catch (e) {
      emit(ProfileError(e.toString()));
    }
  }

  Future<void> _onRemoveConnection(
    RemoveConnectionEvent event,
    Emitter<ProfileState> emit,
  ) async {
    try {
      await removeConnectionUseCase(event.userId);
      final currentState = state;
      if (currentState is ProfileSuccess) {
        if (currentState.profile.id == event.userId) {
          add(LoadProfileEvent(isOwnProfile: false, userId: event.userId));
        } else if (currentState.profile.isOwnProfile) {
          add(const LoadProfileEvent(isOwnProfile: true));
        }
      }
    } catch (e) {
      emit(ProfileError(e.toString()));
    }
  }

  Future<void> _onCancelConnectionRequest(
    CancelConnectionRequestEvent event,
    Emitter<ProfileState> emit,
  ) async {
    try {
      await cancelConnectionRequestUseCase(event.userId);
      final currentState = state;
      if (currentState is ProfileSuccess) {
        if (currentState.profile.id == event.userId) {
          add(LoadProfileEvent(isOwnProfile: false, userId: event.userId));
        } else if (currentState.profile.isOwnProfile) {
          add(const LoadProfileEvent(isOwnProfile: true));
        }
      }
    } catch (e) {
      emit(ProfileError(e.toString()));
    }
  }

  Future<void> _onLoadProfile(
    LoadProfileEvent event,
    Emitter<ProfileState> emit,
  ) async {
    debugPrint(
      'DEBUG: ProfileBloc(${hashCode}) _onLoadProfile. isOwnProfile: ${event.isOwnProfile}, userId: ${event.userId}, initialIsFollowing: ${event.initialIsFollowing}',
    );
    try {
      final currentState = state;
      // 0. Try to get referral code from persistent storage early
      final prefs = await SharedPreferences.getInstance();
      String? persistentCode = prefs.getString('referral_code');

      // 1. Try to show cached data immediately for "Instant-On" experience
      if (event.isOwnProfile && event.providedProfile == null) {
        var cached = getCachedProfileUseCase();
        if (cached == null) {
          try {
            final profileData = await DatabaseService.instance.get(
              'current_user_profile',
            );
            if (profileData != null && profileData is Map<String, dynamic>) {
              cached = ProfileModel.fromJson(profileData, isOwnProfile: true);
            }
          } catch (_) {}
        }
        if (cached != null) {
          String? existingCode;
          ActivitySummaryEntity? existingSummary;
          if (currentState is ProfileSuccess &&
              currentState.profile.id == cached.id) {
            existingCode = currentState.referralCode;
            existingSummary = currentState.activitySummary;
          }

          // Use persistent code if no state code
          existingCode ??= persistentCode;

          final bool initialLoadingPosts = currentState is ProfileSuccess
              ? currentState.isLoadingPosts
              : true;
          final bool initialLoadingConns = currentState is ProfileSuccess
              ? currentState.isLoadingConnections
              : true;
          final bool initialLoadingFollowers = currentState is ProfileSuccess
              ? currentState.isLoadingFollowers
              : true;

          emit(
            ProfileSuccess(
              profile: cached,
              isLoadingPosts: initialLoadingPosts,
              isLoadingConnections: initialLoadingConns,
              isLoadingFollowers: initialLoadingFollowers,
              referralCode:
                  existingCode ?? persistentCode ?? cached.referralCode,
              activitySummary: existingSummary,
            ),
          );
        } else {
          emit(ProfileLoading());
        }
      } else if (event.providedProfile != null) {
        final bool initialLoadingPosts = currentState is ProfileSuccess
            ? currentState.isLoadingPosts
            : true;
        final bool initialLoadingConns = currentState is ProfileSuccess
            ? currentState.isLoadingConnections
            : event.isOwnProfile;
        final bool initialLoadingFollowers = currentState is ProfileSuccess
            ? currentState.isLoadingFollowers
            : event.isOwnProfile;

        emit(
          ProfileSuccess(
            profile: event.providedProfile!,
            isLoadingPosts: initialLoadingPosts,
            isLoadingConnections: initialLoadingConns,
            isLoadingFollowers: initialLoadingFollowers,
          ),
        );
      } else if (!event.isOwnProfile) {
        // For others, we might want to show a short shimmer if no provided profile
        emit(ProfileLoading());
      }

      // 2. Fetch fresh data from API
      var profile =
          event.providedProfile ??
          (event.isOwnProfile
              ? await getProfileUseCase()
              : await getMemberDetailUseCase(event.userId ?? ''));

      // Apply initial follow status if provided (sync from list)
      if (event.initialIsFollowing != null) {
        profile = profile.copyWith(isFollowing: event.initialIsFollowing!);
      }

      if (event.isOwnProfile) {
        try {
          await AuthStorage().saveUserId(profile.id);
        } catch (_) {}
      }

      String? existingCode;
      ActivitySummaryEntity? existingSummary;
      if (currentState is ProfileSuccess &&
          currentState.profile.id == profile.id) {
        existingCode = currentState.referralCode;
        existingSummary = currentState.activitySummary;
        profile = profile.copyWith(
          isFollowing: currentState.profile.isFollowing,
          followersCount: currentState.profile.followersCount,
          connectionStatus: currentState.profile.connectionStatus,
        );
      }

      // Use persistent code if no state code
      existingCode ??= persistentCode;

      final bool nextLoadingPosts = currentState is ProfileSuccess
          ? currentState.isLoadingPosts
          : true;
      final bool nextLoadingConnections = currentState is ProfileSuccess
          ? currentState.isLoadingConnections
          : event.isOwnProfile;
      final bool nextLoadingFollowers = currentState is ProfileSuccess
          ? currentState.isLoadingFollowers
          : event.isOwnProfile;

      emit(
        ProfileSuccess(
          profile: profile,
          isLoadingPosts: nextLoadingPosts,
          isLoadingConnections: nextLoadingConnections,
          isLoadingFollowers: nextLoadingFollowers,
          referralCode: existingCode ?? persistentCode ?? profile.referralCode,
          activitySummary: existingSummary,
        ),
      );

      // Load assets concurrently
      if (event.isOwnProfile) {
        final results = await Future.wait([
          getUserPostsUseCase(profile.id, isOwnProfile: true),
          getMyConnectionsUseCase(),
          getFollowersUseCase(profile.id),
          getJoinedCirclesUseCase(),
        ]);

        final posts = results[0] as List<PostModel>;
        final connections = results[1] as List<ConnectionModel>;
        final followersResponse = results[2] as FollowerResponseEntity;
        final circles = results[3] as List<CircleJoinEntity>;

        if (state is ProfileSuccess) {
          final currentState = state as ProfileSuccess;

          // Merge circles to avoid overwriting detailed date info from the profile API
          final existingCircles = currentState.profile.joinedCircles;
          final List<CircleJoinEntity> mergedCircles = List.from(
            existingCircles,
          );

          for (final newCircle in circles) {
            final exists = mergedCircles.any((c) => c.id == newCircle.id);
            if (!exists) {
              mergedCircles.add(newCircle);
            }
          }

          emit(
            currentState.copyWith(
              posts: posts,
              isLoadingPosts: false,
              totalConnections: connections.length,
              isLoadingConnections: false,
              totalFollowers: followersResponse.followersCount,
              followers: followersResponse.followers,
              isLoadingFollowers: false,
              profile: currentState.profile.copyWith(
                joinedCircles: mergedCircles,
              ),
            ),
          );
        }

        // Fetch referral code
        add(const LoadReferralEvent());

        // Fetch activity summary if not already present
        if (state is ProfileSuccess &&
            (state as ProfileSuccess).activitySummary == null) {
          add(FetchActivitySummaryEvent(profile.id));
        }
      } else {
        // For others, run posts fetching and richer details concurrently.
        // Bypasses getMemberDetailUseCase call if event.providedProfile is null (since we already fetched it at line 395).
        final results = await Future.wait([
          getUserPostsUseCase(profile.id, isOwnProfile: false),
          if (event.providedProfile != null)
            getMemberDetailUseCase(profile.id)
          else
            Future.value(null),
        ]);

        final posts = results[0] as List<PostModel>;
        final detail = results[1] as ProfileEntity?;

        if (state is ProfileSuccess) {
          var currentState = state as ProfileSuccess;
          currentState = currentState.copyWith(
            posts: posts,
            isLoadingPosts: false,
          );
          if (detail != null) {
            currentState = currentState.copyWith(profile: detail);
          }
          emit(currentState);
        }
        add(FetchActivitySummaryEvent(profile.id));
      }
    } catch (e) {
      emit(ProfileError(e.toString()));
    }
  }

  Future<void> _onRefreshMembership(
    RefreshMembershipEvent event,
    Emitter<ProfileState> emit,
  ) async {
    if (state is! ProfileSuccess) return;
    final currentState = state as ProfileSuccess;

    emit(currentState.copyWith(isRefreshingMembership: true));

    try {
      await refreshMembershipUseCase();
      final updatedProfile = await getProfileUseCase();
      emit(
        currentState.copyWith(
          profile: updatedProfile,
          isRefreshingMembership: false,
        ),
      );
    } catch (_) {
      emit(currentState.copyWith(isRefreshingMembership: false));
    }
  }

  Future<void> _onLoadReferral(
    LoadReferralEvent event,
    Emitter<ProfileState> emit,
  ) async {
    if (state is! ProfileSuccess) return;
    final currentState = state as ProfileSuccess;

    // Only skip if the current referralCode matches the one in persistent storage
    final prefs = await SharedPreferences.getInstance();
    final cachedCode = prefs.getString('referral_code');
    if (cachedCode != null && currentState.referralCode == cachedCode) {
      return;
    }

    try {
      String? code = await getReferralCodeUseCase();
      code ??= await generateReferralCodeUseCase();

      if (code != null) {
        emit(currentState.copyWith(referralCode: code));
      }
    } catch (_) {}
  }

  Future<void> _onFetchFollowers(
    FetchFollowersEvent event,
    Emitter<ProfileState> emit,
  ) async {
    final currentState = state;
    if (currentState is ProfileSuccess) {
      emit(currentState.copyWith(isLoadingFollowers: true));
      try {
        final followersResponse = await getFollowersUseCase(event.userId);
        emit(
          currentState.copyWith(
            followers: followersResponse.followers,
            totalFollowers: followersResponse.followersCount,
            isLoadingFollowers: false,
          ),
        );
      } catch (e) {
        emit(currentState.copyWith(isLoadingFollowers: false));
      }
    }
  }

  Future<void> _onFetchActivitySummary(
    FetchActivitySummaryEvent event,
    Emitter<ProfileState> emit,
  ) async {
    final currentState = state;
    if (currentState is ProfileSuccess) {
      emit(currentState.copyWith(isLoadingActivitySummary: true));
      try {
        final summary = await getActivitySummaryUseCase(event.userId);
        emit(
          currentState.copyWith(
            activitySummary: summary,
            isLoadingActivitySummary: false,
          ),
        );
      } catch (e) {
        debugPrint('Error fetching activity summary for ${event.userId}: $e');
        emit(currentState.copyWith(isLoadingActivitySummary: false));
      }
    }
  }
}
