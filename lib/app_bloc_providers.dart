import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/features/feedback/data/datasources/feedback_remote_data_source.dart';
import 'package:unity/features/feedback/data/datasources/feedback_local_data_source.dart';
import 'package:unity/features/feedback/data/repositories_impl/feedback_repository_impl.dart';
import 'package:unity/features/feedback/domain/usecases/submit_feedback_usecase.dart';
import 'package:unity/features/feedback/domain/usecases/get_feedback_categories_usecase.dart';
import 'package:unity/features/feedback/domain/usecases/check_feedback_submitted_usecase.dart';
import 'package:unity/features/maintenance/data/datasources/maintenance_remote_data_source.dart';
import 'package:unity/features/maintenance/data/repositories_impl/maintenance_repository_impl.dart';
import 'package:unity/features/maintenance/domain/usecases/get_maintenance_status_usecase.dart';
import 'package:unity/features/maintenance/presentation/bloc/maintenance_bloc.dart';
import 'package:unity/features/maintenance/presentation/bloc/maintenance_event.dart';
import 'package:unity/features/feedback/presentation/bloc/feedback_event.dart';
import 'package:unity/features/feedback/presentation/bloc/feedback_bloc.dart';
import 'package:unity/bloc/login/login_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart';
import 'package:unity/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:unity/features/auth/data/repositories_impl/auth_repository_impl.dart';
import 'package:unity/features/auth/domain/usecases/register_usecase.dart';
import 'package:unity/features/auth/domain/usecases/get_main_categories_use_case.dart';
import 'package:unity/features/auth/domain/usecases/get_sub_categories_use_case.dart';
import 'package:unity/features/auth/domain/usecases/validate_personal_info_use_case.dart';
import 'package:unity/features/auth/presentation/bloc/register_bloc.dart'
    as new_auth;
import 'package:unity/features/profile/domain/usecases/get_activity_summary_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_followers_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_my_followers_count_usecase.dart';
import 'package:unity/features/profile/domain/usecases/update_online_status_usecase.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/services/auth_api_service.dart';
import 'package:unity/services/storage_service.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/chat_cache_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/connection_service.dart';

// Voice Input Feature
import 'package:unity/features/voice_input/presentation/bloc/voice_input_bloc.dart';
import 'package:unity/features/voice_input/data/services/voice_recorder_service.dart';
import 'package:unity/features/voice_input/data/services/speech_recognition_service.dart';
import 'package:unity/features/voice_input/data/services/permission_service_impl.dart';
import 'package:unity/features/voice_input/data/repositories/voice_repository_impl.dart';

// Introduced Peers Feature
import 'package:unity/features/introduced_peers/data/datasources/introduced_peers_remote_data_source.dart';
import 'package:unity/features/introduced_peers/data/repositories_impl/introduced_peers_repository_impl.dart';
import 'package:unity/features/introduced_peers/domain/usecases/get_introduced_peers_usecase.dart';
import 'package:unity/features/introduced_peers/domain/usecases/get_my_introducer_usecase.dart';
import 'package:unity/features/introduced_peers/domain/usecases/get_top_introducers_usecase.dart';
import 'package:unity/features/introduced_peers/domain/usecases/introduce_peer_usecase.dart';
import 'package:unity/features/introduced_peers/presentation/bloc/introduced_peers_bloc.dart';
import 'package:unity/features/introduced_peers/presentation/bloc/introduced_peers_event.dart';


import 'package:unity/bloc/chat_list/chat_list_bloc.dart';

import 'package:unity/features/requirements/data/datasources/requirement_remote_data_source.dart';
import 'package:unity/features/requirements/data/repositories_impl/requirement_repository_impl.dart';
import 'package:unity/features/requirements/domain/usecases/complete_requirement_usecase.dart';
import 'package:unity/features/requirements/domain/usecases/create_requirement_usecase.dart';
import 'package:unity/features/requirements/domain/usecases/fulfill_requirement_usecase.dart';
import 'package:unity/features/requirements/domain/usecases/get_incompleted_requirements_usecase.dart';
import 'package:unity/features/requirements/domain/usecases/get_my_requirements_usecase.dart';
import 'package:unity/features/requirements/domain/usecases/get_requirement_by_id_usecase.dart';
import 'package:unity/features/requirements/domain/usecases/get_requirement_comments_usecase.dart';
import 'package:unity/features/requirements/domain/usecases/add_requirement_comment_usecase.dart';
import 'package:unity/features/requirements/presentation/bloc/requirement_bloc.dart';

import 'package:unity/features/notifications/data/datasources/notification_remote_data_source.dart';
import 'package:unity/features/notifications/data/repositories_impl/notification_repository_impl.dart';
import 'package:unity/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:unity/features/notifications/presentation/bloc/notification_bloc.dart';

import 'package:unity/features/meetings/data/datasources/meeting_remote_data_source.dart';
import 'package:unity/features/meetings/data/repositories_impl/meeting_repository_impl.dart';
import 'package:unity/features/meetings/domain/usecases/meeting_usecases.dart';
import 'package:unity/features/meetings/presentation/bloc/meeting_bloc.dart';

import 'package:unity/features/p2p_meetings/data/datasources/p2p_meeting_remote_data_source.dart';
import 'package:unity/features/p2p_meetings/data/repositories_impl/p2p_meeting_repository_impl.dart';
import 'package:unity/features/p2p_meetings/domain/usecases/get_p2p_meetings_usecase.dart';
import 'package:unity/features/p2p_meetings/domain/usecases/submit_p2p_meeting_usecase.dart';
import 'package:unity/features/p2p_meetings/domain/usecases/upload_p2p_meeting_media_usecase.dart';
import 'package:unity/features/p2p_meetings/domain/usecases/upload_activity_creative_usecase.dart';
import 'package:unity/features/p2p_meetings/presentation/bloc/p2p_meeting_bloc.dart';

import 'package:unity/features/testimonials/data/datasources/testimonial_remote_data_source.dart';
import 'package:unity/features/testimonials/data/repositories_impl/testimonial_repository_impl.dart';
import 'package:unity/features/testimonials/domain/usecases/get_testimonials_usecase.dart';
import 'package:unity/features/testimonials/domain/usecases/submit_testimonial_usecase.dart';
import 'package:unity/features/testimonials/domain/usecases/upload_testimonial_media_usecase.dart';
import 'package:unity/features/testimonials/presentation/bloc/testimonial_bloc.dart';

import 'package:unity/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:unity/features/profile/data/repositories_impl/profile_repository_impl.dart';
import 'package:unity/features/profile/domain/usecases/get_profile_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_user_posts_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_member_detail_usecase.dart';
import 'package:unity/features/profile/domain/usecases/refresh_membership_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_my_connections_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_referral_code_usecase.dart';
import 'package:unity/features/profile/domain/usecases/generate_referral_code_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_cached_profile_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_joined_circles_usecase.dart';
import 'package:unity/features/profile/domain/usecases/get_connections_online_status_usecase.dart';
import 'package:unity/features/profile/domain/usecases/follow_user_usecase.dart';
import 'package:unity/features/profile/domain/usecases/unfollow_user_usecase.dart';
import 'package:unity/features/profile/domain/usecases/connect_user_usecase.dart';
import 'package:unity/features/profile/domain/usecases/block_user_usecase.dart';
import 'package:unity/features/profile/domain/usecases/unblock_user_usecase.dart';
import 'package:unity/features/profile/domain/usecases/remove_connection_usecase.dart';
import 'package:unity/features/profile/domain/usecases/cancel_connection_request_usecase.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/user_status/user_status_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/user_status/user_status_event.dart';

import 'package:unity/features/leaderboard/data/datasources/leaderboard_remote_data_source.dart';
import 'package:unity/features/leaderboard/data/repositories_impl/leaderboard_repository_impl.dart';
import 'package:unity/features/leaderboard/domain/usecases/get_coin_leaderboard_usecase.dart';
import 'package:unity/features/leaderboard/domain/usecases/get_coin_history_usecase.dart';
import 'package:unity/features/leaderboard/presentation/bloc/leaderboard_bloc.dart';
import 'package:unity/features/leaderboard/presentation/bloc/coin_history_bloc.dart';

import 'package:unity/features/home/presentation/bloc/home_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_event.dart';
import 'package:unity/features/home/data/repositories_impl/home_repository_impl.dart';

import 'package:unity/features/impact/data/datasources/impact_remote_data_source.dart';
import 'package:unity/features/impact/data/repositories/impact_repository_impl.dart';
import 'package:unity/features/impact/domain/usecases/get_impact_leaderboard_usecase.dart';
import 'package:unity/features/impact/domain/usecases/get_impact_history_usecase.dart';
import 'package:unity/features/impact/domain/usecases/get_impact_actions_usecase.dart';
import 'package:unity/features/impact/domain/usecases/get_my_impacts_usecase.dart';
import 'package:unity/features/impact/domain/usecases/submit_impact_usecase.dart';
import 'package:unity/features/impact/presentation/bloc/impact_leaderboard_bloc.dart';
import 'package:unity/features/impact/presentation/bloc/impact_history_bloc.dart';
import 'package:unity/features/impact/presentation/bloc/gratitude_script_bloc.dart';
import 'package:unity/features/impact/presentation/bloc/last_month_activity_bloc.dart';
import 'package:unity/features/impact/presentation/bloc/my_impacts_bloc.dart';
import 'package:unity/features/impact/presentation/bloc/my_impacts_event.dart';

import 'package:unity/features/geo_nearby/data/datasources/geo_nearby_remote_data_source.dart';
import 'package:unity/features/geo_nearby/data/repositories_impl/geo_nearby_repository_impl.dart';
import 'package:unity/features/geo_nearby/domain/usecases/get_directions_usecase.dart';
import 'package:unity/features/geo_nearby/domain/usecases/get_nearby_peers_usecase.dart';
import 'package:unity/features/geo_nearby/domain/usecases/toggle_geo_visibility_usecase.dart';
import 'package:unity/features/geo_nearby/domain/usecases/update_location_usecase.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_bloc.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_event.dart';
import 'package:unity/services/location_service.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/data/repositories_impl/peers_repository_impl.dart';
import 'package:unity/features/peers/domain/usecases/get_current_user_id_usecase.dart';
import 'package:unity/features/peers/domain/usecases/get_following_user_ids_usecase.dart';
import 'package:unity/services/peer_service.dart';
import 'package:unity/features/peers/presentation/bloc/events/event_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/events/event_event.dart';
import 'package:unity/services/event_service.dart';

import 'package:unity/features/ads/presentation/bloc/ads_bloc.dart';
import 'package:unity/features/ads/presentation/bloc/ads_event.dart';
import 'package:unity/features/ads/domain/usecases/get_ads_usecase.dart';
import 'package:unity/features/ads/data/repositories_impl/ads_repository_impl.dart';

import 'package:unity/features/mentor_speaker/data/datasources/mentor_remote_data_source.dart';
import 'package:unity/features/mentor_speaker/data/repositories_impl/mentor_repository_impl.dart';
import 'package:unity/features/mentor_speaker/domain/usecases/get_mentor_submissions_usecase.dart';
import 'package:unity/features/mentor_speaker/domain/usecases/submit_mentor_application_usecase.dart';
import 'package:unity/features/mentor_speaker/presentation/bloc/mentor_bloc.dart';

import 'package:unity/features/mentor_speaker/data/datasources/speaker_remote_data_source.dart';
import 'package:unity/features/mentor_speaker/data/repositories_impl/speaker_repository_impl.dart';
import 'package:unity/features/mentor_speaker/domain/usecases/get_speaker_submissions_usecase.dart';
import 'package:unity/features/mentor_speaker/domain/usecases/submit_speaker_application_usecase.dart';
import 'package:unity/features/mentor_speaker/presentation/bloc/speaker_bloc.dart';

import 'package:unity/features/referrals/data/datasources/referral_remote_data_source.dart';
import 'package:unity/features/referrals/data/repositories_impl/referral_repository_impl.dart';
import 'package:unity/features/referrals/domain/usecases/get_referrals_usecase.dart';
import 'package:unity/features/referrals/domain/usecases/get_referral_stats_usecase.dart';
import 'package:unity/features/referrals/domain/usecases/get_referral_statuses_usecase.dart';
import 'package:unity/features/referrals/domain/usecases/submit_referral_usecase.dart';
import 'package:unity/features/referrals/domain/usecases/update_referral_status_usecase.dart';
import 'package:unity/features/referrals/presentation/bloc/referral_bloc.dart';

/// All application-level [BlocProvider]s in one place.
///
/// Import this file and pass [appBlocProviders] directly to
/// [MultiBlocProvider.providers] to keep `main.dart` minimal.
List<BlocProvider> get appBlocProviders => [
  BlocProvider<ReferralBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = ReferralRemoteDataSourceImpl(apiService);
      final repository = ReferralRepositoryImpl(dataSource);
      return ReferralBloc(
        getReferralsUseCase: GetReferralsUseCase(repository),
        getReferralStatsUseCase: GetReferralStatsUseCase(repository),
        getReferralStatusesUseCase: GetReferralStatusesUseCase(repository),
        submitReferralUseCase: SubmitReferralUseCase(repository),
        updateReferralStatusUseCase: UpdateReferralStatusUseCase(repository),
      );
    },
  ),
  BlocProvider<MentorBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = MentorRemoteDataSourceImpl(apiService);
      final repository = MentorRepositoryImpl(dataSource);
      return MentorBloc(
        getMentorSubmissionsUseCase: GetMentorSubmissionsUseCase(repository),
        submitMentorApplicationUseCase: SubmitMentorApplicationUseCase(repository),
      );
    },
  ),
  BlocProvider<SpeakerBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = SpeakerRemoteDataSourceImpl(apiService);
      final repository = SpeakerRepositoryImpl(dataSource);
      return SpeakerBloc(
        getSpeakerSubmissionsUseCase: GetSpeakerSubmissionsUseCase(repository),
        submitSpeakerApplicationUseCase: SubmitSpeakerApplicationUseCase(repository),
      );
    },
  ),
  BlocProvider<GeoNearbyBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = GeoNearbyRemoteDataSourceImpl(apiService);
      final repository = GeoNearbyRepositoryImpl(dataSource);
      return GeoNearbyBloc(
        getNearbyPeersUseCase: GetNearbyPeersUseCase(repository),
        updateLocationUseCase: UpdateLocationUseCase(repository),
        toggleGeoVisibilityUseCase: ToggleGeoVisibilityUseCase(repository),
        getDirectionsUseCase: GetDirectionsUseCase(repository),
        locationService: LocationService(),
      )..add(InitializeGeoNearbyEvent());
    },
  ),

  BlocProvider<HomeBloc>(
    create: (context) =>
        HomeBloc(repository: HomeRepositoryImpl())..add(const FetchHomeStats()),
  ),
  BlocProvider<AuthBloc>(
    create: (context) =>
        AuthBloc(storageService: StorageService())
          ..add(const AuthCheckRequested()),
  ),
  BlocProvider<LoginBloc>(
    create: (context) => LoginBloc(authApiService: AuthApiService()),
  ),
  BlocProvider<new_auth.RegisterBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = AuthRemoteDataSourceImpl(apiService);
      final repository = AuthRepositoryImpl(dataSource);
      return new_auth.RegisterBloc(
        registerUseCase: RegisterUseCase(repository),
        getMainCategoriesUseCase: GetMainCategoriesUseCase(repository),
        getSubCategoriesUseCase: GetSubCategoriesUseCase(repository),
        validatePersonalInfoUseCase: ValidatePersonalInfoUseCase(repository),
      );
    },
  ),
  BlocProvider<CoinBloc>(
    create: (context) => CoinBloc()..add(const FetchCoinsEvent()),
  ),
  BlocProvider<PostFeedBloc>(
    create: (context) => PostFeedBloc()..add(const FetchPostsEvent(page: 1)),
  ),
  BlocProvider<ChatListBloc>(
    create: (context) => ChatListBloc(
      chatService: ChatService(),
      connectionService: ConnectionService(),
      cacheService: ChatCacheService(),
    ),
  ),
  BlocProvider<RequirementBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = RequirementRemoteDataSourceImpl(apiService);
      final repository = RequirementRepositoryImpl(dataSource);
      return RequirementBloc(
        getIncompletedRequirementsUseCase: GetIncompletedRequirementsUseCase(
          repository,
        ),
        getMyRequirementsUseCase: GetMyRequirementsUseCase(repository),
        createRequirementUseCase: CreateRequirementUseCase(repository),
        fulfillRequirementUseCase: FulfillRequirementUseCase(repository),
        completeRequirementUseCase: CompleteRequirementUseCase(repository),
        getRequirementByIdUseCase: GetRequirementByIdUseCase(repository),
        getRequirementCommentsUseCase: GetRequirementCommentsUseCase(repository),
        addRequirementCommentUseCase: AddRequirementCommentUseCase(repository),
      );
    },
  ),
  BlocProvider<NotificationBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = NotificationRemoteDataSourceImpl(apiService);
      final repository = NotificationRepositoryImpl(dataSource);
      return NotificationBloc(
        getNotificationsUseCase: GetNotificationsUseCase(repository),
        markNotificationAsReadUseCase: MarkNotificationAsReadUseCase(
          repository,
        ),
        markAllNotificationsAsReadUseCase: MarkAllNotificationsAsReadUseCase(
          repository,
        ),
        clearAllNotificationsUseCase: ClearAllNotificationsUseCase(repository),
      );
    },
  ),
  BlocProvider<MeetingBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = MeetingRemoteDataSourceImpl(apiService);
      final repository = MeetingRepositoryImpl(dataSource);
      return MeetingBloc(
        getSentMeetingsUseCase: GetSentMeetingsUseCase(repository),
        getPendingMeetingsUseCase: GetPendingMeetingsUseCase(repository),
        getMeetingHistoryUseCase: GetMeetingHistoryUseCase(repository),
        acceptMeetingUseCase: AcceptMeetingUseCase(repository),
        rejectMeetingUseCase: RejectMeetingUseCase(repository),
        rescheduleMeetingUseCase: RescheduleMeetingUseCase(repository),
        approveRescheduleUseCase: ApproveRescheduleUseCase(repository),
        rejectRescheduleUseCase: RejectRescheduleUseCase(repository),
        createMeetingUseCase: CreateMeetingUseCase(repository),
      );
    },
  ),
  BlocProvider<P2PMeetingBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = P2PMeetingRemoteDataSourceImpl(apiService);
      final repository = P2PMeetingRepositoryImpl(dataSource);
      return P2PMeetingBloc(
        getP2PMeetingsUseCase: GetP2PMeetingsUseCase(repository),
        submitP2PMeetingUseCase: SubmitP2PMeetingUseCase(repository),
        uploadP2PMeetingMediaUseCase: UploadP2PMeetingMediaUseCase(repository),
        uploadActivityCreativeUseCase: UploadActivityCreativeUseCase(repository),
      );
    },
  ),
  BlocProvider<ProfileBloc>(
    create: (context) {
      final dataSource = ProfileRemoteDataSourceImpl();
      final repository = ProfileRepositoryImpl(remoteDataSource: dataSource);
      return ProfileBloc(
        getActivitySummaryUseCase: GetActivitySummaryUseCase(repository),
        getFollowersUseCase: GetFollowersUseCase(repository),
        getProfileUseCase: GetProfileUseCase(repository),
        getUserPostsUseCase: GetUserPostsUseCase(repository),
        getMemberDetailUseCase: GetMemberDetailUseCase(repository),
        refreshMembershipUseCase: RefreshMembershipUseCase(repository),
        getMyConnectionsUseCase: GetMyConnectionsUseCase(repository),
        getReferralCodeUseCase: GetReferralCodeUseCase(repository),
        generateReferralCodeUseCase: GenerateReferralCodeUseCase(repository),
        getCachedProfileUseCase: GetCachedProfileUseCase(repository),
        getJoinedCirclesUseCase: GetJoinedCirclesUseCase(
          repository: repository,
        ),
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
      )..add(const LoadProfileEvent(isOwnProfile: true));
    },
  ),
  BlocProvider<UserStatusBloc>(
    create: (context) {
      final dataSource = ProfileRemoteDataSourceImpl();
      final repository = ProfileRepositoryImpl(remoteDataSource: dataSource);
      return UserStatusBloc(
        updateOnlineStatusUseCase: UpdateOnlineStatusUseCase(repository),
        getConnectionsOnlineStatusUseCase: GetConnectionsOnlineStatusUseCase(
          repository,
        ),
      )..add(const FetchConnectionsStatus());
    },
  ),
  BlocProvider<LeaderboardBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = LeaderboardRemoteDataSourceImpl(
        apiService: apiService,
      );
      final repository = LeaderboardRepositoryImpl(
        remoteDataSource: dataSource,
      );
      return LeaderboardBloc(
        getCoinLeaderboardUseCase: GetCoinLeaderboardUseCase(
          repository: repository,
        ),
        leaderboardRepository: repository,
      );
    },
  ),
  BlocProvider<CoinHistoryBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = LeaderboardRemoteDataSourceImpl(
        apiService: apiService,
      );
      final repository = LeaderboardRepositoryImpl(
        remoteDataSource: dataSource,
      );
      return CoinHistoryBloc(
        getCoinHistoryUseCase: GetCoinHistoryUseCase(repository: repository),
      );
    },
  ),
  BlocProvider<ImpactLeaderboardBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = ImpactRemoteDataSourceImpl(apiService);
      final repository = ImpactRepositoryImpl(dataSource);
      return ImpactLeaderboardBloc(
        getImpactLeaderboardUseCase: GetImpactLeaderboardUseCase(repository),
        impactRepository: repository,
      );
    },
  ),
  BlocProvider<ImpactHistoryBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = ImpactRemoteDataSourceImpl(apiService);
      final repository = ImpactRepositoryImpl(dataSource);
      return ImpactHistoryBloc(
        getImpactHistoryUseCase: GetImpactHistoryUseCase(repository),
      );
    },
  ),
  BlocProvider<GratitudeScriptBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = ImpactRemoteDataSourceImpl(apiService);
      final repository = ImpactRepositoryImpl(dataSource);
      return GratitudeScriptBloc(impactRepository: repository);
    },
  ),
  BlocProvider<LastMonthActivityBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = ImpactRemoteDataSourceImpl(apiService);
      final repository = ImpactRepositoryImpl(dataSource);
      return LastMonthActivityBloc(impactRepository: repository);
    },
  ),
  BlocProvider<MyImpactsBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = ImpactRemoteDataSourceImpl(apiService);
      final repository = ImpactRepositoryImpl(dataSource);
      return MyImpactsBloc(
        getImpactActionsUseCase: GetImpactActionsUseCase(repository),
        getMyImpactsUseCase: GetMyImpactsUseCase(repository),
        submitImpactUseCase: SubmitImpactUseCase(repository),
      )..add(const FetchImpactActionsEvent())..add(const FetchMyImpactsEvent());
    },
  ),
  BlocProvider<PeersBloc>(
    create: (context) {
      final repository = PeersRepositoryImpl(
        connectionService: ConnectionService(),
        peerService: PeerService(),
        apiService: ApiService(),
        storageService: StorageService(),
      );
      return PeersBloc(
        repository: repository,
        getCurrentUserIdUseCase: GetCurrentUserIdUseCase(repository),
        getFollowingUserIdsUseCase: GetFollowingUserIdsUseCase(repository),
        followUserUseCase: FollowUserUseCase(
          ProfileRepositoryImpl(remoteDataSource: ProfileRemoteDataSourceImpl()),
        ),
        unfollowUserUseCase: UnfollowUserUseCase(
          ProfileRepositoryImpl(remoteDataSource: ProfileRemoteDataSourceImpl()),
        ),
      )..add(const LoadPeersData());
    },
  ),
  BlocProvider<EventBloc>(
    create: (context) => EventBloc(
      eventService: EventService(),
    )..add(const FetchEventsEvent(forceRefresh: true)),
  ),
  BlocProvider<AdsBloc>(
    create: (context) {
      final repository = AdsRepositoryImpl();
      return AdsBloc(
        getAdsUseCase: GetAdsUseCase(repository),
      )..add(const FetchAdsEvent(forceRefresh: true));
    },
  ),
  BlocProvider<FeedbackBloc>(
    create: (context) {
      final apiService = ApiService();
      final remoteDataSource = FeedbackRemoteDataSourceImpl(apiService);
      final localDataSource = FeedbackLocalDataSourceImpl();
      final repository = FeedbackRepositoryImpl(
        remoteDataSource: remoteDataSource,
        localDataSource: localDataSource,
      );
      return FeedbackBloc(
        submitFeedbackUseCase: SubmitFeedbackUseCase(repository),
        getFeedbackCategoriesUseCase: GetFeedbackCategoriesUseCase(repository),
        checkFeedbackSubmittedUseCase: CheckFeedbackSubmittedUseCase(repository),
      )..add(const PreloadFeedbackCategoriesEvent());
    },
  ),
  BlocProvider<TestimonialBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = TestimonialRemoteDataSourceImpl(apiService);
      final repository = TestimonialRepositoryImpl(dataSource);
      return TestimonialBloc(
        getTestimonialsUseCase: GetTestimonialsUseCase(repository),
        getUserTestimonialsUseCase: GetUserTestimonialsUseCase(repository),
        submitTestimonialUseCase: SubmitTestimonialUseCase(repository),
        uploadTestimonialMediaUseCase: UploadTestimonialMediaUseCase(repository),
      );
    },
  ),
  BlocProvider<VoiceInputBloc>(
    create: (context) => VoiceInputBloc(
      recorderService: VoiceRecorderServiceImpl(),
      speechService: SpeechRecognitionServiceImpl(),
      permissionService: PermissionServiceImpl(),
      voiceRepository: VoiceRepositoryImpl(),
    ),
  ),
  BlocProvider<IntroducedPeersBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = IntroducedPeersRemoteDataSourceImpl(apiService: apiService);
      final repository = IntroducedPeersRepositoryImpl(remoteDataSource: dataSource);
      return IntroducedPeersBloc(
        getIntroducedPeersUseCase: GetIntroducedPeersUseCase(repository),
        getMyIntroducerUseCase: GetMyIntroducerUseCase(repository),
        getTopIntroducersUseCase: GetTopIntroducersUseCase(repository),
        introducePeerUseCase: IntroducePeerUseCase(repository),
      )..add(const FetchIntroducedPeersData());
    },
  ),
  BlocProvider<MaintenanceBloc>(
    create: (context) {
      final apiService = ApiService();
      final dataSource = MaintenanceRemoteDataSourceImpl(apiService: apiService);
      final repository = MaintenanceRepositoryImpl(remoteDataSource: dataSource);
      return MaintenanceBloc(
        getMaintenanceStatusUseCase: GetMaintenanceStatusUseCase(repository),
      )..add(const CheckMaintenanceStatusEvent(isSilent: true));
    },
  ),
];
