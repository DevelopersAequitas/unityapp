import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/domain/usecases/get_profile_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_user_posts_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_member_detail_usecase.dart';
import 'package:unity/features/profile/domain/usecases/refresh_membership_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_my_connections_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_referral_code_usecase.dart';
import 'package:unity/features/profile/domain/usecases/generate_referral_code_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_cached_profile_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_joined_circles_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_my_followers_count_usecase.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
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
  }) : super(ProfileInitial()) {
    on<LoadProfileEvent>(_onLoadProfile);
    on<RefreshMembershipEvent>(_onRefreshMembership);
    on<LoadReferralEvent>(_onLoadReferral);
    on<SetDownloadingImageEvent>(_onSetDownloadingImage);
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
      final profile =
          event.providedProfile ??
          (event.isOwnProfile
              ? await getProfileUseCase()
              : await getMemberDetailUseCase(event.userId ?? ''));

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
          emit(
            currentState.copyWith(
              profile: currentState.profile.copyWith(joinedCircles: circles),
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
