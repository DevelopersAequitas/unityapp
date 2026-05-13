import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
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
import 'package:unity/features/profile/domain/usecases/connect_user_usecase.dart';
import 'package:unity/features/profile/domain/usecases/block_user_usecase.dart';
import 'package:unity/features/profile/domain/usecases/unblock_user_usecase.dart';
import 'package:unity/features/profile/domain/usecases/remove_connection_usecase.dart';
import 'package:unity/features/profile/domain/usecases/cancel_connection_request_usecase.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:unity/features/profile/data/repositories_impl/profile_repository_impl.dart';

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
      connectUserUseCase: ConnectUserUseCase(repository),
      blockUserUseCase: BlockUserUseCase(repository),
      unblockUserUseCase: UnblockUserUseCase(repository),
      removeConnectionUseCase: RemoveConnectionUseCase(repository),
      cancelConnectionRequestUseCase:
          CancelConnectionRequestUseCase(repository),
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
  final ConnectUserUseCase connectUserUseCase;
  final BlockUserUseCase blockUserUseCase;
  final UnblockUserUseCase unblockUserUseCase;
  final RemoveConnectionUseCase removeConnectionUseCase;
  final CancelConnectionRequestUseCase cancelConnectionRequestUseCase;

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
    required this.connectUserUseCase,
    required this.blockUserUseCase,
    required this.unblockUserUseCase,
    required this.removeConnectionUseCase,
    required this.cancelConnectionRequestUseCase,
  }) : super(ProfileInitial()) {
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
  }

  void _onSetInitialFollowStatus(
    SetInitialFollowStatus event,
    Emitter<ProfileState> emit,
  ) {
    final currentState = state;
    if (currentState is ProfileSuccess) {
      emit(currentState.copyWith(
        profile: currentState.profile.copyWith(isFollowing: event.isFollowing),
      ));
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
    print('DEBUG: ProfileBloc ToggleFollowEvent for userId: ${event.userId}');
    final currentState = state;
    final isTargetingCurrentProfile = currentState is ProfileSuccess && currentState.profile.id == event.userId;

    // If already following, do nothing to avoid accidental unfollow (as requested: "only follow things not un follow")
    if (isTargetingCurrentProfile && currentState.profile.isFollowing) {
      print('DEBUG: Profile already followed, ignoring toggle follow event');
      return;
    }

    // Only proceed with optimistic update if targeting current profile and not already following
    if (isTargetingCurrentProfile && !currentState.profile.isFollowing) {
      print('DEBUG: Performing optimistic follow update in ProfileBloc');
      final updatedProfile = currentState.profile.copyWith(
        isFollowing: true,
        followersCount: currentState.profile.followersCount + 1,
      );
      emit(currentState.copyWith(profile: updatedProfile, isActionLoading: true));
    }

    try {
      print('DEBUG: Calling Follow API from ProfileBloc for ${event.userId}');
      await followUserUseCase(event.userId);
      print('DEBUG: Follow API success in ProfileBloc');
      final s = state;
      if (isTargetingCurrentProfile && s is ProfileSuccess) {
        emit(s.copyWith(isActionLoading: false));
      }
    } catch (e) {
      print('DEBUG: Follow API FAILED in ProfileBloc: $e');
      final s = state;
      if (isTargetingCurrentProfile && s is ProfileSuccess) {
        emit(s.copyWith(isActionLoading: false));
      }
    }
  }

  Future<void> _onConnectUser(
    ConnectUserEvent event,
    Emitter<ProfileState> emit,
  ) async {
    final currentState = state;
    final isTargetingCurrentProfile = currentState is ProfileSuccess && currentState.profile.id == event.userId;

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
      if (currentState is ProfileSuccess) {
        if (currentState.profile.id == event.userId) {
          add(LoadProfileEvent(isOwnProfile: false, userId: event.userId));
        } else if (currentState.profile.isOwnProfile) {
          add(const LoadProfileEvent(isOwnProfile: true));
        }
      }
    } catch (e) {}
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
    } catch (e) {}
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
    } catch (e) {}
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
    } catch (e) {}
  }

  Future<void> _onLoadProfile(
    LoadProfileEvent event,
    Emitter<ProfileState> emit,
  ) async {
    try {
      // 1. Try to show cached data immediately for "Instant-On" experience
      if (event.isOwnProfile && event.providedProfile == null) {
        final cached = getCachedProfileUseCase();
        if (cached != null) {
          emit(
            ProfileSuccess(
              profile: cached,
              isLoadingPosts: true,
              isLoadingConnections: true,
              isLoadingFollowers: true,
            ),
          );
        } else {
          emit(ProfileLoading());
        }
      } else if (event.providedProfile != null) {
        emit(
          ProfileSuccess(
            profile: event.providedProfile!,
            isLoadingPosts: true,
            isLoadingConnections: event.isOwnProfile,
            isLoadingFollowers: event.isOwnProfile,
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

      emit(
        ProfileSuccess(
          profile: profile,
          isLoadingPosts: true,
          isLoadingConnections: event.isOwnProfile,
          isLoadingFollowers: event.isOwnProfile,
        ),
      );

      // Load posts in background
      final posts = await getUserPostsUseCase(
        profile.id,
        isOwnProfile: event.isOwnProfile,
      );

      if (state is ProfileSuccess) {
        final currentState = state as ProfileSuccess;
        emit(currentState.copyWith(posts: posts, isLoadingPosts: false));
      }

      // Load connections count for own profile
      if (event.isOwnProfile) {
        final connections = await getMyConnectionsUseCase();
        if (state is ProfileSuccess) {
          final currentState = state as ProfileSuccess;
          emit(
            currentState.copyWith(
              totalConnections: connections.length,
              isLoadingConnections: false,
            ),
          );
        }

        final followersCount = await getMyFollowersCountUseCase();
        if (state is ProfileSuccess) {
          final currentState = state as ProfileSuccess;
          emit(
            currentState.copyWith(
              totalFollowers: followersCount,
              isLoadingFollowers: false,
            ),
          );
        }

        // Fetch joined circles for own profile to ensure "all circles" are shown
        final circles = await getJoinedCirclesUseCase();
        if (state is ProfileSuccess) {
          final currentState = state as ProfileSuccess;
          
          // Merge circles to avoid overwriting detailed date info from the profile API
          final existingCircles = currentState.profile.joinedCircles;
          final List<CircleJoinEntity> mergedCircles = List.from(existingCircles);
          
          for (final newCircle in circles) {
            final exists = mergedCircles.any((c) => c.id == newCircle.id);
            if (!exists) {
              mergedCircles.add(newCircle);
            }
          }

          emit(
            currentState.copyWith(
              profile: currentState.profile.copyWith(joinedCircles: mergedCircles),
            ),
          );
        }

        // Fetch referral code
        add(const LoadReferralEvent());
      } else {
        // For others, fetch richer details
        final detail = await getMemberDetailUseCase(profile.id);
        if (state is ProfileSuccess) {
          final currentState = state as ProfileSuccess;
          emit(currentState.copyWith(profile: detail));
        }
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

    try {
      String? code = await getReferralCodeUseCase();
      if (code == null) {
        // If no code exists, try generating one
        code = await generateReferralCodeUseCase();
      }

      if (code != null) {
        emit(currentState.copyWith(referralCode: code));
      }
    } catch (_) {}
  }
}
