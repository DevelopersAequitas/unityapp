import '../../features/activity_planner/presentation/screens/planner_search_screen.dart';
import '../../features/activity_planner/presentation/templates/planner_template.dart';
import '../../features/home/presentation/screens/home_widgets_screen.dart';
import '../../features/planner_notes/presentation/screens/record_meeting_screen.dart';
import '../../features/scan_card/domain/entities/business_card_entity.dart';
import '../../features/scan_card/presentation/screens/card_detail_screen.dart';
import '../../features/scan_card/presentation/screens/card_editor_screen.dart';
import '../../features/scan_card/presentation/screens/card_preview_screen.dart';
import '../../features/scan_card/presentation/screens/card_review_screen.dart';
import '../../features/scan_card/presentation/screens/smart_connect_screen.dart';
import '../../features/scan_card/presentation/screens/my_card_screen.dart';
import '../../features/scan_card/presentation/bloc/smart_connect_cubit.dart';
import '../../features/scan_card/presentation/screens/scan_card_screen.dart';
import '../../features/activity_planner/presentation/utils/planner_launch_target.dart';
import 'package:flutter/material.dart';
import '../../features/leadership/presentation/screens/leadership_form2_screen.dart';
import '../../features/leadership/presentation/screens/leadership_hub_screen.dart';
import '../../features/leadership/presentation/screens/leadership_nomination_form_screen.dart';
import '../../features/leadership/presentation/screens/leadership_nomination_tracker_screen.dart';
import '../../features/leadership/presentation/screens/leadership_winner_history_screen.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:unity_app/features/brand_partner/domain/entities/advertiser_payment_result_entity.dart';
import 'package:unity_app/features/brand_partner/domain/entities/brand_partner_application_entity.dart';
import '../cache/app_cache_keys.dart';
import '../di/app_dependencies.dart';
import '../services/deep_link_service.dart';
import '../services/user_activity_service.dart';
import 'package:unity_app/features/asks/domain/entities/ask_item_entity.dart';
import 'package:unity_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:unity_app/features/home/presentation/screens/brand_partner_details_screen.dart';
import '../../features/brand_partner/presentation/bloc/brand_partner_bloc.dart';
import '../../features/brand_partner/presentation/models/brand_partner_form_data.dart';
import '../../features/brand_partner/presentation/screens/become_brand_partner_screen.dart';
import '../../features/brand_partner/presentation/screens/brand_partner_applications_list_screen.dart';
import '../../features/brand_partner/presentation/screens/brand_partner_paywall_screen.dart';
import '../../features/brand_partner/presentation/screens/brand_partner_success_screen.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/intro_onboarding_screen.dart';
import '../../features/auth/presentation/screens/auth_options_screen.dart';
import '../../features/auth/presentation/screens/manual_registration_screen.dart';
import '../../features/auth/presentation/screens/social_registration_screen.dart';
import '../../features/auth/presentation/screens/company_onboarding_screen.dart';
import '../../features/auth/presentation/utils/social_auth_helper.dart';
import 'smooth_page_route.dart';
import '../../features/maintenance/presentation/screens/maintenance_screen.dart';
import '../../features/auth/presentation/screens/linkedin_complete_profile_screen.dart';
import '../../features/auth/data/models/linkedin_profile_model.dart';
import '../../features/auth/presentation/screens/verify_otp_screen.dart';
import '../../features/home/presentation/screens/create_post_screen.dart';
import '../../features/home/domain/entities/timeline_item_entity.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/peers/presentation/screens/bookmarked_peers_screen.dart';
import '../../features/peers/presentation/screens/connections_screen.dart';
import '../../features/peers/presentation/screens/matches_screen.dart';
import '../../features/peers/presentation/screens/my_peers_screen.dart';
import '../../features/peers/presentation/screens/peer_requests_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/home/domain/usecases/toggle_post_like_usecase.dart';
import '../../features/home/domain/usecases/toggle_post_save_usecase.dart';
import '../../features/peers/domain/usecases/block_peer_usecase.dart';
import '../../features/peers/domain/usecases/cancel_sent_connection_request_usecase.dart';
import '../../features/peers/domain/usecases/follow_user_usecase.dart';
import '../../features/peers/domain/usecases/get_member_introduced_peers_usecase.dart';
import '../../features/peers/domain/usecases/get_peer_badges_usecase.dart';
import '../../features/peers/domain/usecases/get_member_posts_usecase.dart';
import '../../features/peers/domain/usecases/get_member_profile_usecase.dart';
import '../../features/peers/domain/usecases/get_peer_block_status_usecase.dart';
import '../../features/peers/domain/usecases/get_peer_note_usecase.dart';
import '../../features/peers/domain/usecases/remove_connection_usecase.dart';
import '../../features/peers/domain/usecases/save_peer_note_usecase.dart';
import '../../features/peers/domain/usecases/send_connection_request_usecase.dart';
import '../../features/peers/domain/usecases/toggle_peer_bookmark_usecase.dart';
import '../../features/peers/domain/usecases/unblock_peer_usecase.dart';
import '../../features/peers/domain/usecases/unfollow_user_usecase.dart';
import '../../features/peers/presentation/bloc/peer_profile_bloc.dart';
import '../../features/peers/presentation/screens/peer_profile_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/followers_screen.dart';
import '../../features/profile/presentation/screens/who_viewed_my_profile_screen.dart';
import '../../features/profile/domain/entities/profile_entity.dart';
import '../../features/profile/presentation/bloc/profile_bloc.dart';
import '../../features/circles/domain/entities/circle_closed_category_entity.dart';
import '../../features/circles/domain/entities/circle_entity.dart';
import '../../features/circles/domain/entities/circle_open_category_entity.dart';
import '../../features/circles/domain/entities/circle_category_entity.dart';
import '../../features/circles/presentation/screens/circle_categories_screen.dart';
import '../../features/circles/presentation/screens/circle_detail_screen.dart';
import '../../features/circles/presentation/screens/circle_join_screen.dart';
import '../../features/circles/presentation/screens/circle_members_screen.dart';
import '../../features/circles/presentation/screens/circle_subcategories_screen.dart';
import '../../features/circles/presentation/screens/circles_screen.dart';
import '../../features/circles/presentation/screens/build_circle_screen.dart';
import '../../features/circles/presentation/screens/circle_request_detail_screen.dart';
import '../../features/circles/presentation/screens/join_request_status_screen.dart';
import '../../features/membership/presentation/screens/membership_paywall_entry.dart';
import '../../features/testimonials/presentation/screens/add_testimonial_screen.dart';
import '../../features/testimonials/presentation/screens/peer_testimonials_screen.dart';
import '../../features/testimonials/presentation/bloc/testimonials_event.dart';
import '../../features/testimonials/presentation/screens/testimonials_screen.dart';
import '../../features/business_deal/presentation/bloc/business_deals_event.dart';
import '../../features/business_deal/presentation/screens/add_business_deal_screen.dart';
import '../../features/business_deal/presentation/screens/business_deals_screen.dart';
import '../../features/business_deal/presentation/screens/peer_business_deals_screen.dart';
import '../../features/referrals/presentation/bloc/referrals_event.dart';
import '../../features/referrals/presentation/screens/add_referral_screen.dart';
import '../../features/referrals/presentation/screens/contact_invitations_history_screen.dart';
import '../../features/referrals/presentation/screens/invite_contacts_screen.dart';
import '../../features/referrals/presentation/screens/referrals_screen.dart';
import '../../features/referrals/presentation/screens/polaroid_refer_and_earn_screen.dart';
import '../../features/leaderboard/presentation/bloc/leaderboard_event.dart';
import '../../features/leaderboard/presentation/screens/coin_guidelines_screen.dart';
import '../../features/leaderboard/presentation/screens/impact_guidelines_screen.dart';
import '../../features/leaderboard/presentation/screens/leaderboard_screen.dart';

import '../../features/group_meetings/domain/entities/group_meeting_params.dart';
import '../../features/group_meetings/presentation/screens/create_group_meeting_screen.dart';
import '../../features/group_meetings/presentation/screens/group_meetings_screen.dart';
import '../../features/group_meetings/presentation/screens/group_meeting_screen.dart';
import '../../features/p2p_meetings/presentation/screens/add_p2p_meeting_screen.dart';
import '../../features/p2p_meetings/presentation/screens/p2p_meetings_screen.dart';
import '../../features/highlights/presentation/screens/vyapaar_jagat_story_screen.dart';
import '../../features/highlights/presentation/screens/leadership_certification_screen.dart';
import '../../features/highlights/presentation/screens/entrepreneur_certification_screen.dart';
import '../../features/asks/domain/entities/ask_flow_entity.dart';
import '../../features/asks/domain/entities/ask_match_peer_entity.dart';
import '../../features/asks/domain/entities/ask_submission_entity.dart';
import '../../features/asks/domain/entities/ask_type_entity.dart';
import '../../features/asks/presentation/screens/ask_types_screen.dart';
import '../../features/asks/presentation/screens/ask_step1_brief_screen.dart';
import '../../features/asks/presentation/screens/ask_step2_filters_screen.dart';
import '../../features/asks/presentation/screens/ask_step3_preview_screen.dart';
import '../../features/asks/presentation/screens/ask_matches_screen.dart';
import '../../features/asks/presentation/screens/ask_express_interest_screen.dart';
import '../../features/asks/presentation/screens/ask_collaboration_room_screen.dart';
import '../../features/asks/presentation/screens/ask_collaboration_outcome_screen.dart';
import '../../features/asks/presentation/screens/ask_help_response_screen.dart';
import '../../features/asks/presentation/screens/ask_help_outcome_screen.dart';
import '../../features/asks/presentation/screens/ask_referral_outcome_screen.dart';
import '../../features/asks/presentation/screens/ask_referral_reason_screen.dart';
import '../../features/asks/presentation/screens/ask_referral_contact_screen.dart';
import '../../features/asks/presentation/screens/ask_flow_selection_screen.dart';
import '../../features/asks/presentation/screens/ask_responses_list_screen.dart';
import '../../features/asks/presentation/screens/peers_asks_hub_screen.dart';

import '../../features/highlights/presentation/screens/recommend_peer_screen.dart';
import '../../features/highlights/presentation/screens/recommend_peer_history_screen.dart';
import '../../features/highlights/presentation/screens/coins_screen.dart';
import '../../features/highlights/presentation/screens/claim_your_coin_screen.dart';
import '../../features/milestones/presentation/screens/coin_milestones_screen.dart';
import '../../features/highlights/presentation/screens/top_community_builders_screen.dart';
import '../../features/highlights/presentation/screens/my_network_screen.dart';
import '../../features/highlights/presentation/screens/gratitude_script_screen.dart';
import '../../features/highlights/presentation/screens/last_month_activity_screen.dart';
import '../../features/highlights/presentation/screens/become_mentor_screen.dart';
import '../../features/highlights/presentation/screens/become_speaker_screen.dart';
import '../../features/highlights/presentation/screens/leadership_role_screen.dart';
import '../../features/highlights/presentation/screens/partner_with_us_screen.dart';
import '../../features/highlights/presentation/screens/register_visitor_screen.dart';
import '../../features/highlights/presentation/screens/life_impact_screen.dart';
import '../../features/planner_calendar/presentation/screens/planner_calendar_settings_screen.dart';
import '../../features/planner_notes/domain/entities/planner_note_entity.dart';
import '../../features/planner_notes/presentation/screens/planner_note_editor_screen.dart';
import '../../features/activity_planner/domain/entities/planner_task_entity.dart';
import '../../features/planner_goals/domain/entities/planner_goal_entity.dart';
import '../../features/planner_goals/presentation/screens/planner_goal_detail_screen.dart';
import '../../features/planner_goals/presentation/screens/planner_goal_editor_screen.dart';
import '../../features/planner_goals/presentation/screens/planner_goal_review_screen.dart';
import '../../features/planner_milestones/domain/entities/planner_milestone_entity.dart';
import '../../features/planner_milestones/presentation/screens/planner_milestone_detail_screen.dart';
import '../../features/planner_milestones/presentation/screens/planner_milestone_editor_screen.dart';
import '../../features/activity_planner/presentation/utils/planner_hub_tab.dart';
import '../../features/planner_vision/domain/entities/roadmap_entities.dart';
import '../../features/planner_vision/presentation/screens/roadmap_screen.dart';
import '../../features/planner_vision/domain/entities/vision_entities.dart';
import '../../features/planner_vision/presentation/screens/vision_board_screen.dart';
import '../../features/planner_vision/presentation/screens/vision_entries_screen.dart';
import '../../features/planner_vision/presentation/screens/vision_form_screen.dart';
import '../../features/planner_vision/presentation/screens/vision_guide_screen.dart';
import '../../features/planner_vision/presentation/screens/vision_priority_screen.dart';
import '../../features/activity_planner/presentation/screens/activity_planner_screen.dart';
import '../../features/activity_planner/presentation/screens/planner_task_editor_screen.dart';
import '../../features/menu/presentation/screens/event_gallery_screen.dart';
import '../../features/menu/presentation/screens/tutorials_screen.dart';
import '../../features/menu/presentation/screens/circulars_screen.dart';
import '../../features/highlights/presentation/screens/welcome_creative_template_screen.dart';
import '../../features/profile/presentation/screens/edit_profile_overview_screen.dart';
import '../../features/profile/presentation/screens/edit_personal_info_screen.dart';
import '../../features/profile/presentation/screens/edit_business_info_screen.dart';
import '../../features/profile/presentation/screens/edit_interests_goals_screen.dart';
import '../../features/profile/presentation/screens/edit_social_links_screen.dart';
import '../../features/profile/presentation/screens/edit_media_portfolio_screen.dart';
import '../../features/profile/presentation/screens/edit_professional_journey_screen.dart';
import '../../features/profile/presentation/screens/edit_circle_membership_screen.dart';
import '../../features/profile/presentation/screens/edit_additional_info_screen.dart';
import '../../features/menu/presentation/screens/submit_ticket_screen.dart';
import '../../features/share_target/domain/entities/shared_item_entity.dart';
import '../../features/support/presentation/screens/help_support_screen.dart';
import '../../features/menu/presentation/screens/ticket_history_screen.dart';

// Chat Screens
import '../../features/chat/presentation/screens/chat_hub_screen.dart';
import '../../features/chat/presentation/screens/direct_chat_screen.dart';
import '../../features/chat/presentation/screens/circle_chat_screen.dart';
import '../../features/chat/presentation/screens/circle_leadership_chat_screen.dart';

// Events Screens
import '../../features/events/domain/entities/event_entity.dart';
import '../../features/events/domain/entities/event_registration_entity.dart';
import '../../features/events/domain/entities/user_registration_info.dart';
import '../../features/events/presentation/screens/events_screen.dart';
import '../../features/events/presentation/screens/event_detail_screen.dart';
import '../../features/events/presentation/screens/my_events_screen.dart';
import '../../features/events/presentation/screens/event_qr_ticket_screen.dart';
import '../../features/highlights/presentation/screens/highlights_screen.dart';
import '../../features/shorts/presentation/screens/shorts_screen.dart';
import '../../features/home/domain/entities/brand_partner_entity.dart';
import '../../features/store/domain/entities/store_order_entity.dart';
import '../../features/store/presentation/screens/store_home_screen.dart';
import '../../features/store/presentation/screens/product_list_screen.dart';
import '../../features/store/presentation/screens/product_detail_screen.dart';
import '../../features/store/presentation/screens/cart_screen.dart';
import '../../features/store/presentation/screens/checkout_screen.dart';
import '../../features/store/presentation/screens/order_success_screen.dart';
import '../../features/store/presentation/screens/my_orders_screen.dart';
import '../../features/store/presentation/screens/order_detail_screen.dart';
import '../../features/store/presentation/screens/wishlist_screen.dart';
import '../../features/speed_networking/presentation/screens/speed_networking_call_screen.dart';
import '../../features/speed_networking/presentation/screens/speed_networking_events_screen.dart';
import '../../features/speed_networking/presentation/screens/speed_networking_history_screen.dart';
import '../../features/speed_networking/presentation/screens/speed_networking_lobby_screen.dart';
import '../../features/speed_networking/domain/entities/speed_networking_event_entity.dart';
import '../../features/ai_chatbot/presentation/screens/ai_chatbot_screen.dart';
import '../../features/deactivated_posts/data/datasources/deactivated_posts_remote_datasource.dart';
import '../../features/deactivated_posts/data/repositories_impl/deactivated_posts_repository_impl.dart';
import '../../features/deactivated_posts/domain/usecases/get_deactivated_posts_usecase.dart';
import '../../features/deactivated_posts/presentation/bloc/deactivated_posts_bloc.dart';
import '../../features/deactivated_posts/presentation/screens/deactivated_posts_screen.dart';

class AppRoutes {
  AppRoutes._();

  static const String storeHome = '/store';
  static const String productList = '/store/products';
  static const String productDetail = '/store/product-detail';
  static const String storeCart = '/store/cart';
  static const String storeWishlist = '/store/wishlist';
  static const String storeCheckout = '/store/checkout';
  static const String orderSuccess = '/store/order-success';
  static const String myOrders = '/store/orders';
  static const String orderDetail = '/store/order-detail';

  static const String splash = '/';
  static const String maintenance = '/maintenance';
  static const String welcome = '/welcome';
  static const String introOnboarding = '/intro-onboarding';
  static const String authOptions = '/auth-options';
  static const String manualRegistration = '/manual-registration';
  static const String socialRegistration = '/social-registration';
  static const String companyOnboarding = '/company-onboarding';
  static const String login = '/login';
  static const String verifyOtp = '/verify-otp';
  static const String register = '/register';
  static const String linkedInRegister = '/linkedin-register';
  static const String home = '/home';
  static const String profile = '/profile';
  static const String followers = '/followers';
  static const String whoViewedMyProfile = '/who-viewed-my-profile';
  static const String peers = '/peers';
  static const String peerProfile = '/peer-profile';
  static const String matches = '/matches';
  static const String connections = '/connections';
  static const String nearMe = '/near-me';
  static const String peerRequests = '/peer-requests';
  static const String bookmarkedPeers = '/bookmarked-peers';
  static const String createPost = '/create-post';
  static const String notifications = '/notifications';
  static const String membershipPaywall = '/membership-paywall';
  static const String firstOfferPaywall = '/first-offer-paywall';
  static const String testimonials = '/testimonials';
  static const String peerTestimonials = '/peer-testimonials';
  static const String addTestimonial = '/add-testimonial';
  static const String businessDeals = '/business-deals';
  static const String peerBusinessDeals = '/peer-business-deals';
  static const String addBusinessDeal = '/add-business-deal';
  static const String referrals = '/referrals';
  static const String referAndEarn = '/refer-and-earn';
  static const String polaroidReferAndEarn = '/polaroid-refer-and-earn';
  static const String addReferral = '/add-referral';
  static const String inviteContacts = '/invite-contacts';
  static const String contactInvitationsHistory =
      '/contact-invitations-history';
  static const String p2pMeetings = '/p2p-meetings';
  static const String addP2pMeeting = '/add-p2p-meeting';
  static const String groupMeetings = '/group-meetings';
  static const String createGroupMeeting = '/group-meetings/create';
  static const String groupMeeting = '/group-meetings/details';
  static const String leaderboard = '/leaderboard';
  static const String impactLeaderboard = '/impact-leaderboard';
  static const String coinGuidelines = '/coin-guidelines';
  static const String impactGuidelines = '/impact-guidelines';

  // Highlights & Services
  static const String vyapaarJagatStory = '/vyapaar-jagat-story';
  static const String leadershipCertificate = '/leadership-certificate';
  static const String entrepreneurCertificate = '/entrepreneur-certificate';
  static const String peersFeed = '/peers-feed';
  static const String askTypes = '/ask-types';
  static const String askBrief = '/ask-brief';
  static const String askStep1Brief = '/ask-brief';
  static const String askFilters = '/ask-filters';
  static const String askReferralReason = '/ask-referral-reason';
  static const String askPreview = '/ask-preview';
  static const String askMatches = '/ask-matches';
  static const String askResponses = '/ask-responses';
  static const String askExpressInterest = '/ask-express-interest';
  static const String askReferralContact = '/ask-referral-contact';
  static const String askHelpResponse = '/ask-help-response';
  static const String askCollaborationRoom = '/ask-collaboration-room';
  static const String askCollaborationOutcome = '/ask-collaboration-outcome';
  static const String askHelpOutcome = '/ask-help-outcome';
  static const String askReferralOutcome = '/ask-referral-outcome';
  static const String myAsks = '/my-asks';
  static const String postAsk = '/post-ask';
  static const String asksCollaboration = '/asks-collaboration';
  static const String asksReferral = '/asks-referral';
  static const String asksHelp = '/asks-help';
  static const String collaborationAsk = '/collaboration-ask';
  static const String collaborations = '/collaborations';
  static const String addCollaboration = '/add-collaboration';
  static const String recommendPeer = '/recommend-peer';
  static const String recommendPeerHistory = '/recommend-peer/history';
  static const String coins = '/coins';
  static const String claimCoins = '/claim-coins';
  static const String claimYourCoin = '/claim-your-coin';
  static const String welcomeCreative = '/welcome-creative';
  static const String badges = '/badges';
  static const String coinMilestones = '/milestones';
  static const String scanCard = '/scan-card';
  static const String recordMeeting = '/record-meeting';
  static const String homeWidgets = '/home-widgets';
  static const String scanCardScanner = '/scan-card/scan';
  static const String scanCardReview = '/scan-card/review';
  static const String scanCardPreview = '/scan-card/preview';
  static const String scanCardEditor = '/scan-card/editor';
  static const String scanCardMine = '/scan-card/mine';
  static const String scanCardDetail = '/scan-card/detail';
  static const String activityPlanner = '/activity-planner';
  static const String activityPlannerRoadmap = '/activity-planner/roadmap';
  static const String plannerSearch = '/activity-planner/search';
  static const String activityPlannerTaskEditor = '/activity-planner/task';
  static const String activityPlannerNoteEditor = '/activity-planner/note';
  static const String activityPlannerCalendarSettings =
      '/activity-planner/calendar-settings';
  static const String activityPlannerMilestoneEditor =
      '/activity-planner/milestone';
  static const String activityPlannerMilestoneDetail =
      '/activity-planner/milestone-detail';
  static const String activityPlannerGoalEditor = '/activity-planner/goal';
  static const String activityPlannerGoalDetail =
      '/activity-planner/goal-detail';
  static const String activityPlannerGoalReview =
      '/activity-planner/goal-review';
  static const String activityPlannerVisionGuide =
      '/activity-planner/vision-guide';
  static const String activityPlannerVisionForm =
      '/activity-planner/vision-form';
  static const String activityPlannerVisionTimeline =
      '/activity-planner/vision-timeline';
  static const String activityPlannerVisionLessons =
      '/activity-planner/vision-lessons';
  static const String activityPlannerVisionBoard =
      '/activity-planner/vision-board';
  static const String activityPlannerVisionPriority =
      '/activity-planner/vision-priority';
  static const String lifeImpact = '/life-impact';
  static const String impactScore = '/impact-score';
  static const String topCommunityBuilders = '/top-community-builders';
  static const String events = '/events';
  static const String eventDetail = '/event-detail';
  static const String myEvents = '/my-events';
  static const String eventQrTicket = '/event-qr-ticket';
  static const String eventVideos = '/event-videos';
  static const String myNetwork = '/my-network';
  static const String gratitudeScript = '/gratitude-script';
  static const String lastMonthActivity = '/last-month-activity';
  static const String becomeMentor = '/become-mentor';
  static const String becomeSpeaker = '/become-speaker';
  static const String leadershipRole = '/leadership-role';
  static const String becomeLeader = '/become-leader';
  static const String tutorials = '/tutorials';
  static const String partnerWithUs = '/partner-with-us';
  static const String registerVisitor = '/register-visitor';
  static const String openRequirements = '/open-requirements';
  static const String openAsks = '/open-asks';
  static const String shorts = '/shorts';
  static const String highlights = '/highlights';
  static const String qrCode = '/qr-code';
  static const String qrScanner = '/qr-code';

  // Profile Edit Screens
  static const String editProfileOverview = '/edit-profile-overview';
  static const String editPersonalInfo = '/edit-personal-info';
  static const String editBusinessInfo = '/edit-business-info';
  static const String editInterestsGoals = '/edit-interests-goals';
  static const String editSocialLinks = '/edit-social-links';
  static const String editMediaPortfolio = '/edit-media-portfolio';
  static const String editProfessionalJourney = '/edit-professional-journey';
  static const String editCircleMembership = '/edit-circle-membership';
  static const String editAdditionalInfo = '/edit-additional-info';

  // Aliases & Future Feature Routes (Fallback to Home/Parent screen if UI pending)
  static const String connectionRequests = '/peer-requests';
  static const String pendingRequests = '/peer-requests';
  static const String postDetails = '/post-details';

  static const String circles = '/circles';
  static const String circleDetails = '/circle-details';
  static const String circleMembers = '/circle-members';
  static const String circleCategories = '/circle-categories';
  static const String circleSubcategories = '/circle-subcategories';
  static const String circleJoin = '/circle-join';
  static const String joinRequestStatus = '/join-request-status';
  static const String buildCircle = '/build-circle';
  static const String circleRequestDetail = '/circle-request-detail';
  static const String circleChat = '/circle-chat';
  static const String circleLeadershipChat = '/circle-leadership-chat';
  static const String chatList = '/chats';
  static const String directChat = '/direct-chat';
  static const String wallet = '/wallet';
  static const String brandPartnerDetails = '/brand-partner-details';
  static const String becomeBrandPartner = '/become-brand-partner';
  static const String brandPartnerPaywall = '/brand-partner-paywall';
  static const String brandPartnerApplications = '/brand-partner-applications';
  static const String brandPartnerSuccess = '/brand-partner-success';
  static const String circulars = '/circulars';
  static const String supportTicketDetails = '/support-ticket-details';
  static const String helpSupport = '/help-support';
  static const String submitTicket = '/submit-ticket';
  static const String ticketHistory = '/ticket-history';
  static const String speedNetworkingLobby = '/speed-networking';
  static const String leadershipHub = '/leadership-hub';
  static const String leadershipTracker = '/leadership-tracker';
  static const String leadershipNominationForm = '/leadership-nomination-form';
  static const String leadershipForm2 = '/leadership-form-2';
  static const String leadershipWinnerHistory = '/leadership-winner-history';
  static const String speedNetworkingEventDetails = '/speed-networking/details';
  static const String speedNetworkingCall = '/speed-networking-call';
  static const String speedNetworkingHistory = '/speed-networking-history';
  static const String aiChatbot = '/ai-chatbot';
  static const String deactivatedPosts = '/deactivated-posts';
}

class AppRouteObserver extends RouteObserver<ModalRoute<void>> {
  Route<dynamic>? _top;

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    super.didChangeTop(topRoute, previousTopRoute);
    _top = topRoute;
  }

  bool isShowingEvent(String eventId, String occurrenceId) {
    final settings = _top?.settings;
    if (eventId.isEmpty) return settings?.name == AppRoutes.events;
    if (!const {
      AppRoutes.eventDetail,
      '/event_detail',
      '/event_details',
      '/event-details',
    }.contains(settings?.name))
      return false;
    final args = settings?.arguments;
    if (args is String) return args == eventId && occurrenceId.isEmpty;
    if (args is EventEntity) {
      return args.eventId == eventId &&
          (occurrenceId.isEmpty || args.occurrenceId == occurrenceId);
    }
    if (args is! Map) return false;
    final id = args['event_id'] ?? args['eventId'] ?? args['id'];
    final occurrence = args['occurrence_id'] ?? args['occurrenceId'];
    return id?.toString() == eventId &&
        (occurrenceId.isEmpty || occurrence?.toString() == occurrenceId);
  }
}

class AppRouter {
  AppRouter._();

  static final routeObserver = AppRouteObserver();

  static String _resolveModule(String route) {
    final lower = route.toLowerCase();
    if (lower.contains('auth') ||
        lower.contains('login') ||
        lower.contains('otp') ||
        lower.contains('welcome') ||
        lower.contains('register')) {
      return 'auth';
    }
    if (lower.contains('circle')) return 'circles';
    if (lower.contains('speed-networking') ||
        lower.contains('speed_collaboration')) {
      return 'speed_collaboration';
    }
    if (lower.contains('chat')) return 'chat';
    if (lower.contains('profile')) return 'profile';
    if (lower.contains('setting')) return 'settings';
    if (lower.contains('p2p') || lower.contains('meeting')) {
      return 'p2p_meetings';
    }
    if (lower.contains('store')) return 'store';
    if (lower.contains('event')) return 'events';
    if (lower.contains('deal')) return 'business_deals';
    if (lower.contains('ask')) return 'asks';
    return 'navigation';
  }

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final name = settings.name ?? '';

    // Ignore OAuth callback URLs and raw API endpoint URLs so Navigator never attempts
    // to map external web callbacks to visual screens or HomeScreen
    if (name.contains('/auth/linkedin/callback') ||
        (name.contains('linkedin') && name.contains('code=')) ||
        name.startsWith('/api/v1/auth/') ||
        name.startsWith('/api/') ||
        name.startsWith('https://') ||
        name.startsWith('http://') ||
        name.startsWith('peersunity://')) {
      final isOAuthOrApi =
          name.contains('/auth/linkedin/callback') ||
          (name.contains('linkedin') && name.contains('code=')) ||
          name.startsWith('/api/');
      final parsedUri =
          !isOAuthOrApi &&
              (name.startsWith('https://') ||
                  name.startsWith('http://') ||
                  name.startsWith('peersunity://'))
          ? Uri.tryParse(name)
          : null;
      debugPrint(
        '[AppRouter] 🛑 Intercepted non-screen OAuth/external callback route: $name',
      );
      return PageRouteBuilder<void>(
        opaque: false,
        pageBuilder: (context, _, _) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final navigator = Navigator.of(context);
            if (navigator.canPop()) {
              navigator.pop();
            } else {
              navigator.pushReplacementNamed(AppRoutes.splash);
            }
            if (parsedUri != null) {
              DeepLinkService.instance.didPushRouteInformation(
                RouteInformation(uri: parsedUri),
              );
            }
          });
          return const SizedBox.shrink();
        },
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        settings: settings,
      );
    }

    // Automatically log screen views for audit & analytics
    if (name.isNotEmpty &&
        !name.contains('callback') &&
        !name.startsWith('/api/') &&
        !name.startsWith('http')) {
      UserActivityService.instance.logScreenView(
        screenName: name,
        module: _resolveModule(name),
      );
    }

    switch (settings.name) {
      case AppRoutes.maintenance:
        return MaterialPageRoute(
          builder: (_) => const MaintenanceScreen(),
          settings: settings,
        );
      case AppRoutes.splash:
        return MaterialPageRoute(
          builder: (_) => const SplashScreen(),
          settings: settings,
        );
      case AppRoutes.welcome:
        return SmoothPageRoute.fade(
          builder: (_) => const WelcomeScreen(),
          settings: settings,
        );
      case AppRoutes.introOnboarding:
        return SmoothPageRoute.slideFade(
          builder: (_) => const IntroOnboardingScreen(),
          settings: settings,
        );
      case AppRoutes.authOptions:
        return SmoothPageRoute.slideFade(
          builder: (_) => const AuthOptionsScreen(),
          settings: settings,
        );
      case AppRoutes.manualRegistration:
        return SmoothPageRoute.slideFade(
          builder: (_) => const ManualRegistrationScreen(),
          settings: settings,
        );
      case AppRoutes.socialRegistration:
        final socialUser = settings.arguments as SocialAuthUser?;
        if (socialUser == null) {
          return SmoothPageRoute.slideFade(
            builder: (_) => const AuthOptionsScreen(),
            settings: settings,
          );
        }
        return SmoothPageRoute.slideFade(
          builder: (_) => SocialRegistrationScreen(socialUser: socialUser),
          settings: settings,
        );
      case AppRoutes.companyOnboarding:
        return SmoothPageRoute.slideFade(
          builder: (_) => const CompanyOnboardingScreen(),
          settings: settings,
        );
      case AppRoutes.login:
        String? initialMessage;
        String? initialEmail;
        String? initialPhone;
        String? initialCountryCode;
        bool autoSendOtp = false;
        if (settings.arguments is Map) {
          final args = settings.arguments as Map;
          initialMessage = args['message'] as String?;
          initialEmail = args['email'] as String?;
          initialPhone = args['phone'] as String?;
          initialCountryCode = args['countryCode'] as String?;
          autoSendOtp = args['autoSendOtp'] == true;
        } else if (settings.arguments is String) {
          initialMessage = settings.arguments as String;
        }
        return SmoothPageRoute.slideFade(
          builder: (_) => LoginScreen(
            initialMessage: initialMessage,
            initialEmail: initialEmail,
            initialPhone: initialPhone,
            initialCountryCode: initialCountryCode,
            autoSendOtp: autoSendOtp,
          ),
          settings: settings,
        );
      case AppRoutes.register:
      case AppRoutes.linkedInRegister:
        String? initialReferralCode;
        LinkedInProfileModel? linkedInProfile;
        if (settings.arguments is String) {
          initialReferralCode = settings.arguments as String;
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          initialReferralCode =
              (map['ref'] ?? map['referral_code'] ?? map['code']) as String?;
          if (map['linkedInProfile'] is LinkedInProfileModel) {
            linkedInProfile = map['linkedInProfile'] as LinkedInProfileModel;
          }
        } else if (settings.arguments is LinkedInProfileModel) {
          linkedInProfile = settings.arguments as LinkedInProfileModel;
        }

        if (linkedInProfile != null) {
          return MaterialPageRoute(
            builder: (_) => LinkedInCompleteProfileScreen(
              linkedInProfile: linkedInProfile!,
              initialReferralCode: initialReferralCode,
            ),
            settings: settings,
          );
        }

        return MaterialPageRoute(
          builder: (_) => RegisterScreen(
            initialReferralCode: initialReferralCode,
            linkedInProfile: linkedInProfile,
          ),
          settings: settings,
        );
      case AppRoutes.verifyOtp:
        String identifier = '';
        String channel = 'email';
        if (settings.arguments is Map<String, dynamic>) {
          final map = settings.arguments as Map<String, dynamic>;
          identifier = (map['identifier'] ?? map['email']) as String? ?? '';
          channel = map['channel'] as String? ?? 'email';
        } else if (settings.arguments is String) {
          identifier = settings.arguments as String;
        }
        return SmoothPageRoute.slideFade(
          builder: (_) =>
              VerifyOtpScreen(identifier: identifier, channel: channel),
          settings: settings,
        );
      case AppRoutes.home:
        String? highlightPostId;
        if (settings.arguments is String) {
          highlightPostId = settings.arguments as String;
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          highlightPostId =
              (map['postId'] ??
                      map['post_id'] ??
                      map['highlightPostId'] ??
                      map['id'])
                  ?.toString();
        }
        return SmoothPageRoute.fade(
          builder: (_) => HomeScreen(highlightPostId: highlightPostId),
          settings: settings,
        );
      case AppRoutes.peers:
        int peersTab = 0;
        String? peersSearch;
        if (settings.arguments is int) {
          peersTab = settings.arguments as int;
        } else if (settings.arguments is String) {
          peersSearch = settings.arguments as String;
        } else if (settings.arguments is Map) {
          final m = settings.arguments as Map;
          peersTab = (m['initialTabIndex'] ?? m['tab'] ?? 0) as int;
          peersSearch = m['searchQuery'] as String?;
        }
        return MaterialPageRoute(
          builder: (_) => MyPeersScreen(
            initialTabIndex: peersTab,
            initialSearchQuery: peersSearch,
          ),
          settings: settings,
        );
      case AppRoutes.connections:
        return MaterialPageRoute(
          builder: (_) => const ConnectionsScreen(),
          settings: settings,
        );
      case AppRoutes.peerRequests:
        return MaterialPageRoute(
          builder: (_) => const PeerRequestsScreen(),
          settings: settings,
        );
      case AppRoutes.nearMe:
        // Near Me lives inside the Peers screen as its last tab.
        return MaterialPageRoute(
          builder: (_) => const MyPeersScreen(initialTabIndex: 4),
          settings: settings,
        );
      case AppRoutes.matches:
        return MaterialPageRoute(
          builder: (_) => const MatchesScreen(),
          settings: settings,
        );
      case AppRoutes.bookmarkedPeers:
        return MaterialPageRoute(
          builder: (_) => const BookmarkedPeersScreen(),
          settings: settings,
        );
      case AppRoutes.peerProfile:
        String peerId = '';
        String? highlightPostId;
        if (settings.arguments is String) {
          peerId = settings.arguments as String;
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          peerId =
              (map['peerId'] ??
                      map['memberId'] ??
                      map['actor_id'] ??
                      map['author_id'] ??
                      map['user_id'] ??
                      map['id'] ??
                      '')
                  .toString();
          highlightPostId =
              (map['postId'] ??
                      map['post_id'] ??
                      map['post_scroll_id'] ??
                      map['highlightPostId'])
                  ?.toString();
        } else if (settings.arguments != null) {
          peerId = settings.arguments.toString();
        }
        return MaterialPageRoute(
          builder: (context) {
            final profile = context.read<ProfileBloc>().state.profile;
            final currentUserId =
                profile?.id ?? context.read<AuthBloc>().state.user?.id;
            final currentRefCode = profile?.referralCode?.trim();
            final trimmedPeerId = peerId.trim();

            final isSelf =
                trimmedPeerId.isNotEmpty &&
                (trimmedPeerId == currentUserId ||
                    (currentRefCode != null &&
                        currentRefCode.isNotEmpty &&
                        trimmedPeerId.toLowerCase() ==
                            currentRefCode.toLowerCase()));

            if (isSelf) {
              return ProfileScreen(highlightPostId: highlightPostId);
            }

            return BlocProvider(
              create: (ctx) => PeerProfileBloc(
                getMemberProfileUseCase: ctx.read<GetMemberProfileUseCase>(),
                getMemberPostsUseCase: ctx.read<GetMemberPostsUseCase>(),
                getMemberIntroducedPeersUseCase: ctx
                    .read<GetMemberIntroducedPeersUseCase>(),
                getPeerBadgesUseCase: ctx.read<GetPeerBadgesUseCase>(),
                followUserUseCase: ctx.read<FollowUserUseCase>(),
                unfollowUserUseCase: ctx.read<UnfollowUserUseCase>(),
                sendConnectionRequestUseCase: ctx
                    .read<SendConnectionRequestUseCase>(),
                cancelSentConnectionRequestUseCase: ctx
                    .read<CancelSentConnectionRequestUseCase>(),
                togglePeerBookmarkUseCase: ctx
                    .read<TogglePeerBookmarkUseCase>(),
                removeConnectionUseCase: ctx.read<RemoveConnectionUseCase>(),
                togglePostLikeUseCase: ctx.read<TogglePostLikeUseCase>(),
                togglePostSaveUseCase: ctx.read<TogglePostSaveUseCase>(),
                blockPeerUseCase: ctx.read<BlockPeerUseCase>(),
                unblockPeerUseCase: ctx.read<UnblockPeerUseCase>(),
                getPeerBlockStatusUseCase: ctx
                    .read<GetPeerBlockStatusUseCase>(),
                getPeerNoteUseCase: ctx.read<GetPeerNoteUseCase>(),
                savePeerNoteUseCase: ctx.read<SavePeerNoteUseCase>(),
              ),
              child: PeerProfileScreen(
                peerId: peerId,
                initialHighlightPostId: highlightPostId,
              ),
            );
          },
          settings: settings,
        );
      case AppRoutes.profile:
        bool highlightMembership = false;
        String? highlightPostId;
        bool openComments = false;
        if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          highlightMembership =
              map['highlightMembership'] == true ||
              map['highlight_membership'] == true;
          highlightPostId =
              (map['highlightPostId'] ??
                      map['highlight_post_id'] ??
                      map['postId'] ??
                      map['post_id'])
                  ?.toString();
          openComments =
              map['openComments'] == true || map['open_comments'] == true;
        } else if (settings.arguments is bool) {
          highlightMembership = settings.arguments as bool;
        } else if (settings.arguments is String) {
          highlightPostId = settings.arguments as String;
        }
        final bool promptBusinessDetails = settings.arguments is Map
            ? ((settings.arguments as Map)['promptBusinessDetails'] == true ||
                  (settings.arguments as Map)['prompt_business_details'] ==
                      true)
            : false;
        final bool openSavedTab = settings.arguments is Map
            ? ((settings.arguments as Map)['openSavedTab'] == true ||
                  (settings.arguments as Map)['tab'] == 'saved')
            : false;
        return MaterialPageRoute(
          builder: (_) => ProfileScreen(
            highlightMembership: highlightMembership,
            highlightPostId: highlightPostId,
            openComments: openComments,
            promptBusinessDetails: promptBusinessDetails,
            openSavedTab: openSavedTab,
          ),
          settings: settings,
        );
      case AppRoutes.followers:
      case '/follow_requested':
      case '/follow-requested':
        String? userId;
        String? userName;
        String? highlightPeerId;
        if (settings.arguments is String) {
          userId = settings.arguments as String;
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          highlightPeerId =
              (map['highlightPeerId'] ??
                      map['highlight_peer_id'] ??
                      map['targetPeerId'])
                  ?.toString();
          userId = (map['userId'] ?? map['memberId'] ?? map['id'])?.toString();
          userName = (map['userName'] ?? map['name'] ?? map['displayName'])
              ?.toString();
        }
        return MaterialPageRoute(
          builder: (_) => FollowersScreen(
            userId: userId,
            userName: userName,
            highlightPeerId: highlightPeerId,
          ),
          settings: settings,
        );
      case AppRoutes.whoViewedMyProfile:
      case '/who-viewed-profile':
      case '/who_viewed_my_profile':
      case '/who_viewed_profile':
      case '/profile-views':
      case '/profile/views':
      case '/profile-view':
      case '/profile/view':
        String? highlightPeerId;
        if (settings.arguments is String) {
          highlightPeerId = settings.arguments as String;
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          highlightPeerId =
              (map['highlightPeerId'] ??
                      map['highlight_peer_id'] ??
                      map['viewerId'] ??
                      map['viewer_id'] ??
                      map['peerId'] ??
                      map['peer_id'] ??
                      map['userId'] ??
                      map['user_id'] ??
                      map['id'])
                  ?.toString();
        }
        return MaterialPageRoute(
          builder: (_) =>
              WhoViewedMyProfileScreen(highlightPeerId: highlightPeerId),
          settings: settings,
        );
      case AppRoutes.postDetails:
      case '/post_detail':
      case '/post-detail':
        String peerId = '';
        String? highlightPostId;
        if (settings.arguments is String) {
          peerId = settings.arguments as String;
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          peerId =
              (map['actor_id'] ??
                      map['author_id'] ??
                      map['member_id'] ??
                      map['user_id'] ??
                      map['peer_id'] ??
                      map['profile_id'] ??
                      map['id'] ??
                      '')
                  .toString();
          highlightPostId =
              (map['postId'] ??
                      map['post_id'] ??
                      map['post_scroll_id'] ??
                      map['highlightPostId'])
                  ?.toString();
        }
        if (peerId.isNotEmpty) {
          return MaterialPageRoute(
            builder: (context) => BlocProvider(
              create: (ctx) => PeerProfileBloc(
                getMemberProfileUseCase: ctx.read<GetMemberProfileUseCase>(),
                getMemberPostsUseCase: ctx.read<GetMemberPostsUseCase>(),
                getMemberIntroducedPeersUseCase: ctx
                    .read<GetMemberIntroducedPeersUseCase>(),
                getPeerBadgesUseCase: ctx.read<GetPeerBadgesUseCase>(),
                followUserUseCase: ctx.read<FollowUserUseCase>(),
                unfollowUserUseCase: ctx.read<UnfollowUserUseCase>(),
                sendConnectionRequestUseCase: ctx
                    .read<SendConnectionRequestUseCase>(),
                cancelSentConnectionRequestUseCase: ctx
                    .read<CancelSentConnectionRequestUseCase>(),
                togglePeerBookmarkUseCase: ctx
                    .read<TogglePeerBookmarkUseCase>(),
                removeConnectionUseCase: ctx.read<RemoveConnectionUseCase>(),
                togglePostLikeUseCase: ctx.read<TogglePostLikeUseCase>(),
                togglePostSaveUseCase: ctx.read<TogglePostSaveUseCase>(),
                blockPeerUseCase: ctx.read<BlockPeerUseCase>(),
                unblockPeerUseCase: ctx.read<UnblockPeerUseCase>(),
                getPeerBlockStatusUseCase: ctx
                    .read<GetPeerBlockStatusUseCase>(),
                getPeerNoteUseCase: ctx.read<GetPeerNoteUseCase>(),
                savePeerNoteUseCase: ctx.read<SavePeerNoteUseCase>(),
              ),
              child: PeerProfileScreen(
                peerId: peerId,
                initialHighlightPostId: highlightPostId,
              ),
            ),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => HomeScreen(highlightPostId: highlightPostId),
          settings: settings,
        );
      case AppRoutes.createPost:
        return MaterialPageRoute(
          builder: (_) {
            final arg = settings.arguments;
            return CreatePostScreen(
              editPost: arg is TimelineItemEntity ? arg : null,
              shared: arg is SharedItemEntity ? arg : null,
            );
          },
          settings: settings,
        );
      case AppRoutes.deactivatedPosts:
        return MaterialPageRoute(
          builder: (context) {
            final remoteDs = DeactivatedPostsRemoteDataSourceImpl(
              dioClient: AppDependencies.instance.dioClient,
            );
            final repo = DeactivatedPostsRepositoryImpl(
              remoteDataSource: remoteDs,
            );
            final useCase = GetDeactivatedPostsUseCase(repository: repo);
            return BlocProvider(
              create: (_) =>
                  DeactivatedPostsBloc(getDeactivatedPostsUseCase: useCase),
              child: const DeactivatedPostsScreen(),
            );
          },
          settings: settings,
        );
      case AppRoutes.notifications:
        return MaterialPageRoute(
          builder: (_) => const NotificationsScreen(),
          settings: settings,
        );
      case AppRoutes.buildCircle:
        return MaterialPageRoute(
          builder: (_) => const BuildCircleScreen(),
          settings: settings,
        );
      case AppRoutes.circleRequestDetail:
        final requestId = settings.arguments is String
            ? settings.arguments as String
            : (settings.arguments is Map
                  ? (settings.arguments as Map)['id']?.toString() ?? ''
                  : '');
        return MaterialPageRoute(
          builder: (_) => CircleRequestDetailScreen(requestId: requestId),
          settings: settings,
        );
      case AppRoutes.circles:
      case '/circle_join_requests':
      case '/circle-join-requests':
        int circlesTab = 0;
        String? highlightCircleName;
        if (settings.arguments is int) {
          circlesTab = settings.arguments as int;
        } else if (settings.arguments is String) {
          highlightCircleName = settings.arguments as String;
          circlesTab = 1;
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          circlesTab = (map['initialTabIndex'] ?? map['tab'] ?? 0) as int;
          highlightCircleName =
              (map['highlightCircleName'] ??
                      map['circleName'] ??
                      map['categoryName'] ??
                      map['name'])
                  ?.toString();
          if (highlightCircleName != null && highlightCircleName.isNotEmpty) {
            circlesTab = 1;
          }
        }
        return MaterialPageRoute(
          builder: (_) => CirclesScreen(
            initialTabIndex: circlesTab,
            highlightCircleName: highlightCircleName,
          ),
          settings: settings,
        );
      case AppRoutes.circleDetails:
      case '/circle_details':
      case '/circle_detail':
      case '/circle-detail':
        CircleEntity? circle;
        bool scrollToPeers = false;
        bool highlightPeers = false;
        if (settings.arguments is CircleEntity) {
          circle = settings.arguments as CircleEntity;
        } else if (settings.arguments is String) {
          circle = CircleEntity(
            id: settings.arguments as String,
            name: 'Circle',
          );
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          if (map['circle'] is CircleEntity) {
            circle = map['circle'] as CircleEntity;
          } else {
            circle = CircleEntity(
              id: (map['circle_id'] ?? map['circleId'] ?? map['id'] ?? '')
                  .toString(),
              name:
                  (map['circle_name'] ??
                          map['circleName'] ??
                          map['name'] ??
                          map['title'] ??
                          'Circle')
                      .toString(),
            );
          }
          scrollToPeers = map['scrollToPeers'] == true;
          highlightPeers = map['highlightPeers'] == true;
        }
        return MaterialPageRoute(
          builder: (_) => CircleDetailScreen(
            circle: circle,
            scrollToPeers: scrollToPeers,
            highlightPeers: highlightPeers,
          ),
          settings: settings,
        );
      case AppRoutes.circleMembers:
        final circle = settings.arguments as CircleEntity;
        return MaterialPageRoute(
          builder: (_) => CircleMembersScreen(circle: circle),
          settings: settings,
        );
      case AppRoutes.circleCategories:
        final args = (settings.arguments is Map)
            ? Map<String, dynamic>.from(settings.arguments as Map)
            : <String, dynamic>{};
        final circle = args['circle'] as CircleEntity?;
        final initialTab = (args['initialTab'] is int)
            ? args['initialTab'] as int
            : 0;
        final preloadedOpen =
            args['openCategories'] as List<CircleOpenCategoryEntity>?;
        final preloadedClosed =
            args['closedCategories'] as List<CircleClosedCategoryEntity>?;
        if (circle != null) {
          return MaterialPageRoute(
            builder: (_) => CircleCategoriesScreen(
              circle: circle,
              initialTabIndex: initialTab,
              preloadedOpen: preloadedOpen,
              preloadedClosed: preloadedClosed,
            ),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => const CirclesScreen(),
          settings: settings,
        );
      case AppRoutes.circleSubcategories:
        final args = (settings.arguments is Map)
            ? Map<String, dynamic>.from(settings.arguments as Map)
            : <String, dynamic>{};
        return MaterialPageRoute(
          builder: (_) => CircleSubcategoriesScreen(
            circleId: args['circleId']?.toString() ?? '',
            circleName: args['circleName']?.toString() ?? 'Circle',
            isPicker: args['isPicker'] == true,
          ),
          settings: settings,
        );
      case AppRoutes.circleJoin:
        final args = (settings.arguments is Map)
            ? Map<String, dynamic>.from(settings.arguments as Map)
            : <String, dynamic>{};
        final circleObj = args['circle'];
        final circleId =
            (args['circleId'] != null &&
                args['circleId'].toString().trim().isNotEmpty)
            ? args['circleId'].toString().trim()
            : (circleObj is CircleEntity
                      ? circleObj.id
                      : (circleObj is Map
                            ? circleObj['id']?.toString()
                            : null)) ??
                  '';
        final defaultSectorName =
            args['defaultSectorName']?.toString() ??
            args['circleName']?.toString() ??
            (circleObj is CircleEntity ? circleObj.name : null);
        final defaultSectorId =
            args['defaultSectorId']?.toString() ??
            (circleObj is CircleEntity ? circleObj.id : null);

        CircleCategoryEntity? preselectedCategory =
            args['preselectedCategory'] as CircleCategoryEntity?;
        if (preselectedCategory == null &&
            args['defaultCategoryName'] != null &&
            args['defaultCategoryName'].toString().trim().isNotEmpty) {
          preselectedCategory = CircleCategoryEntity(
            id:
                args['defaultCategoryId']?.toString() ??
                args['defaultSectorId']?.toString() ??
                '',
            name: args['defaultCategoryName'].toString(),
          );
        }

        return MaterialPageRoute(
          builder: (_) => CircleJoinScreen(
            circleId: circleId,
            defaultSectorName: defaultSectorName,
            defaultSectorId: defaultSectorId,
            preselectedCategory: preselectedCategory,
            isOtherCategory: args['isOtherCategory'] == true,
            customCategoryName: args['customCategoryName']?.toString(),
          ),
          settings: settings,
        );
      case AppRoutes.joinRequestStatus:
        final args = (settings.arguments is Map)
            ? Map<String, dynamic>.from(settings.arguments as Map)
            : <String, dynamic>{};
        return MaterialPageRoute(
          builder: (_) => JoinRequestStatusScreen(
            requestId: args['requestId']?.toString() ?? '',
            circleName: args['circleName']?.toString() ?? 'Circle',
          ),
          settings: settings,
        );
      case AppRoutes.firstOfferPaywall:
        return MaterialPageRoute(
          builder: (_) => const MembershipPaywallEntry(),
          settings: settings,
        );
      case AppRoutes.membershipPaywall:
        final skipOffer =
            settings.arguments is Map &&
            (settings.arguments as Map)['skipOffer'] == true;
        return MaterialPageRoute(
          builder: (_) => MembershipPaywallEntry(skipOffer: skipOffer),
          settings: settings,
        );
      case AppRoutes.testimonials:
        TestimonialTab initialTestimonialTab = TestimonialTab.received;
        if (settings.arguments is TestimonialTab) {
          initialTestimonialTab = settings.arguments as TestimonialTab;
        } else if (settings.arguments is String) {
          final s = (settings.arguments as String).toLowerCase();
          if (s.contains('given') || s.contains('sent')) {
            initialTestimonialTab = TestimonialTab.given;
          } else if (s.contains('leaderboard')) {
            initialTestimonialTab = TestimonialTab.leaderboard;
          } else {
            initialTestimonialTab = TestimonialTab.received;
          }
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          final tabVal = map['tab'] ?? map['initialTab'];
          if (tabVal is TestimonialTab) {
            initialTestimonialTab = tabVal;
          } else if (tabVal is String) {
            final s = tabVal.toLowerCase();
            if (s.contains('given') || s.contains('sent')) {
              initialTestimonialTab = TestimonialTab.given;
            } else if (s.contains('leaderboard')) {
              initialTestimonialTab = TestimonialTab.leaderboard;
            } else {
              initialTestimonialTab = TestimonialTab.received;
            }
          }
        }
        return MaterialPageRoute(
          builder: (_) => TestimonialsScreen(initialTab: initialTestimonialTab),
          settings: settings,
        );
      case AppRoutes.peerTestimonials:
        final args = settings.arguments;
        String peerId = '';
        String peerName = 'Peer';
        if (args is String) {
          peerId = args;
        } else if (args is Map) {
          peerId = args['peerId']?.toString() ?? '';
          peerName = args['peerName']?.toString() ?? 'Peer';
        }
        return MaterialPageRoute(
          builder: (_) =>
              PeerTestimonialsScreen(peerId: peerId, peerName: peerName),
          settings: settings,
        );
      case AppRoutes.addTestimonial:
        return MaterialPageRoute(
          builder: (_) => const AddTestimonialScreen(),
          settings: settings,
        );
      case AppRoutes.businessDeals:
        BusinessDealTab initialDealTab = BusinessDealTab.received;
        if (settings.arguments is BusinessDealTab) {
          initialDealTab = settings.arguments as BusinessDealTab;
        } else if (settings.arguments is String) {
          final s = (settings.arguments as String).toLowerCase();
          if (s.contains('given') || s.contains('sent')) {
            initialDealTab = BusinessDealTab.given;
          } else if (s.contains('leaderboard')) {
            initialDealTab = BusinessDealTab.leaderboard;
          } else {
            initialDealTab = BusinessDealTab.received;
          }
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          final tabVal = map['tab'] ?? map['initialTab'];
          if (tabVal is BusinessDealTab) {
            initialDealTab = tabVal;
          } else if (tabVal is String) {
            final s = tabVal.toLowerCase();
            if (s.contains('given') || s.contains('sent')) {
              initialDealTab = BusinessDealTab.given;
            } else if (s.contains('leaderboard')) {
              initialDealTab = BusinessDealTab.leaderboard;
            } else {
              initialDealTab = BusinessDealTab.received;
            }
          }
        }
        return MaterialPageRoute(
          builder: (_) => BusinessDealsScreen(initialTab: initialDealTab),
          settings: settings,
        );
      case AppRoutes.peerBusinessDeals:
        final args = settings.arguments;
        String peerId = '';
        String peerName = 'Peer';
        if (args is String) {
          peerId = args;
        } else if (args is Map) {
          peerId = args['peerId']?.toString() ?? '';
          peerName = args['peerName']?.toString() ?? 'Peer';
        }
        return MaterialPageRoute(
          builder: (_) =>
              PeerBusinessDealsScreen(peerId: peerId, peerName: peerName),
          settings: settings,
        );
      case AppRoutes.addBusinessDeal:
        return MaterialPageRoute(
          builder: (_) => const AddBusinessDealScreen(),
          settings: settings,
        );
      case AppRoutes.referrals:
        ReferralTab initialRefTab = ReferralTab.received;
        if (settings.arguments is ReferralTab) {
          initialRefTab = settings.arguments as ReferralTab;
        } else if (settings.arguments is String) {
          final s = (settings.arguments as String).toLowerCase();
          if (s.contains('given') || s.contains('sent')) {
            initialRefTab = ReferralTab.given;
          } else if (s.contains('leaderboard')) {
            initialRefTab = ReferralTab.leaderboard;
          } else {
            initialRefTab = ReferralTab.received;
          }
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          final tabVal = map['tab'] ?? map['initialTab'];
          if (tabVal is ReferralTab) {
            initialRefTab = tabVal;
          } else if (tabVal is String) {
            final s = tabVal.toLowerCase();
            if (s.contains('given') || s.contains('sent')) {
              initialRefTab = ReferralTab.given;
            } else if (s.contains('leaderboard')) {
              initialRefTab = ReferralTab.leaderboard;
            } else {
              initialRefTab = ReferralTab.received;
            }
          }
        }
        return MaterialPageRoute(
          builder: (_) => ReferralsScreen(initialTab: initialRefTab),
          settings: settings,
        );
      case AppRoutes.polaroidReferAndEarn:
      case AppRoutes.referAndEarn:
        String? referralCode;
        String? userName;
        String? userImageUrl;
        String? shareUrl;
        int rewardCoins = 100;

        if (settings.arguments is String) {
          referralCode = settings.arguments as String;
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          referralCode =
              map['referralCode']?.toString() ??
              map['ref']?.toString() ??
              map['code']?.toString();
          userName = map['userName']?.toString() ?? map['name']?.toString();
          userImageUrl =
              map['userImageUrl']?.toString() ??
              map['avatar']?.toString() ??
              map['image']?.toString();
          shareUrl = map['shareUrl']?.toString() ?? map['link']?.toString();
          if (map['rewardCoins'] is int) {
            rewardCoins = map['rewardCoins'] as int;
          }
        }

        return MaterialPageRoute(
          builder: (_) => PolaroidReferAndEarnScreen(
            referralCode: referralCode,
            userName: userName,
            userImageUrl: userImageUrl,
            shareUrl: shareUrl,
            rewardCoins: rewardCoins,
          ),
          settings: settings,
        );
      case AppRoutes.addReferral:
        PeerEntity? initialPeer;
        if (settings.arguments is PeerEntity) {
          initialPeer = settings.arguments as PeerEntity;
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          if (map['peer'] is PeerEntity) {
            initialPeer = map['peer'] as PeerEntity;
          }
        }
        return MaterialPageRoute(
          builder: (_) => AddReferralScreen(initialPeer: initialPeer),
          settings: settings,
        );
      case AppRoutes.inviteContacts:
      case '/contact-invitations':
      case '/contact-invitations/send':
        return MaterialPageRoute(
          builder: (_) => const InviteContactsScreen(),
          settings: settings,
        );
      case AppRoutes.contactInvitationsHistory:
      case '/contact-invitations/history':
        return MaterialPageRoute(
          builder: (_) => const ContactInvitationsHistoryScreen(),
          settings: settings,
        );
      case AppRoutes.p2pMeetings:
      case '/p2p_meetings':
      case '/activity_p2p_meeting':
      case '/p2p_meeting_request':
        int initialTab = 0;
        int initialSubTab = 0;
        bool autoOpen = false;
        if (settings.arguments is int) {
          initialTab = settings.arguments as int;
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          initialTab =
              (map['initialTabIndex'] ?? map['tabIndex'] ?? map['tab'] ?? 0)
                  as int;
          initialSubTab =
              (map['initialSubTabIndex'] ??
                      map['subTabIndex'] ??
                      map['subTab'] ??
                      0)
                  as int;
          autoOpen =
              map['autoOpenScheduleSheet'] == true ||
              map['openScheduleSheet'] == true;
        }
        return MaterialPageRoute(
          builder: (_) => P2pMeetingsScreen(
            initialTabIndex: initialTab,
            initialSubTabIndex: initialSubTab,
            autoOpenScheduleSheet: autoOpen,
          ),
          settings: settings,
        );
      case AppRoutes.groupMeetings:
        return MaterialPageRoute(
          builder: (_) => GroupMeetingsScreen(
            initialTab: settings.arguments is GroupMeetingTab
                ? settings.arguments as GroupMeetingTab
                : GroupMeetingTab.upcoming,
          ),
          settings: settings,
        );
      case AppRoutes.createGroupMeeting:
        return MaterialPageRoute(
          builder: (_) => const CreateGroupMeetingScreen(),
          settings: settings,
        );
      case AppRoutes.groupMeeting:
        return MaterialPageRoute(
          builder: (_) => GroupMeetingScreen(
            meetingId: settings.arguments.toString(),
          ),
          settings: settings,
        );
      case AppRoutes.addP2pMeeting:
        PeerEntity? initialPeer;
        DateTime? initialDate;
        String? initialPlace;
        String? initialMeetingRequestId;
        if (settings.arguments is PeerEntity) {
          initialPeer = settings.arguments as PeerEntity;
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          initialPeer = map['peer'] as PeerEntity?;
          if (initialPeer == null) {
            final pid =
                (map['peerId'] ??
                        map['peer_id'] ??
                        map['to_user_id'] ??
                        map['toUserId'] ??
                        '')
                    .toString();
            final pname =
                (map['peerName'] ??
                        map['peer_name'] ??
                        map['to_user_name'] ??
                        map['displayName'] ??
                        '')
                    .toString();
            if (pid.isNotEmpty || pname.isNotEmpty) {
              initialPeer = PeerEntity(
                id: pid,
                displayName: pname.isNotEmpty ? pname : 'Peer',
                companyName:
                    (map['companyName'] ??
                            map['company_name'] ??
                            map['to_user_company'])
                        ?.toString(),
                profilePhotoUrl:
                    (map['peerAvatar'] ??
                            map['avatar_url'] ??
                            map['profilePhotoUrl'])
                        ?.toString(),
                city: (map['city'] ?? map['location'])?.toString(),
              );
            }
          }
          initialDate = map['date'] as DateTime?;
          initialPlace = map['place'] as String?;
          initialMeetingRequestId =
              (map['p2p_meeting_request_id'] ??
                      map['meeting_request_id'] ??
                      map['request_id'])
                  ?.toString();
        }
        return MaterialPageRoute(
          builder: (_) => AddP2pMeetingScreen(
            initialPeer: initialPeer,
            initialDate: initialDate,
            initialPlace: initialPlace,
            initialMeetingRequestId: initialMeetingRequestId,
          ),
          settings: settings,
        );
      case AppRoutes.leaderboard:
        return MaterialPageRoute(
          builder: (_) => const LeaderboardScreen(type: LeaderboardType.coins),
          settings: settings,
        );
      case AppRoutes.impactLeaderboard:
        return MaterialPageRoute(
          builder: (_) => const LeaderboardScreen(type: LeaderboardType.impact),
          settings: settings,
        );
      case AppRoutes.coinGuidelines:
        return MaterialPageRoute(
          builder: (_) => const CoinGuidelinesScreen(),
          settings: settings,
        );
      case AppRoutes.impactGuidelines:
        return MaterialPageRoute(
          builder: (_) => const ImpactGuidelinesScreen(),
          settings: settings,
        );
      case AppRoutes.vyapaarJagatStory:
        return MaterialPageRoute(
          builder: (_) => const VyapaarJagatStoryScreen(),
          settings: settings,
        );
      case AppRoutes.leadershipCertificate:
      case '/leadership-certification':
      case '/leadership_certification':
      case '/leadership_certificate':
        return MaterialPageRoute(
          builder: (_) => const LeadershipCertificationScreen(),
          settings: settings,
        );
      case AppRoutes.entrepreneurCertificate:
      case '/entrepreneur-certification':
      case '/entrepreneur_certification':
      case '/entrepreneur_certificate':
        return MaterialPageRoute(
          builder: (_) => const EntrepreneurCertificationScreen(),
          settings: settings,
        );
      case '/certification':
      case '/certifications':
      case '/certificate':
      case '/certificates':
      case '/certification_approved':
      case '/certification-approved':
        final dynamic rawArgs = settings.arguments;
        final bool isLead =
            (rawArgs is Map &&
                ((rawArgs['type']?.toString().toLowerCase().contains(
                          'leader',
                        ) ??
                        false) ||
                    (rawArgs['certification_type']
                            ?.toString()
                            .toLowerCase()
                            .contains('leader') ??
                        false))) ||
            (rawArgs is String && rawArgs.toLowerCase().contains('leader'));
        return MaterialPageRoute(
          builder: (_) => isLead
              ? const LeadershipCertificationScreen()
              : const EntrepreneurCertificationScreen(),
          settings: settings,
        );
      case AppRoutes.askTypes:
        final flow = settings.arguments as AskFlowEntity;
        return MaterialPageRoute(
          builder: (_) => AskTypesScreen(flow: flow),
          settings: settings,
        );
      case AppRoutes.askBrief:
        if (settings.arguments is! Map<String, dynamic>) {
          return MaterialPageRoute(
            builder: (_) => const AskFlowSelectionScreen(),
            settings: settings,
          );
        }
        final args = settings.arguments as Map<String, dynamic>;
        final flow = args['flow'] as AskFlowEntity?;
        final type = args['type'] as AskTypeEntity?;
        if (flow == null || type == null) {
          return MaterialPageRoute(
            builder: (_) => const AskFlowSelectionScreen(),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => AskStep1BriefScreen(flow: flow, type: type),
          settings: settings,
        );
      case AppRoutes.askFilters:
        final submission = settings.arguments as AskSubmissionEntity;
        return MaterialPageRoute(
          builder: (_) => AskStep2FiltersScreen(submission: submission),
          settings: settings,
        );
      case AppRoutes.askReferralReason:
        final submission = settings.arguments as AskSubmissionEntity;
        return MaterialPageRoute(
          builder: (_) => AskReferralReasonScreen(submission: submission),
          settings: settings,
        );
      case AppRoutes.askPreview:
        final submission = settings.arguments as AskSubmissionEntity;
        return MaterialPageRoute(
          builder: (_) => AskStep3PreviewScreen(submission: submission),
          settings: settings,
        );
      case AppRoutes.askMatches:
        final args = (settings.arguments is Map)
            ? (settings.arguments as Map).cast<String, dynamic>()
            : <String, dynamic>{};
        final askId = (args['askId'] ?? '').toString();
        final submission = args['submission'] as AskSubmissionEntity?;
        final flowTitle = (args['flowName'] ?? args['title']) as String?;
        return MaterialPageRoute(
          builder: (_) => AskMatchesScreen(
            askId: askId,
            submission: submission,
            flowTitle: flowTitle,
          ),
          settings: settings,
        );
      case AppRoutes.askResponses:
        final args = (settings.arguments is Map)
            ? (settings.arguments as Map).cast<String, dynamic>()
            : <String, dynamic>{};
        final askId =
            (args['askId'] ??
                    args['id'] ??
                    (settings.arguments is String
                        ? settings.arguments as String
                        : ''))
                .toString();
        final title = (args['title'] ?? args['askTitle'] ?? '').toString();
        final flowName = (args['flowName'] ?? '').toString();
        final askItem = args['askItem'] as AskItemEntity?;
        return MaterialPageRoute(
          builder: (_) => AskResponsesListScreen(
            askId: askId,
            askTitle: title.isNotEmpty ? title : askItem?.title,
            flowName: flowName.isNotEmpty ? flowName : askItem?.flowName,
            askItem: askItem,
          ),
          settings: settings,
        );
      case AppRoutes.askExpressInterest:
        final args = (settings.arguments is Map)
            ? (settings.arguments as Map).cast<String, dynamic>()
            : <String, dynamic>{};
        final askId = (args['askId'] ?? '').toString();
        final title = (args['title'] ?? '').toString();
        final flowName = (args['flowName'] ?? 'Collaboration').toString();
        final initialStance = (args['initialStance'] ?? 'can_help_directly')
            .toString();
        final peer =
            args['peer'] as AskMatchPeerEntity? ??
            AskMatchPeerEntity(
              id: '',
              name: 'Peer',
              businessType: '',
              location: '',
              typeLabel: flowName,
              isTypeMatched: true,
              capitalLabel: '',
              isCapitalMatched: true,
              stageLabel: '',
              isStageMatched: true,
            );
        final submission =
            args['submission'] as AskSubmissionEntity? ??
            AskSubmissionEntity(
              flow: AskFlowEntity(
                id: 'collab',
                code: 'collaboration',
                name: flowName,
                description: '',
              ),
              type: AskTypeEntity(
                id: 'collab',
                flowId: 'collab',
                code: 'collab',
                name: flowName,
              ),
              goal: title,
            );
        return MaterialPageRoute(
          builder: (_) => AskExpressInterestScreen(
            peer: peer,
            submission: submission,
            askId: askId,
            initialStance: initialStance,
          ),
          settings: settings,
        );
      case AppRoutes.askCollaborationRoom:
        final args = (settings.arguments is Map)
            ? (settings.arguments as Map).cast<String, dynamic>()
            : <String, dynamic>{};
        final askIdCollabRoom = (args['askId'] ?? args['id'] ?? '').toString();
        final peer =
            args['peer'] as AskMatchPeerEntity? ??
            const AskMatchPeerEntity(
              id: '',
              name: 'Peer',
              businessType: '',
              location: '',
              typeLabel: 'Collaboration',
              isTypeMatched: true,
              capitalLabel: '',
              isCapitalMatched: true,
              stageLabel: '',
              isStageMatched: true,
            );
        final rawSubmissionCollab =
            args['submission'] as AskSubmissionEntity? ??
            const AskSubmissionEntity(
              flow: AskFlowEntity(
                id: 'collab',
                code: 'collaboration',
                name: 'Collaboration',
                description: '',
              ),
              type: AskTypeEntity(
                id: 'collab',
                flowId: 'collab',
                code: 'collab',
                name: 'Collaboration',
              ),
              goal: '',
            );
        final submission =
            (askIdCollabRoom.isNotEmpty && rawSubmissionCollab.askId == null)
            ? rawSubmissionCollab.copyWith(askId: askIdCollabRoom)
            : rawSubmissionCollab;
        final isPoster = (args['isPoster'] as bool?) ?? false;
        return MaterialPageRoute(
          builder: (_) => AskCollaborationRoomScreen(
            peer: peer,
            submission: submission,
            isPoster: isPoster,
          ),
          settings: settings,
        );
      case AppRoutes.askReferralContact:
        final args = (settings.arguments is Map)
            ? (settings.arguments as Map).cast<String, dynamic>()
            : <String, dynamic>{};
        final peer =
            args['peer'] as AskMatchPeerEntity? ??
            const AskMatchPeerEntity(
              id: '',
              name: 'Peer',
              businessType: '',
              location: '',
              typeLabel: '',
              isTypeMatched: false,
              capitalLabel: '',
              isCapitalMatched: false,
              stageLabel: '',
              isStageMatched: false,
            );
        final submission =
            args['submission'] as AskSubmissionEntity? ??
            const AskSubmissionEntity(
              flow: AskFlowEntity(
                id: 'referral',
                code: 'referral',
                name: 'Referral',
                description: '',
              ),
              type: AskTypeEntity(
                id: 'referral',
                flowId: 'referral',
                code: 'referral',
                name: 'Referral',
              ),
              goal: '',
            );
        final askId = (args['askId'] ?? '').toString();
        return MaterialPageRoute(
          builder: (_) => AskReferralContactScreen(
            askId: askId,
            peer: peer,
            submission: submission,
          ),
          settings: settings,
        );
      case AppRoutes.askCollaborationOutcome:
        final args = (settings.arguments is Map)
            ? (settings.arguments as Map).cast<String, dynamic>()
            : <String, dynamic>{};
        final askIdCollabOutcome = (args['askId'] ?? args['id'] ?? '')
            .toString();
        final peer =
            args['peer'] as AskMatchPeerEntity? ??
            const AskMatchPeerEntity(
              id: '',
              name: 'Peer',
              businessType: '',
              location: '',
              typeLabel: 'Collaboration',
              isTypeMatched: true,
              capitalLabel: '',
              isCapitalMatched: true,
              stageLabel: '',
              isStageMatched: true,
            );
        final rawSubmission =
            args['submission'] as AskSubmissionEntity? ??
            const AskSubmissionEntity(
              flow: AskFlowEntity(
                id: 'collab',
                code: 'collaboration',
                name: 'Collaboration',
                description: '',
              ),
              type: AskTypeEntity(
                id: 'collab',
                flowId: 'collab',
                code: 'collab',
                name: 'Collaboration',
              ),
              goal: '',
            );
        final submission =
            (askIdCollabOutcome.isNotEmpty && rawSubmission.askId == null)
            ? rawSubmission.copyWith(askId: askIdCollabOutcome)
            : rawSubmission;
        return MaterialPageRoute(
          builder: (_) =>
              AskCollaborationOutcomeScreen(peer: peer, submission: submission),
          settings: settings,
        );
      case AppRoutes.askHelpResponse:
        final args = (settings.arguments is Map)
            ? (settings.arguments as Map).cast<String, dynamic>()
            : <String, dynamic>{};
        final askId = (args['askId'] ?? '').toString();
        final title = (args['title'] ?? '').toString();
        final flowName = (args['flowName'] ?? 'Help & Advice').toString();
        final peer =
            args['peer'] as AskMatchPeerEntity? ??
            AskMatchPeerEntity(
              id: '',
              name: 'Peer',
              businessType: '',
              location: '',
              typeLabel: flowName,
              isTypeMatched: true,
              capitalLabel: '',
              isCapitalMatched: true,
              stageLabel: '',
              isStageMatched: true,
            );
        final submission =
            args['submission'] as AskSubmissionEntity? ??
            AskSubmissionEntity(
              flow: AskFlowEntity(
                id: 'help',
                code: 'help',
                name: flowName,
                description: '',
              ),
              type: AskTypeEntity(
                id: 'help',
                flowId: 'help',
                code: 'help',
                name: flowName,
              ),
              goal: title,
            );
        return MaterialPageRoute(
          builder: (_) => AskHelpResponseScreen(
            peer: peer,
            submission: submission,
            askId: askId,
          ),
          settings: settings,
        );
      case AppRoutes.askHelpOutcome:
        final args = (settings.arguments is Map)
            ? (settings.arguments as Map).cast<String, dynamic>()
            : <String, dynamic>{};
        final askIdHelp = (args['askId'] ?? args['id'] ?? '').toString();
        final peer =
            args['peer'] as AskMatchPeerEntity? ??
            const AskMatchPeerEntity(
              id: '',
              name: 'Peer',
              businessType: '',
              location: '',
              typeLabel: 'Help',
              isTypeMatched: true,
              capitalLabel: '',
              isCapitalMatched: true,
              stageLabel: '',
              isStageMatched: true,
            );
        final rawSubmissionHelp =
            args['submission'] as AskSubmissionEntity? ??
            const AskSubmissionEntity(
              flow: AskFlowEntity(
                id: 'help',
                code: 'help',
                name: 'Help',
                description: '',
              ),
              type: AskTypeEntity(
                id: 'help',
                flowId: 'help',
                code: 'help',
                name: 'Help',
              ),
              goal: '',
            );
        final submission =
            (askIdHelp.isNotEmpty && rawSubmissionHelp.askId == null)
            ? rawSubmissionHelp.copyWith(askId: askIdHelp)
            : rawSubmissionHelp;
        return MaterialPageRoute(
          builder: (_) =>
              AskHelpOutcomeScreen(peer: peer, submission: submission),
          settings: settings,
        );
      case AppRoutes.askReferralOutcome:
        final args = (settings.arguments is Map)
            ? (settings.arguments as Map).cast<String, dynamic>()
            : <String, dynamic>{};
        final askIdRef = (args['askId'] ?? args['id'] ?? '').toString();
        final peer =
            args['peer'] as AskMatchPeerEntity? ??
            const AskMatchPeerEntity(
              id: '',
              name: 'Peer',
              businessType: '',
              location: '',
              typeLabel: 'Referral',
              isTypeMatched: true,
              capitalLabel: '',
              isCapitalMatched: true,
              stageLabel: '',
              isStageMatched: true,
            );
        final rawSubmissionRef =
            args['submission'] as AskSubmissionEntity? ??
            const AskSubmissionEntity(
              flow: AskFlowEntity(
                id: 'referral',
                code: 'referral',
                name: 'Referral',
                description: '',
              ),
              type: AskTypeEntity(
                id: 'referral',
                flowId: 'referral',
                code: 'referral',
                name: 'Referral',
              ),
              goal: '',
            );
        final submission =
            (askIdRef.isNotEmpty && rawSubmissionRef.askId == null)
            ? rawSubmissionRef.copyWith(askId: askIdRef)
            : rawSubmissionRef;
        return MaterialPageRoute(
          builder: (_) =>
              AskReferralOutcomeScreen(peer: peer, submission: submission),
          settings: settings,
        );
      case AppRoutes.asksCollaboration:
        {
          int initialTab = 1;
          String? highlightAskId;
          bool openSpecificAsk = false;
          if (settings.arguments is int) {
            initialTab = settings.arguments as int;
          } else if (settings.arguments is Map) {
            final map = settings.arguments as Map;
            initialTab =
                (map['initialTab'] ?? map['initialTabIndex'] ?? 1) as int;
            highlightAskId =
                (map['highlightAskId'] ?? map['askId'] ?? map['id'])
                    ?.toString();
            openSpecificAsk = map['openSpecificAsk'] == true;
          } else if (settings.arguments is String) {
            highlightAskId = settings.arguments as String;
          }
          return MaterialPageRoute(
            builder: (_) => PeersAsksHubScreen(
              initialTabIndex: initialTab,
              highlightAskId: highlightAskId,
              openSpecificAsk: openSpecificAsk,
              flowCode: 'collaboration',
              flowTitle: 'Collaboration Asks',
            ),
            settings: settings,
          );
        }
      case AppRoutes.asksReferral:
        {
          int initialTab = 1;
          String? highlightAskId;
          if (settings.arguments is int) {
            initialTab = settings.arguments as int;
          } else if (settings.arguments is Map) {
            final map = settings.arguments as Map;
            initialTab =
                (map['initialTab'] ?? map['initialTabIndex'] ?? 1) as int;
            highlightAskId =
                (map['highlightAskId'] ?? map['askId'] ?? map['id'])
                    ?.toString();
          } else if (settings.arguments is String) {
            highlightAskId = settings.arguments as String;
          }
          return MaterialPageRoute(
            builder: (_) => PeersAsksHubScreen(
              initialTabIndex: initialTab,
              highlightAskId: highlightAskId,
              flowCode: 'referral',
              flowTitle: 'Referral Asks',
            ),
            settings: settings,
          );
        }
      case AppRoutes.asksHelp:
        {
          int initialTab = 1;
          String? highlightAskId;
          if (settings.arguments is int) {
            initialTab = settings.arguments as int;
          } else if (settings.arguments is Map) {
            final map = settings.arguments as Map;
            initialTab =
                (map['initialTab'] ?? map['initialTabIndex'] ?? 1) as int;
            highlightAskId =
                (map['highlightAskId'] ?? map['askId'] ?? map['id'])
                    ?.toString();
          } else if (settings.arguments is String) {
            highlightAskId = settings.arguments as String;
          }
          return MaterialPageRoute(
            builder: (_) => PeersAsksHubScreen(
              initialTabIndex: initialTab,
              highlightAskId: highlightAskId,
              flowCode: 'help',
              flowTitle: 'Get Help Asks',
            ),
            settings: settings,
          );
        }
      case AppRoutes.peersFeed:
      case AppRoutes.myAsks:
      case AppRoutes.openAsks:
      case AppRoutes.openRequirements:
        final defaultTab = (settings.name == AppRoutes.myAsks) ? 0 : 1;
        int initialTab = defaultTab;
        String? highlightAskId;
        String? flowCode;
        String? flowTitle;
        if (settings.arguments is int) {
          initialTab = settings.arguments as int;
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          initialTab =
              (map['initialTab'] ?? map['initialTabIndex'] ?? defaultTab)
                  as int;
          highlightAskId = (map['highlightAskId'] ?? map['askId'] ?? map['id'])
              ?.toString();
          flowCode = map['flowCode']?.toString();
          flowTitle = map['flowTitle']?.toString();
        } else if (settings.arguments is String) {
          highlightAskId = settings.arguments as String;
        }
        return MaterialPageRoute(
          builder: (_) => PeersAsksHubScreen(
            initialTabIndex: initialTab,
            highlightAskId: highlightAskId,
            flowCode: flowCode,
            flowTitle: flowTitle,
          ),
          settings: settings,
        );
      case AppRoutes.collaborations:
        final initialTab = settings.arguments is int
            ? settings.arguments as int
            : 1;
        return MaterialPageRoute(
          builder: (_) => PeersAsksHubScreen(
            initialTabIndex: initialTab,
            flowCode: 'collaboration',
            flowTitle: 'Collaboration Asks',
          ),
          settings: settings,
        );
      case AppRoutes.addCollaboration:
      case AppRoutes.postAsk:
      case AppRoutes.collaborationAsk:
        return MaterialPageRoute(
          builder: (_) => const AskFlowSelectionScreen(),
          settings: settings,
        );
      case AppRoutes.recommendPeer:
        final args = (settings.arguments is Map)
            ? Map<String, dynamic>.from(settings.arguments as Map)
            : <String, dynamic>{};
        final initialCategory =
            args['initialCategory']?.toString() ??
            args['category']?.toString() ??
            args['categoryName']?.toString();
        final initialCategoryId = args['initialCategoryId'] is int
            ? args['initialCategoryId'] as int
            : int.tryParse(args['initialCategoryId']?.toString() ?? '');
        final initialCircleId =
            args['initialCircleId']?.toString() ?? args['circleId']?.toString();
        final initialCircleName =
            args['initialCircleName']?.toString() ??
            args['circleName']?.toString();
        final initialSectorName = args['initialSectorName']?.toString();
        final initialSubcategoryName = args['initialSubcategoryName']
            ?.toString();
        final isTab = args['isTab'] == true;

        return MaterialPageRoute(
          builder: (_) => RecommendPeerScreen(
            initialCategory: initialCategory,
            initialCategoryId: initialCategoryId,
            initialCircleId: initialCircleId,
            initialCircleName: initialCircleName,
            initialSectorName: initialSectorName,
            initialSubcategoryName: initialSubcategoryName,
            isTab: isTab,
          ),
          settings: settings,
        );
      case AppRoutes.recommendPeerHistory:
        return MaterialPageRoute(
          builder: (_) => const RecommendPeerHistoryScreen(),
          settings: settings,
        );
      case AppRoutes.coins:
        return MaterialPageRoute(
          builder: (_) => const CoinsScreen(),
          settings: settings,
        );
      case AppRoutes.claimCoins:
      case AppRoutes.claimYourCoin:
        final initialTab = settings.arguments is int
            ? settings.arguments as int
            : 0;
        return MaterialPageRoute(
          builder: (_) => ClaimYourCoinScreen(initialTabIndex: initialTab),
          settings: settings,
        );
      case AppRoutes.welcomeCreative:
        return MaterialPageRoute(
          builder: (_) => const WelcomeCreativeTemplateScreen(),
          settings: settings,
        );
      case AppRoutes.recordMeeting:
        return MaterialPageRoute(
          builder: (_) => const RecordMeetingScreen(),
          settings: settings,
        );
      case AppRoutes.homeWidgets:
        return MaterialPageRoute(
          builder: (_) => const HomeWidgetsScreen(),
          settings: settings,
        );
      case AppRoutes.scanCard:
        return MaterialPageRoute(
          builder: (_) => ScanCardScreen(
            args: settings.arguments is ScanCardArgs
                ? settings.arguments as ScanCardArgs
                : const ScanCardArgs(),
          ),
          settings: settings,
        );
      case AppRoutes.scanCardScanner:
        return MaterialPageRoute(
          builder: (_) => const SmartConnectScreen(),
          settings: settings,
        );
      case AppRoutes.scanCardReview:
        return MaterialPageRoute<CardReviewResult>(
          builder: (_) => CardReviewScreen(
            args: settings.arguments is CardReviewArgs
                ? settings.arguments as CardReviewArgs
                : const CardReviewArgs(),
          ),
          settings: settings,
        );
      case AppRoutes.scanCardPreview:
        return MaterialPageRoute(
          builder: (_) => CardPreviewScreen(
            raw: settings.arguments is String
                ? settings.arguments as String
                : '',
          ),
          settings: settings,
        );
      case AppRoutes.scanCardEditor:
        return MaterialPageRoute<bool?>(
          builder: (_) => CardEditorScreen(
            args: settings.arguments is CardEditorArgs
                ? settings.arguments as CardEditorArgs
                : const CardEditorArgs(isMine: true),
          ),
          settings: settings,
        );
      case AppRoutes.scanCardMine:
      case AppRoutes.scanCardDetail:
        final card = settings.arguments;
        if (card is! BusinessCardEntity) {
          return MaterialPageRoute<bool?>(
            builder: (_) => const ScanCardScreen(),
            settings: settings,
          );
        }
        return MaterialPageRoute<bool?>(
          builder: (_) => settings.name == AppRoutes.scanCardMine
              ? MyCardScreen(card: card)
              : CardDetailScreen(card: card),
          settings: settings,
        );
      case AppRoutes.plannerSearch:
        return MaterialPageRoute(
          builder: (_) => const PlannerSearchScreen(),
          settings: settings,
        );
      case AppRoutes.activityPlanner:
        return MaterialPageRoute(
          builder: (_) => ActivityPlannerScreen(
            target: settings.arguments is PlannerLaunchTarget
                ? settings.arguments as PlannerLaunchTarget
                : null,
            tab: settings.arguments is PlannerHubTab
                ? settings.arguments as PlannerHubTab
                : PlannerHubTab.goals,
          ),
          settings: settings,
        );
      case AppRoutes.activityPlannerNoteEditor:
        return MaterialPageRoute(
          builder: (_) => PlannerNoteEditorScreen(
            note: settings.arguments is PlannerNoteEntity
                ? settings.arguments as PlannerNoteEntity
                : null,
            template: settings.arguments is PlannerTemplate
                ? settings.arguments as PlannerTemplate
                : null,
          ),
          settings: settings,
        );
      case AppRoutes.activityPlannerMilestoneEditor:
        return MaterialPageRoute(
          builder: (_) => PlannerMilestoneEditorScreen(
            args: settings.arguments is PlannerMilestoneEditorArgs
                ? settings.arguments as PlannerMilestoneEditorArgs
                : const PlannerMilestoneEditorArgs(),
          ),
          settings: settings,
        );
      case AppRoutes.activityPlannerMilestoneDetail:
        final milestone = settings.arguments;
        if (milestone is! PlannerMilestoneEntity) {
          return MaterialPageRoute(
            builder: (_) => const ActivityPlannerScreen(),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => PlannerMilestoneDetailScreen(milestone: milestone),
          settings: settings,
        );
      case AppRoutes.activityPlannerGoalEditor:
        return MaterialPageRoute(
          builder: (_) => PlannerGoalEditorScreen(
            args: settings.arguments is PlannerGoalEditorArgs
                ? settings.arguments as PlannerGoalEditorArgs
                : const PlannerGoalEditorArgs(),
          ),
          settings: settings,
        );
      case AppRoutes.activityPlannerGoalDetail:
        final goal = settings.arguments;
        if (goal is! PlannerGoalEntity) {
          return MaterialPageRoute(
            builder: (_) => const ActivityPlannerScreen(),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => PlannerGoalDetailScreen(goal: goal),
          settings: settings,
        );
      case AppRoutes.activityPlannerGoalReview:
        final reviewGoal = settings.arguments;
        if (reviewGoal is! PlannerGoalEntity) {
          return MaterialPageRoute(
            builder: (_) => const ActivityPlannerScreen(),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => PlannerGoalReviewScreen(goal: reviewGoal),
          settings: settings,
        );
      case AppRoutes.activityPlannerRoadmap:
        return MaterialPageRoute<void>(
          builder: (_) => RoadmapScreen(
            start: settings.arguments is RoadmapStep
                ? settings.arguments as RoadmapStep
                : null,
          ),
          settings: settings,
        );
      case AppRoutes.activityPlannerVisionGuide:
        return MaterialPageRoute(
          builder: (_) => const VisionGuideScreen(),
          settings: settings,
        );
      case AppRoutes.activityPlannerVisionForm:
        final form = settings.arguments;
        if (form is! VisionFormArgs) {
          return MaterialPageRoute(
            builder: (_) => const ActivityPlannerScreen(),
            settings: settings,
          );
        }
        return MaterialPageRoute<bool>(
          builder: (_) => VisionFormScreen(args: form),
          settings: settings,
        );
      case AppRoutes.activityPlannerVisionTimeline:
        return MaterialPageRoute(
          builder: (_) =>
              const VisionEntriesScreen(kind: VisionEntryKind.timeline),
          settings: settings,
        );
      case AppRoutes.activityPlannerVisionLessons:
        return MaterialPageRoute(
          builder: (_) =>
              const VisionEntriesScreen(kind: VisionEntryKind.lesson),
          settings: settings,
        );
      case AppRoutes.activityPlannerVisionBoard:
        return MaterialPageRoute(
          builder: (_) => const VisionBoardScreen(),
          settings: settings,
        );
      case AppRoutes.activityPlannerVisionPriority:
        final priority = settings.arguments;
        if (priority is! VisionPriorityEntity) {
          return MaterialPageRoute(
            builder: (_) => const ActivityPlannerScreen(),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => VisionPriorityScreen(priority: priority),
          settings: settings,
        );
      case AppRoutes.activityPlannerCalendarSettings:
        return MaterialPageRoute(
          builder: (_) => const PlannerCalendarSettingsScreen(),
          settings: settings,
        );
      case AppRoutes.activityPlannerTaskEditor:
        return MaterialPageRoute(
          builder: (_) => PlannerTaskEditorScreen(
            task: settings.arguments is PlannerTaskEntity
                ? settings.arguments as PlannerTaskEntity
                : null,
            template: settings.arguments is PlannerTemplate
                ? settings.arguments as PlannerTemplate
                : null,
          ),
          settings: settings,
        );
      case AppRoutes.badges:
      case AppRoutes.coinMilestones:
      case '/my-badges':
      case '/my_badges':
      case '/coin-milestones':
      case '/coin_milestones':
      case '/badges/lives-impacted':
      case '/badges/lives_impacted':
      case '/my-badges/lives-impacted':
      case '/my_badges/lives_impacted':
      case '/badges-lives-impacted':
      case '/badges_lives_impacted':
      case '/badges/peers-introduced':
      case '/badges/peers_introduced':
      case '/my-badges/peers-introduced':
      case '/my_badges/peers_introduced':
      case '/badges-peers-introduced':
      case '/badges_peers_introduced':
      case '/peers-introduced-badges':
      case '/peers_introduced_badges':
      case '/lives-impacted-badges':
      case '/lives_impacted_badges':
        String? userId;
        int initialTab =
            (settings.name != null &&
                (settings.name!.toLowerCase().contains('peer') ||
                    settings.name!.toLowerCase().contains('intro') ||
                    settings.name!.toLowerCase().contains('member')))
            ? 1
            : 0;

        int? parseBadgeTab(dynamic raw) {
          if (raw == null) return null;
          if (raw is int) return raw.clamp(0, 1);
          final s = raw.toString().toLowerCase().replaceAll('-', '_').trim();
          if (s.isEmpty) return null;
          if (s == '1' ||
              s == 'peers_introduced' ||
              s == 'peer_introduced' ||
              s == 'introduced_peers' ||
              s == 'introduced' ||
              s == 'member_intro' ||
              s == 'peers' ||
              s.contains('peer') ||
              s.contains('intro')) {
            return 1;
          }
          if (s == '0' ||
              s == 'lives_impacted' ||
              s == 'life_impacted' ||
              s == 'life_impact' ||
              s == 'lives' ||
              s == 'impact' ||
              s.contains('life') ||
              s.contains('live') ||
              s.contains('impact')) {
            return 0;
          }
          return null;
        }

        if (settings.arguments is int) {
          initialTab = (settings.arguments as int).clamp(0, 1);
        } else if (settings.arguments is String) {
          final argStr = (settings.arguments as String).trim();
          final parsedTab = parseBadgeTab(argStr);
          if (parsedTab != null) {
            initialTab = parsedTab;
          } else if (argStr.isNotEmpty) {
            userId = argStr;
          }
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          userId =
              (map['userId'] ??
                      map['user_id'] ??
                      map['peerId'] ??
                      map['peer_id'])
                  ?.toString();
          final parsedTab = parseBadgeTab(
            map['initialTabIndex'] ??
                map['initialTab'] ??
                map['tab'] ??
                map['section'] ??
                map['category'] ??
                map['type'],
          );
          if (parsedTab != null) {
            initialTab = parsedTab;
          }
        }

        return MaterialPageRoute(
          builder: (_) =>
              CoinMilestonesScreen(userId: userId, initialTabIndex: initialTab),
          settings: settings,
        );
      case AppRoutes.lifeImpact:
      case AppRoutes.impactScore:
      case '/life_impact':
      case '/impact_received':
        final initialTab = settings.arguments is int
            ? settings.arguments as int
            : 0;
        return MaterialPageRoute(
          builder: (_) => LifeImpactScreen(initialTabIndex: initialTab),
          settings: settings,
        );
      case AppRoutes.topCommunityBuilders:
      case '/top_community_builders':
      case '/introduced-peers':
      case '/introduced_peers':
        int initialTab =
            (settings.name == '/introduced-peers' ||
                settings.name == '/introduced_peers')
            ? 1
            : 0;
        if (settings.arguments is int) {
          initialTab = (settings.arguments as int).clamp(0, 1);
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          final rawTab =
              map['initialTabIndex'] ?? map['initialTab'] ?? map['tab'];
          if (rawTab is int) {
            initialTab = rawTab.clamp(0, 1);
          } else if (rawTab != null) {
            final s = rawTab.toString().toLowerCase().trim();
            if (s == '1' || s.contains('intro') || s.contains('invite')) {
              initialTab = 1;
            } else if (s == '0' || s.contains('leader') || s.contains('top')) {
              initialTab = 0;
            }
          }
        }
        return MaterialPageRoute(
          builder: (_) =>
              TopCommunityBuildersScreen(initialTabIndex: initialTab),
          settings: settings,
        );
      case AppRoutes.events:
        String? initialFilter;
        if (settings.arguments is String) {
          initialFilter = settings.arguments as String;
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          initialFilter = (map['filter'] ?? map['initialFilter'] ?? map['tab'])
              ?.toString();
        }
        return MaterialPageRoute(
          builder: (_) => EventsScreen(initialFilter: initialFilter),
          settings: settings,
        );
      case AppRoutes.eventDetail:
      case '/event_detail':
      case '/event_details':
      case '/event-details':
      case '/event-feedback':
      case '/event_feedback':
        EventEntity? event;
        bool openFeedback = false;
        if (settings.name == '/event-feedback' ||
            settings.name == '/event_feedback') {
          openFeedback = true;
        }
        if (settings.arguments is EventEntity) {
          event = settings.arguments as EventEntity;
        } else if (settings.arguments is String) {
          event = EventEntity(
            eventId: settings.arguments as String,
            occurrenceId: '',
            title: '',
            startAt: DateTime.now(),
          );
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          if (map['open_feedback'] == true ||
              map['openFeedback'] == true ||
              map['is_feedback'] == true) {
            openFeedback = true;
          }
          String occId = (map['occurrence_id'] ?? map['occurrenceId'] ?? '')
              .toString();
          if (occId.isEmpty &&
              map['occurrences'] is List &&
              (map['occurrences'] as List).isNotEmpty) {
            final first = (map['occurrences'] as List).first;
            if (first is Map) {
              occId = (first['occurrence_id'] ?? first['id'] ?? '').toString();
            }
          }
          event = EventEntity(
            eventId: (map['event_id'] ?? map['eventId'] ?? map['id'] ?? '')
                .toString(),
            occurrenceId: occId,
            title:
                (map['event_title'] ?? map['eventTitle'] ?? map['title'] ?? '')
                    .toString(),
            startAt: DateTime.now(),
          );
        }
        if (event != null && event.eventId.isNotEmpty) {
          return MaterialPageRoute(
            builder: (_) => EventDetailScreen(
              event: event!,
              initialOpenFeedback: openFeedback,
            ),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => const EventsScreen(),
          settings: settings,
        );
      case AppRoutes.myEvents:
        return MaterialPageRoute(
          builder: (_) => const MyEventsScreen(),
          settings: settings,
        );
      case AppRoutes.eventQrTicket:
        EventRegistrationEntity? ticket;
        if (settings.arguments is EventRegistrationEntity) {
          ticket = settings.arguments as EventRegistrationEntity;
        } else if (settings.arguments is UserRegistrationInfo) {
          final u = settings.arguments as UserRegistrationInfo;
          ticket = EventRegistrationEntity(
            registrationId: u.registrationId ?? '',
            eventId: (u.eventId != null && u.eventId!.isNotEmpty)
                ? u.eventId
                : u.occurrenceId,
            occurrenceId: u.occurrenceId,
            qrToken: u.qrToken,
            qrCodeUrl: u.qrCodeUrl,
            status: u.status ?? 'confirmed',
            attendeeName: u.attendeeName,
            startAt: u.startAt,
            location: u.location,
            eventTitle: u.eventTitle,
          );
        } else if (settings.arguments is EventEntity) {
          final e = settings.arguments as EventEntity;
          final u = e.userRegistration;
          final ticketInfo = e.userContext?.ticket;
          ticket = EventRegistrationEntity(
            registrationId: (ticketInfo?.ticketId.isNotEmpty == true)
                ? ticketInfo!.ticketId
                : ((u?.registrationId?.isNotEmpty == true)
                      ? u!.registrationId!
                      : (e.occurrenceId.isNotEmpty
                            ? e.occurrenceId
                            : e.eventId)),
            eventId: e.eventId.isNotEmpty
                ? e.eventId
                : (u?.eventId ?? e.occurrenceId),
            occurrenceId: e.occurrenceId.isNotEmpty
                ? e.occurrenceId
                : u?.occurrenceId,
            qrToken: ticketInfo?.qrCodeData ?? u?.qrToken,
            qrCodeUrl: ticketInfo?.qrImageUrl ?? u?.qrCodeUrl,
            status: e.userContext?.status ?? u?.status ?? 'confirmed',
            attendeeName: u?.attendeeName,
            startAt: e.startAt ?? u?.startAt,
            location: (e.location?.isNotEmpty == true)
                ? e.location
                : u?.location,
            eventTitle: e.title.isNotEmpty ? e.title : u?.eventTitle,
          );
        }
        if (ticket != null) {
          if ((ticket.eventId == null || ticket.eventId!.isEmpty) &&
              ticket.occurrenceId != null &&
              ticket.occurrenceId!.isNotEmpty) {
            ticket = ticket.copyWith(eventId: ticket.occurrenceId);
          }
          return MaterialPageRoute(
            builder: (_) => EventQrTicketScreen(ticket: ticket!),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => const MyEventsScreen(),
          settings: settings,
        );
      case AppRoutes.eventVideos:
        return MaterialPageRoute(
          builder: (_) => const EventGalleryScreen(initialTabIndex: 2),
          settings: settings,
        );
      case AppRoutes.myNetwork:
        return MaterialPageRoute(
          builder: (_) => const MyNetworkScreen(),
          settings: settings,
        );
      case AppRoutes.gratitudeScript:
        return MaterialPageRoute(
          builder: (_) => const GratitudeScriptScreen(),
          settings: settings,
        );
      case AppRoutes.lastMonthActivity:
        return MaterialPageRoute(
          builder: (_) => const LastMonthActivityScreen(),
          settings: settings,
        );
      case AppRoutes.becomeMentor:
        return MaterialPageRoute(
          builder: (_) => const BecomeMentorScreen(),
          settings: settings,
        );
      case AppRoutes.becomeSpeaker:
        return MaterialPageRoute(
          builder: (_) => const BecomeSpeakerScreen(),
          settings: settings,
        );
      case AppRoutes.leadershipRole:
      case '/become-leader':
      case '/become_leader':
      case '/leadership_role':
        String? initialRole;
        if (settings.arguments is String) {
          initialRole = settings.arguments as String;
        } else if (settings.arguments is Map) {
          final m = settings.arguments as Map;
          initialRole = (m['role'] ?? m['leadershipRole'] ?? m['selectedRole'])
              ?.toString();
        }
        return MaterialPageRoute(
          builder: (_) => LeadershipRoleScreen(initialRole: initialRole),
          settings: settings,
        );
      case AppRoutes.tutorials:
        return MaterialPageRoute(
          builder: (_) => const TutorialsScreen(),
          settings: settings,
        );
      case AppRoutes.circulars:
      case '/circular':
        return MaterialPageRoute(
          builder: (_) => const CircularsScreen(),
          settings: settings,
        );
      case AppRoutes.partnerWithUs:
        return MaterialPageRoute(
          builder: (_) => const PartnerWithUsScreen(),
          settings: settings,
        );
      case AppRoutes.registerVisitor:
        return MaterialPageRoute(
          builder: (_) => const RegisterVisitorScreen(),
          settings: settings,
        );
      case AppRoutes.shorts:
        String? targetVideoId;
        String? targetPeerId;
        if (settings.arguments is String) {
          targetVideoId = settings.arguments as String;
        } else if (settings.arguments is Map) {
          final args = settings.arguments as Map;
          targetVideoId = args['videoId']?.toString() ?? args['id']?.toString();
          targetPeerId =
              args['peerId']?.toString() ?? args['userId']?.toString();
        }
        return MaterialPageRoute(
          builder: (_) => ShortsScreen(
            showBackButton: true,
            targetVideoId: targetVideoId,
            targetUserId: targetPeerId,
          ),
          settings: settings,
        );
      case AppRoutes.highlights:
        return MaterialPageRoute(
          builder: (_) => const HighlightsScreen(),
          settings: settings,
        );
      case AppRoutes.editProfileOverview:
        return MaterialPageRoute(
          builder: (_) => const EditProfileOverviewScreen(),
          settings: settings,
        );
      case AppRoutes.editPersonalInfo:
        return MaterialPageRoute(
          builder: (ctx) {
            final profile =
                settings.arguments as ProfileEntity? ??
                ctx.read<ProfileBloc>().state.profile;
            if (profile != null) {
              return EditPersonalInfoScreen(profile: profile);
            }
            return const EditProfileOverviewScreen();
          },
          settings: settings,
        );
      case AppRoutes.editBusinessInfo:
        return MaterialPageRoute(
          builder: (ctx) {
            final profile =
                settings.arguments as ProfileEntity? ??
                ctx.read<ProfileBloc>().state.profile;
            if (profile != null) {
              return EditBusinessInfoScreen(profile: profile);
            }
            return const EditProfileOverviewScreen();
          },
          settings: settings,
        );
      case AppRoutes.editInterestsGoals:
        return MaterialPageRoute(
          builder: (ctx) {
            final profile =
                settings.arguments as ProfileEntity? ??
                ctx.read<ProfileBloc>().state.profile;
            if (profile != null) {
              return EditInterestsGoalsScreen(profile: profile);
            }
            return const EditProfileOverviewScreen();
          },
          settings: settings,
        );
      case AppRoutes.editSocialLinks:
        return MaterialPageRoute(
          builder: (ctx) {
            final profile =
                settings.arguments as ProfileEntity? ??
                ctx.read<ProfileBloc>().state.profile;
            if (profile != null) return EditSocialLinksScreen(profile: profile);
            return const EditProfileOverviewScreen();
          },
          settings: settings,
        );
      case AppRoutes.editMediaPortfolio:
        return MaterialPageRoute(
          builder: (ctx) {
            final args = settings.arguments;
            final profile =
                (args is Map
                    ? args['profile'] as ProfileEntity?
                    : args as ProfileEntity?) ??
                ctx.read<ProfileBloc>().state.profile;
            if (profile != null) {
              return EditMediaPortfolioScreen(
                profile: profile,
                openUploadShortOnLoad:
                    args is Map && args['openUploadShort'] == true,
              );
            }
            return const EditProfileOverviewScreen();
          },
          settings: settings,
        );
      case AppRoutes.editProfessionalJourney:
        return MaterialPageRoute(
          builder: (ctx) {
            final profile =
                settings.arguments as ProfileEntity? ??
                ctx.read<ProfileBloc>().state.profile;
            if (profile != null) {
              return EditProfessionalJourneyScreen(profile: profile);
            }
            return const EditProfileOverviewScreen();
          },
          settings: settings,
        );
      case AppRoutes.editCircleMembership:
        return MaterialPageRoute(
          builder: (ctx) {
            final profile =
                settings.arguments as ProfileEntity? ??
                ctx.read<ProfileBloc>().state.profile;
            if (profile != null) {
              return EditCircleMembershipScreen(profile: profile);
            }
            return const EditProfileOverviewScreen();
          },
          settings: settings,
        );
      case AppRoutes.editAdditionalInfo:
        return MaterialPageRoute(
          builder: (ctx) {
            final profile =
                settings.arguments as ProfileEntity? ??
                ctx.read<ProfileBloc>().state.profile;
            if (profile != null) {
              return EditAdditionalInfoScreen(profile: profile);
            }
            return const EditProfileOverviewScreen();
          },
          settings: settings,
        );
      case AppRoutes.chatList:
        return MaterialPageRoute(
          builder: (_) => const ChatHubScreen(),
          settings: settings,
        );
      case AppRoutes.directChat:
        String? chatId;
        String? peerUserId;
        String? peerName;
        String? peerAvatar;
        String? initialMessage;
        String? attachmentPath;
        String? attachmentType;
        if (settings.arguments is String) {
          final argStr = settings.arguments as String;
          if (argStr.startsWith('chat_') || argStr.length > 30) {
            chatId = argStr;
          } else {
            peerUserId = argStr;
          }
        } else if (settings.arguments is Map) {
          final args = settings.arguments as Map;
          chatId =
              (args['chat_id'] ?? args['conversation_id'] ?? args['chatId'])
                  ?.toString();
          peerUserId =
              (args['peer_id'] ??
                      args['peerId'] ??
                      args['user_id'] ??
                      args['userId'] ??
                      args['sender_id'] ??
                      args['senderId'] ??
                      args['actor_id'] ??
                      args['from_user_id'])
                  ?.toString();
          peerName =
              (args['peer_name'] ??
                      args['peerName'] ??
                      args['user_name'] ??
                      args['userName'] ??
                      args['sender_name'] ??
                      args['senderName'] ??
                      args['name'] ??
                      args['title'])
                  ?.toString();
          peerAvatar =
              (args['peer_avatar'] ??
                      args['peerAvatar'] ??
                      args['avatar_url'] ??
                      args['avatarUrl'] ??
                      args['profile_photo_url'])
                  ?.toString();
          initialMessage =
              (args['initial_message'] ??
                      args['message'] ??
                      args['initial_text'])
                  ?.toString();
          attachmentPath = args['attachment_path']?.toString();
          attachmentType = args['attachment_type']?.toString();
        } else if (settings.arguments is PeerEntity) {
          final p = settings.arguments as PeerEntity;
          peerUserId = p.id;
          peerName = p.displayName;
          peerAvatar = p.profilePhotoUrl;
        }
        return MaterialPageRoute(
          builder: (_) => DirectChatScreen(
            chatId: chatId,
            peerUserId: peerUserId,
            peerName: peerName,
            peerAvatar: peerAvatar,
            initialMessage: initialMessage,
            attachmentPath: attachmentPath,
            attachmentType: attachmentType,
          ),
          settings: settings,
        );
      case AppRoutes.circleChat:
        String circleId = '';
        String? circleName;
        if (settings.arguments is String) {
          circleId = settings.arguments as String;
        } else if (settings.arguments is Map) {
          final args = settings.arguments as Map;
          circleId =
              (args['circle_id'] ??
                      args['circleId'] ??
                      args['circle_chat_id'] ??
                      args['id'] ??
                      '')
                  .toString();
          circleName =
              (args['circle_name'] ??
                      args['circleName'] ??
                      args['name'] ??
                      args['title'])
                  ?.toString();
        } else if (settings.arguments is CircleEntity) {
          final c = settings.arguments as CircleEntity;
          circleId = c.id;
          circleName = c.name;
        }
        return MaterialPageRoute(
          builder: (_) =>
              CircleChatScreen(circleId: circleId, circleName: circleName),
          settings: settings,
        );
      case AppRoutes.circleLeadershipChat:
        String circleId = '';
        String? circleName;
        if (settings.arguments is String) {
          circleId = settings.arguments as String;
        } else if (settings.arguments is Map) {
          final args = settings.arguments as Map;
          circleId =
              (args['circle_id'] ??
                      args['circleId'] ??
                      args['circle_chat_id'] ??
                      args['id'] ??
                      '')
                  .toString();
          circleName =
              (args['circle_name'] ??
                      args['circleName'] ??
                      args['name'] ??
                      args['title'])
                  ?.toString();
        } else if (settings.arguments is CircleEntity) {
          final c = settings.arguments as CircleEntity;
          circleId = c.id;
          circleName = c.name;
        }
        return MaterialPageRoute(
          builder: (_) => CircleLeadershipChatScreen(
            circleId: circleId,
            circleName: circleName,
          ),
          settings: settings,
        );
      case AppRoutes.brandPartnerDetails:
        if (settings.arguments is BrandPartnerEntity) {
          return MaterialPageRoute(
            builder: (_) => BrandPartnerDetailsScreen(
              partner: settings.arguments as BrandPartnerEntity,
            ),
            settings: settings,
          );
        } else if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          final partner = BrandPartnerEntity(
            id: (map['partner_id'] ?? map['id'] ?? '').toString(),
            name: (map['partner_name'] ?? map['name'] ?? 'Brand Partner')
                .toString(),
            logoUrl: (map['logo_url'] ?? map['logo'] ?? '').toString(),
          );
          return MaterialPageRoute(
            builder: (_) => BrandPartnerDetailsScreen(partner: partner),
            settings: settings,
          );
        } else if (settings.arguments is String) {
          final partner = BrandPartnerEntity(
            id: settings.arguments as String,
            name: 'Brand Partner',
          );
          return MaterialPageRoute(
            builder: (_) => BrandPartnerDetailsScreen(partner: partner),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => const HomeScreen(),
          settings: settings,
        );
      case AppRoutes.becomeBrandPartner:
        return MaterialPageRoute(
          builder: (_) => BlocProvider<BrandPartnerBloc>(
            create: (_) => AppDependencies.brandPartnerBloc,
            child: const BecomeBrandPartnerScreen(),
          ),
          settings: settings,
        );
      case AppRoutes.brandPartnerPaywall:
        final formData = settings.arguments as BrandPartnerFormData?;
        if (formData == null) {
          return MaterialPageRoute(
            builder: (_) => BlocProvider<BrandPartnerBloc>(
              create: (_) => AppDependencies.brandPartnerBloc,
              child: const BecomeBrandPartnerScreen(),
            ),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => BlocProvider<BrandPartnerBloc>(
            create: (_) => AppDependencies.brandPartnerBloc,
            child: BrandPartnerPaywallScreen(formData: formData),
          ),
          settings: settings,
        );
      case AppRoutes.brandPartnerApplications:
        return MaterialPageRoute(
          builder: (_) => BlocProvider<BrandPartnerBloc>(
            create: (_) => AppDependencies.brandPartnerBloc,
            child: const BrandPartnerApplicationsListScreen(),
          ),
          settings: settings,
        );
      case AppRoutes.brandPartnerSuccess:
        AdvertiserPaymentResultEntity? result;
        BrandPartnerApplicationEntity? application;
        if (settings.arguments is AdvertiserPaymentResultEntity) {
          result = settings.arguments as AdvertiserPaymentResultEntity;
        } else if (settings.arguments is BrandPartnerApplicationEntity) {
          application = settings.arguments as BrandPartnerApplicationEntity;
        } else if (settings.arguments is Map<String, dynamic>) {
          final map = settings.arguments as Map<String, dynamic>;
          result = map['result'] as AdvertiserPaymentResultEntity?;
          application = map['application'] as BrandPartnerApplicationEntity?;
        }
        return MaterialPageRoute(
          builder: (_) => BrandPartnerSuccessScreen(
            result: result,
            application: application,
          ),
          settings: settings,
        );
      case AppRoutes.helpSupport:
        return MaterialPageRoute(
          builder: (_) => const HelpSupportScreen(),
          settings: settings,
        );
      case AppRoutes.submitTicket:
        String? subject;
        String? description;
        String? department;
        String? priority;
        dynamic attachment;
        String? screenName;

        if (settings.arguments is Map<String, dynamic>) {
          final args = settings.arguments as Map<String, dynamic>;
          subject = args['subject']?.toString();
          description = args['description']?.toString();
          department = args['department']?.toString();
          priority = args['priority']?.toString();
          attachment = args['attachment'];
          screenName = args['screen_name']?.toString();
        }

        return MaterialPageRoute(
          builder: (_) => SubmitTicketScreen(
            initialSubject: subject,
            initialDescription: description,
            initialDepartment: department,
            initialPriority: priority,
            initialAttachment: attachment,
            screenName: screenName,
          ),
          settings: settings,
        );
      case AppRoutes.ticketHistory:
        return MaterialPageRoute(
          builder: (_) => const TicketHistoryScreen(),
          settings: settings,
        );
      case AppRoutes.qrCode:
        // The old Peers QR screen is the Connect with People screen now: its
        // scanner tab is the QR scanner, and its My QR tab is My cards.
        int oldTab = 0;
        if (settings.arguments is int) {
          oldTab = settings.arguments as int;
        } else if (settings.arguments is Map) {
          oldTab = (settings.arguments as Map)['tab'] as int? ?? 0;
        }
        return MaterialPageRoute(
          builder: (_) => ScanCardScreen(
            args: oldTab == 1
                ? const ScanCardArgs(tab: ScanCardArgs.mine)
                : const ScanCardArgs(mode: SmartConnectMode.qr),
          ),
          settings: settings,
        );
      case AppRoutes.storeHome:
        return MaterialPageRoute(
          builder: (_) => const StoreHomeScreen(),
          settings: settings,
        );
      case AppRoutes.productList:
        final args = (settings.arguments is Map)
            ? (settings.arguments as Map).cast<String, dynamic>()
            : <String, dynamic>{};
        return MaterialPageRoute(
          builder: (_) => ProductListScreen(
            categoryId: args['categoryId']?.toString(),
            categoryName: args['categoryName']?.toString(),
          ),
          settings: settings,
        );
      case AppRoutes.productDetail:
        final String productId;
        if (settings.arguments is String) {
          productId = settings.arguments as String;
        } else if (settings.arguments is Map) {
          final args = (settings.arguments as Map).cast<String, dynamic>();
          productId =
              args['productId']?.toString() ??
              args['id']?.toString() ??
              args['product_id']?.toString() ??
              '';
        } else {
          productId = settings.arguments?.toString() ?? '';
        }
        return MaterialPageRoute(
          builder: (_) => ProductDetailScreen(productId: productId),
          settings: settings,
        );
      case AppRoutes.storeCart:
        return MaterialPageRoute(
          builder: (_) => const CartScreen(),
          settings: settings,
        );
      case AppRoutes.storeWishlist:
        return MaterialPageRoute(
          builder: (_) => const WishlistScreen(),
          settings: settings,
        );
      case AppRoutes.storeCheckout:
        return MaterialPageRoute(
          builder: (_) => const CheckoutScreen(),
          settings: settings,
        );
      case AppRoutes.orderSuccess:
        final order = settings.arguments as StoreOrderEntity;
        return MaterialPageRoute(
          builder: (_) => OrderSuccessScreen(order: order),
          settings: settings,
        );
      case AppRoutes.myOrders:
        return MaterialPageRoute(
          builder: (_) => const MyOrdersScreen(),
          settings: settings,
        );
      case AppRoutes.orderDetail:
        final rawArg = settings.arguments;
        final String orderId;
        StoreOrderEntity? initialOrder;
        if (rawArg is StoreOrderEntity) {
          orderId = rawArg.id;
          initialOrder = rawArg;
        } else if (rawArg is Map) {
          orderId =
              (rawArg['orderId'] ?? rawArg['id'] ?? rawArg['order_id'])
                  ?.toString() ??
              '';
          if (rawArg['order'] is StoreOrderEntity) {
            initialOrder = rawArg['order'] as StoreOrderEntity;
          }
        } else {
          orderId = rawArg?.toString() ?? '';
        }
        return MaterialPageRoute(
          builder: (_) =>
              OrderDetailScreen(orderId: orderId, initialOrder: initialOrder),
          settings: settings,
        );
      case AppRoutes.leadershipHub:
        final map = settings.arguments is Map
            ? settings.arguments as Map
            : const {};
        return MaterialPageRoute(
          builder: (_) =>
              LeadershipHubScreen(campaignId: map['campaignId']?.toString()),
          settings: settings,
        );
      case AppRoutes.leadershipTracker:
        final map = settings.arguments is Map
            ? settings.arguments as Map
            : const {};
        return MaterialPageRoute(
          builder: (_) => LeadershipNominationTrackerScreen(
            nominationId: (map['nominationId'] ?? '').toString(),
          ),
          settings: settings,
        );
      case AppRoutes.leadershipNominationForm:
        final map = settings.arguments is Map
            ? settings.arguments as Map
            : const {};
        return MaterialPageRoute(
          builder: (_) => LeadershipNominationFormScreen(
            campaignId: map['campaignId']?.toString(),
          ),
          settings: settings,
        );
      case AppRoutes.leadershipForm2:
        final map = settings.arguments is Map
            ? settings.arguments as Map
            : const {};
        return MaterialPageRoute(
          builder: (_) => LeadershipForm2Screen(
            nominationId: (map['nominationId'] ?? '').toString(),
          ),
          settings: settings,
        );
      case AppRoutes.leadershipWinnerHistory:
        return MaterialPageRoute(
          builder: (_) => const LeadershipWinnerHistoryScreen(),
          settings: settings,
        );
      case AppRoutes.speedNetworkingLobby:
        final parsed = _parseSpeedNetworkingArgs(settings.arguments);
        if (parsed.hasTarget) {
          return MaterialPageRoute(
            builder: (_) => SpeedNetworkingLobbyScreen(
              eventId: parsed.eventId,
              initialEvent: parsed.initialEvent,
            ),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) =>
              SpeedNetworkingEventsScreen(initialFilter: parsed.initialFilter),
          settings: settings,
        );
      case AppRoutes.speedNetworkingEventDetails:
        final parsed = _parseSpeedNetworkingArgs(settings.arguments);
        return MaterialPageRoute(
          builder: (_) => SpeedNetworkingLobbyScreen(
            eventId: parsed.eventId,
            initialEvent: parsed.initialEvent,
          ),
          settings: settings,
        );
      case AppRoutes.speedNetworkingCall:
        final map = (settings.arguments is Map)
            ? settings.arguments as Map
            : const {};
        final eventId = map['eventId']?.toString() ?? '';
        final eventTitle = map['eventTitle']?.toString() ?? 'Speed Networking';
        return MaterialPageRoute(
          builder: (_) => SpeedNetworkingCallScreen(
            eventId: eventId,
            eventTitle: eventTitle,
          ),
          settings: settings,
        );
      case AppRoutes.speedNetworkingHistory:
        return MaterialPageRoute(
          builder: (_) => const SpeedNetworkingHistoryScreen(),
          settings: settings,
        );
      case AppRoutes.aiChatbot:
        final promptArg = settings.arguments is String
            ? settings.arguments as String
            : (settings.arguments is Map
                  ? (settings.arguments as Map)['prompt']?.toString()
                  : null);
        return MaterialPageRoute(
          builder: (_) => AiChatbotScreen(initialPrompt: promptArg),
          settings: settings,
        );
      default:
        // Do not route OAuth callbacks, API endpoints, or external URLs to HomeScreen
        final name = settings.name?.toLowerCase() ?? '';
        if (name.startsWith('http') ||
            name.startsWith('/api') ||
            name.contains('callback') ||
            name.contains('linkedin') ||
            name.contains('peersunity:')) {
          debugPrint(
            '[AppRouter] 🛑 Ignoring external URL / OAuth callback route: ${settings.name}',
          );
          return PageRouteBuilder(
            pageBuilder: (context, _, _) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                final navigator = Navigator.of(context);
                if (navigator.canPop()) {
                  navigator.pop();
                } else {
                  navigator.pushReplacementNamed(AppRoutes.splash);
                }
              });
              return const SizedBox.shrink();
            },
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
            settings: settings,
          );
        }

        debugPrint(
          '[AppRouter] ⚠️ Unknown route requested: "${settings.name}"',
        );
        bool isAuthenticated = false;
        try {
          if (Hive.isBoxOpen(AppCacheBoxes.authBox)) {
            final token = Hive.box(
              AppCacheBoxes.authBox,
            ).get(AppCacheKeys.authToken);
            isAuthenticated =
                token != null && token.toString().trim().isNotEmpty;
          }
        } catch (_) {}

        return MaterialPageRoute(
          builder: (_) =>
              isAuthenticated ? const HomeScreen() : const WelcomeScreen(),
          settings: settings,
        );
    }
  }

  static ({
    String? eventId,
    SpeedNetworkingEventEntity? initialEvent,
    String? initialFilter,
    bool hasTarget,
  })
  _parseSpeedNetworkingArgs(Object? arguments) {
    String? eventId;
    SpeedNetworkingEventEntity? initialEvent;
    String? initialFilter;
    if (arguments is SpeedNetworkingEventEntity) {
      initialEvent = arguments;
      eventId = arguments.id;
    } else if (arguments is String) {
      final raw = arguments.trim();
      if (raw == 'past' || raw == 'upcoming') {
        initialFilter = raw;
      } else if (raw.isNotEmpty) {
        eventId = raw;
      }
    } else if (arguments is Map) {
      final rawId = (arguments['eventId'] ?? arguments['id'])
          ?.toString()
          .trim();
      if (rawId != null && rawId.isNotEmpty) {
        eventId = rawId;
      }
      if (arguments['event'] is SpeedNetworkingEventEntity) {
        initialEvent = arguments['event'] as SpeedNetworkingEventEntity;
      }
      initialFilter =
          (arguments['filter'] ??
                  arguments['initialFilter'] ??
                  arguments['tab'])
              ?.toString()
              .trim();
    }
    final hasTarget =
        (eventId != null && eventId.isNotEmpty) || initialEvent != null;
    return (
      eventId: eventId,
      initialEvent: initialEvent,
      initialFilter: initialFilter,
      hasTarget: hasTarget,
    );
  }

  static Future<dynamic> toSpeedNetworkingLobby(
    BuildContext context, {
    String? eventId,
    SpeedNetworkingEventEntity? initialEvent,
  }) {
    return Navigator.pushNamed(
      context,
      AppRoutes.speedNetworkingLobby,
      arguments: eventId != null || initialEvent != null
          ? {'eventId': eventId, 'event': initialEvent}
          : null,
    );
  }

  static Future<dynamic> toSpeedNetworkingEventDetails(
    BuildContext context, {
    String? eventId,
    SpeedNetworkingEventEntity? initialEvent,
  }) {
    return Navigator.pushNamed(
      context,
      AppRoutes.speedNetworkingEventDetails,
      arguments: eventId != null || initialEvent != null
          ? {'eventId': eventId, 'event': initialEvent}
          : null,
    );
  }

  static Future<dynamic> toSpeedNetworkingHistory(BuildContext context) {
    return Navigator.pushNamed(context, AppRoutes.speedNetworkingHistory);
  }

  static Future<dynamic> toSpeedNetworkingCall(
    BuildContext context, {
    required String eventId,
    required String eventTitle,
  }) {
    return Navigator.pushNamed(
      context,
      AppRoutes.speedNetworkingCall,
      arguments: {'eventId': eventId, 'eventTitle': eventTitle},
    );
  }
}
