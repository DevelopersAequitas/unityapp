import 'app_environment.dart';

class ApiEndpoints {
  ApiEndpoints._();

  static String get baseUrl => AppEnvironment.baseUrl;
  static const String googleMapsApiKey =
      'AIzaSyA8U8rrNjyb8mESEltLkwXysxUXn6gVPQ4';

  // Auth
  static const String login = '/login';
  static const String register = '/auth/register';
  static const String logout = '/logout';
  static const String profile = '/profile';
  static const String pushTokens = '/push-tokens';
  static const String pushTokenRegistration = '/user/push-token';
  static const String circleCategories = '/circle-categories';
  static String subCategories(int id) => '/circle-categories/$id';
  static String joinRequestStatus(String id) =>
      '/circle-join-requests/$id/status';
  static const String businessCategoriesMain = '/business-categories/main';
  static String businessCategoriesChildren(dynamic parentId) =>
      '/business-categories/$parentId';

  // Notifications
  static const String notifications = '/notifications';
  static String markNotificationRead(String id) => '/notifications/$id/read';
  static const String markAllNotificationsRead = '/notifications/read-all';
  static const String clearNotifications = '/notifications/clear';
  static String clickNotification(String id) => '/notifications/$id/click';
  static const String notificationPreferences = '/notifications/preferences';

  // Follow
  static String followUser(String userId) => '/users/$userId/follow';
  static String unfollowUser(String userId) => '/users/$userId/unfollow';
  static String userFollowersCount(String userId) =>
      '/users/$userId/followers/count';
  static const String myFollowing = '/me/following';
  static const String myFollowers = '/me/followers';

  // Connections
  static const String connections = '/connections';
  static const String connectionRequests = '/connection-requests';

  // Meetings
  static const String meetings = '/meetings';
  static const String pendingMeetingsCount = '/meetings/pending-count';

  // Chats
  static const String chats = '/chats';
  static String chatMessages(String chatId) => '/chats/$chatId/messages';
  static String markChatRead(String chatId) => '/chats/$chatId/read';
  static String typingStart(String chatId) => '/chats/$chatId/typing/start';
  static String typingStop(String chatId) => '/chats/$chatId/typing/stop';

  // Members / Online Status
  static const String membersLimited = '/members/limited';
  static const String updateOnlineStatus = '/members/update-online-status';
  static const String connectionsOnlineStatus =
      '/members/my-connections-online-status';

  // Circles & Chapters
  static const String circles = '/circles';
  static const String myCircles = '/my-circles';
  static const String chapters = '/chapters';
  static const String myChapters = '/my-chapters';
  static const String joinedCircles = '/joined-circles';
  static const String myLeadershipCircles = '/circles/my-leadership-circles';

  // Impact
  static const String impactHistory = '/life-impact/history';
  static const String myImpacts = '/life-impact/my';
  static const String impactActions = '/life-impact/actions';
  static const String submitImpact = '/life-impact';
  static const String monthlyImpactScript = '/peer-monthly-impact-script';
  static const String lastMonthActivity = '/profile/last-month-activity';
  static const String recordProfileView = '/profile/view';
  static const String profileViewsHistory = '/profile/views';
 
  // Leaderboard
  static const String coinLeaderboard = '/leaderboards/coins';
  static const String coinHistory = '/coins/history';
  static const String impactLeaderboard = '/leaderboards/impacts';

  // Posts
  static const String postsFeed = '/posts/feed';
  static String post(String id) => '/posts/$id';
  static String postLike(String id) => '/posts/$id/like';
  static String postLikes(String id) => '/posts/$id/likes';
  static String postComments(String id) => '/posts/$id/comments';
  static const String profilePosts = '/profile/posts';
  static String userPosts(String userId) => '/users/$userId/posts';

  // Requirements
  static const String incompletedRequirements = '/requirements/incompleted';
  static const String myRequirements = '/activities/requirements?filter=my';
  static const String createRequirement = '/activities/requirements';
  static String requirementDetail(String id) => '/requirements/$id';
  static String requirementClose(String id) => '/requirements/$id/close';
  static String requirementComments(String id) => '/requirements/$id/comments';

  // Geo / Nearby
  static const String updateLocation = '/geo/update-location';
  static const String geoVisibility = '/geo/visibility';
  static const String nearbyPeers = '/geo/nearby-peers';
  static const String peersCount500km = '/geo/peers-count-500km';

  // Collaborations
  static const String industriesTree = '/industries/tree';
  static const String collaborationTypes = '/collaboration-types';
  static const String collaborations = '/collaborations';
  static const String collaborationHistory = '/collaborations/history';
  static String acceptCollaboration(String id) => '/collaborations/$id/accept';

  // Vyapaar Jagat Story
  static const String storySubmission = '/story-submission';
  static const String storyStatus = '/story/status';

  // Support endpoints
  static const String support = '/support';
  static const String adminSupportTickets = '/admin/support-tickets';

  // Feedback endpoints
  static const String feedback = '/feedback';
  static const String feedbackCategories = '/feedback/categories';

  // P2P Meetings
  static const String p2pMeetings = '/activities/p2p-meetings';
  static String p2pMeetingsWithFilter(String filter) =>
      '/activities/p2p-meetings?filter=$filter';

  // Testimonials
  static const String testimonials = '/activities/testimonials';
  static String testimonialsWithFilter(String filter) =>
      '/activities/testimonials?filter=$filter';
  static String userTestimonials(String userId) =>
      '/users/$userId/testimonials';

  // Referrals
  static const String referrals = '/activities/referrals';
  static String referralsWithFilter(String filter) =>
      '/activities/referrals?filter=$filter';
  static const String referralStatuses = '/activities/referrals/statuses';
  static String referralStatus(String referralId) =>
      '/activities/referrals/$referralId/status';
  static String referralStats(String userId) =>
      '/referrals/stats/$userId';

  // Events
  static const String events = '/events';
  static const String eventsAll = '/events/all';
  static const String eventPopups = '/events/popups';
  static const String allEventsWithLiveStatus = '/events/all-with-live-status';
  static String registerEvent(String occurrenceId) =>
      '/events/$occurrenceId/register';

  // Contact Posts
  static const String contactPosts = '/contact-posts';
  static const String contactsPermission = '/user/contacts/permission';

  // Timezone
  static const String updateTimezone = '/profile/timezone';

  // Mutual Connections
  static String mutualConnections(String userId) =>
      '/network/mutual-connections/$userId';

  // Ads
  static String get ads {
    if (AppEnvironment.product == Product.fampreneur) {
      if (AppEnvironment.flavor == Flavor.dev) {
        return 'https://dev.fempreneur.club/api/ads';
      }
      return 'https://unity.fempreneur.club/api/ads';
    }
    if (AppEnvironment.product == Product.greenpreneur) {
      if (AppEnvironment.flavor == Flavor.dev) {
        return 'https://dev.greenpreneur.in/api/ads';
      }
      return 'https://greenpreneur.in/api/ads';
    }
    if (AppEnvironment.flavor == Flavor.dev) {
      return 'https://dev.peersunity.com/api/ads';
    }
    return 'https://peersunity.com/api/ads';
  }

  // Membership & Subscription Payments (Razorpay)
  static const String membershipPlans = '/membership-plans';
  static const String createPaymentOrder = '/payments/create-order';
  static const String verifyPayment = '/payments/verify';
  static const String myInvoices = '/my/invoices';
  static String downloadInvoice(String invoiceId) =>
      '/my/invoices/$invoiceId/download';

  // Event Registrations & Event Razorpay Payments
  static String eventRazorpayCheckout(String registrationId) =>
      '/events/registrations/$registrationId/razorpay/checkout';
  static String eventRazorpayVerify(String registrationId) =>
      '/events/registrations/$registrationId/razorpay/verify';

  // Notification API Extensions
  static const String dailySummary = '/activities/daily-summary';
  static const String industryInsights = '/insights/industry';
  static const String rewardsStore = '/rewards/store/items';
  static const String newsletter = '/newsletter/latest';
  static const String activeImpactCycle = '/life-impact/cycles/active';
  static const String introVideos = '/intro-videos';

  // App Config & Maintenance
  static const String appConfig = '/app/config';
  static const String maintenance = '/app/maintenance';

  // Introduced Peers & Introducers
  static const String introducedPeers = '/profile/introduced-peers';
  static const String introducer = '/profile/introducer';
  static const String topIntroducers = '/members/top-introducers';
  static const String introductionRequests = '/introduction-requests';
  static String memberIntroducedPeers(String memberId) =>
      '/members/$memberId/introduced-peers';

  // Coin Milestones
  static String latestMilestone(String userId) =>
      '/users/$userId/milestone/latest';
  static String milestoneHistory(String userId) =>
      '/users/$userId/milestone/history';

  // Global Peer Certificate
  static const String myGlobalPeerCertificate = '/my/global-peer-certificate';
  static const String regenerateGlobalPeerCertificate =
      '/my/global-peer-certificate/regenerate';

  // Entrepreneur Certification
  static const String entrepreneurCertification = '/entrepreneur-certification';
  static const String entrepreneurCertificationQuestions =
      '/entrepreneur-certification/questions';

  // Leadership Certification
  static const String leadershipCertification = '/leadership-certification';
  static const String leadershipCertificationQuestions =
      '/leadership-certification/questions';

  // User Certifications (Unified endpoint)
  static String userCertifications(String userId) =>
      '/certifications/user/$userId';

  // Mentor & Speaker
  static const String becomeAMentor = '/become-a-mentor';
  static const String becomeASpeaker = '/become-a-speaker';
}
