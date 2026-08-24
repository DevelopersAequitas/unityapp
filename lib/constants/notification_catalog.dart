import 'package:flutter/material.dart';

enum NotificationChannel {
  email,
  inAppPush,
  inAppPlusPush,
  inAppPlusEmail,
  inApp,
  systemLog, push,
}

enum NotificationCategory {
  auth,
  membership,
  circle,
  chat,
  social,
  deals,
  coins,
  impact,
  certifications,
  events,
  support,
  system,
  engagement,
}

class NotificationCatalogItem {
  final int id;
  final String title;
  final String typeKey;
  final NotificationChannel channel;
  final NotificationCategory category;
  final String description;
  final String purpose;
  final String timing;
  final String defaultBody;
  final String? defaultScreen;
  final Map<String, dynamic> samplePayload;
  final IconData icon;
  final Color accentColor;

  const NotificationCatalogItem({
    required this.id,
    required this.title,
    required this.typeKey,
    required this.channel,
    required this.category,
    required this.description,
    required this.purpose,
    required this.timing,
    required this.defaultBody,
    this.defaultScreen,
    required this.samplePayload,
    required this.icon,
    required this.accentColor,
  });

  String get channelLabel {
    switch (channel) {
      case NotificationChannel.email:
        return 'Email';
      case NotificationChannel.inAppPush:
        return 'In-App Push';
      case NotificationChannel.inAppPlusPush:
        return 'In-App + Push';
      case NotificationChannel.inAppPlusEmail:
        return 'In-App + Email';
      case NotificationChannel.inApp:
        return 'In-App';
      case NotificationChannel.systemLog:
        return 'System Log';
      case NotificationChannel.push:
        return 'Push';
    }
  }
}

class NotificationCatalog {
  NotificationCatalog._();

  static const List<NotificationCatalogItem> allItems = [
    // #1: Welcome Peer Mail
    NotificationCatalogItem(
      id: 1,
      title: 'Welcome to Peers Global Unity!',
      typeKey: 'WelcomePeerMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.auth,
      description: 'Welcome Peer Mail',
      purpose: 'User completes initial signup and email confirmation.',
      timing: 'User completes initial signup and email confirmation.',
      defaultBody: 'Welcome aboard! We are thrilled to have you join our global network of peers and leaders.',
      defaultScreen: '/home',
      samplePayload: {
        'type': 'email',
        'mailable': 'WelcomePeerMail',
        'user_id': 'user_001',
        'screen': 'home',
      },
      icon: Icons.waving_hand_rounded,
      accentColor: Color(0xFF0EA5E9),
    ),

    // #2: Membership Welcome
    NotificationCatalogItem(
      id: 2,
      title: 'Membership Activated',
      typeKey: 'membership_welcome',
      channel: NotificationChannel.inAppPlusEmail,
      category: NotificationCategory.membership,
      description: 'Membership Welcome',
      purpose: "User's membership plan is officially activated by admin or payment gateway callback.",
      timing: "User's membership plan is officially activated by admin or payment gateway callback.",
      defaultBody: 'Your membership with Peers Global Unity has been activated successfully. Access all premium features now!',
      defaultScreen: 'membership_dashboard',
      samplePayload: {
        'type': 'membership_welcome',
        'user_id': 'user_001',
        'membership_id': 'mem_001',
        'screen': 'membership_dashboard',
      },
      icon: Icons.card_membership_rounded,
      accentColor: Color(0xFFEC4899),
    ),

    // #3: Login OTP Mail
    NotificationCatalogItem(
      id: 3,
      title: 'Your Login OTP Code',
      typeKey: 'LoginOtpMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.auth,
      description: 'Login OTP Mail',
      purpose: 'User requests 2FA or Passwordless Login via One-Time Password.',
      timing: 'User requests 2FA or Passwordless Login via One-Time Password.',
      defaultBody: 'Your One-Time Password (OTP) for login is 482910. This code is valid for 10 minutes.',
      defaultScreen: '/home',
      samplePayload: {
        'type': 'email',
        'mailable': 'LoginOtpMail',
        'otp_code': '482910',
        'expires_at': '10 mins',
      },
      icon: Icons.pin_outlined,
      accentColor: Color(0xFF3B82F6),
    ),

    // #4: Admin Login OTP Mail
    NotificationCatalogItem(
      id: 4,
      title: 'Admin Verification Code',
      typeKey: 'AdminLoginOtpMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.auth,
      description: 'Admin Login OTP Mail',
      purpose: 'Admin user attempts login to the platform administrative dashboard.',
      timing: 'Admin user attempts login to the platform administrative dashboard.',
      defaultBody: 'Your secure admin verification code is 918234. Do not share this code with anyone.',
      defaultScreen: '/home',
      samplePayload: {
        'type': 'email',
        'mailable': 'AdminLoginOtpMail',
        'admin_id': 'admin_001',
        'otp_code': '918234',
      },
      icon: Icons.admin_panel_settings_outlined,
      accentColor: Color(0xFFEF4444),
    ),

    // #5: Password Reset OTP Mail
    NotificationCatalogItem(
      id: 5,
      title: 'Reset Your Password - OTP',
      typeKey: 'PasswordResetOtpMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.auth,
      description: 'Password Reset OTP Mail',
      purpose: "User requests password reset via 'Forgot Password' link.",
      timing: "User requests password reset via 'Forgot Password' link.",
      defaultBody: 'Use the code 381920 to reset your account password. If you did not request this, please ignore.',
      defaultScreen: '/home',
      samplePayload: {
        'type': 'email',
        'mailable': 'PasswordResetOtpMail',
        'reset_otp': '381920',
        'user_email': 'peer@example.com',
      },
      icon: Icons.lock_reset_rounded,
      accentColor: Color(0xFFF59E0B),
    ),

    // #6: Registration Request Received
    NotificationCatalogItem(
      id: 6,
      title: 'Registration Request Received',
      typeKey: 'RegistrationRequestReceivedMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.auth,
      description: 'Registration Request Received',
      purpose: 'User submits membership registration application requiring admin review.',
      timing: 'User submits membership registration application requiring admin review.',
      defaultBody: 'We have received your registration request. Our team will review your application shortly.',
      defaultScreen: '/home',
      samplePayload: {
        'type': 'email',
        'mailable': 'RegistrationRequestReceivedMail',
        'applicant_id': 'app_001',
        'submitted_at': '2026-08-24T12:00:00Z',
      },
      icon: Icons.pending_actions_rounded,
      accentColor: Color(0xFF6366F1),
    ),

    // #7: Registration Approved
    NotificationCatalogItem(
      id: 7,
      title: 'Welcome to Peers! Registration Approved',
      typeKey: 'RegistrationApprovedMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.auth,
      description: 'Registration Approved',
      purpose: 'Admin approves pending registration request.',
      timing: 'Admin approves pending registration request.',
      defaultBody: 'Congratulations! Your registration request has been approved. You can now log into your account.',
      defaultScreen: '/home',
      samplePayload: {
        'type': 'email',
        'mailable': 'RegistrationApprovedMail',
        'user_id': 'user_001',
        'approved_by': 'admin_001',
      },
      icon: Icons.check_circle_outline_rounded,
      accentColor: Color(0xFF10B981),
    ),

    // #8: Registration Rejected
    NotificationCatalogItem(
      id: 8,
      title: 'Registration Request Status Update',
      typeKey: 'RegistrationRejectedMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.auth,
      description: 'Registration Rejected',
      purpose: 'Admin declines registration request.',
      timing: 'Admin declines registration request.',
      defaultBody: 'Your registration request could not be approved at this time.',
      defaultScreen: '/home',
      samplePayload: {
        'type': 'email',
        'mailable': 'RegistrationRejectedMail',
        'reason': 'Incomplete profile documentation.',
      },
      icon: Icons.cancel_outlined,
      accentColor: Color(0xFFEF4444),
    ),

    // #9: Circle Join Congratulations
    NotificationCatalogItem(
      id: 9,
      title: 'Congratulations! You have joined Circle',
      typeKey: 'CircleJoinCongratulationsMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.circle,
      description: 'Circle Join Congratulations',
      purpose: 'User is accepted into a specific Circle community.',
      timing: 'User is accepted into a specific Circle community.',
      defaultBody: 'Welcome! Start introducing yourself and connecting with circle peers today.',
      defaultScreen: 'circle_detail',
      samplePayload: {
        'type': 'email',
        'mailable': 'CircleJoinCongratulationsMail',
        'circle_id': 'circle_001',
        'circle_name': 'Tech Innovators',
        'screen': 'circle_detail',
      },
      icon: Icons.groups_outlined,
      accentColor: Color(0xFFF59E0B),
    ),

    // #10: Membership Purchase Congrats
    NotificationCatalogItem(
      id: 10,
      title: 'Congratulations on your Membership Purchase!',
      typeKey: 'MembershipPurchaseCongratulationsMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.membership,
      description: 'Membership Purchase Congrats',
      purpose: 'User completes payment for a paid tier membership plan.',
      timing: 'User completes payment for a paid tier membership plan.',
      defaultBody: 'Thank you for upgrading! Your purchase has been confirmed.',
      defaultScreen: 'profile',
      samplePayload: {
        'type': 'email',
        'mailable': 'MembershipPurchaseCongratulationsMail',
        'plan_name': 'Global Leader Tier',
        'amount': '4999',
        'invoice_id': 'INV-9921',
        'screen': 'profile',
      },
      icon: Icons.workspace_premium_outlined,
      accentColor: Color(0xFF10B981),
    ),

    // #11: Membership Expired Alert
    NotificationCatalogItem(
      id: 11,
      title: 'Membership Expired – Action Required',
      typeKey: 'membership_expired',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.membership,
      description: 'Membership Expired Alert',
      purpose: 'Automated cron job detects active membership end date has passed.',
      timing: 'Automated cron job detects active membership end date has passed.',
      defaultBody: 'Your membership with Peers Global Unity has expired. Please renew to restore access.',
      defaultScreen: 'renew_membership',
      samplePayload: {
        'type': 'membership_expired',
        'membership_ends_at': '2026-08-24',
        'screen': 'renew_membership',
      },
      icon: Icons.timer_off_outlined,
      accentColor: Color(0xFFEF4444),
    ),

    // #12: Membership Expiring Soon Alert
    NotificationCatalogItem(
      id: 12,
      title: 'Membership Expiring Soon',
      typeKey: 'membership_expiry',
      channel: NotificationChannel.inAppPlusEmail,
      category: NotificationCategory.membership,
      description: 'Membership Expiring Soon Alert',
      purpose: 'Cron job detects membership will expire in 7 or 14 days.',
      timing: 'Cron job detects membership will expire in 7 or 14 days.',
      defaultBody: 'Your membership will expire soon. Tap to renew now and retain your peer benefits.',
      defaultScreen: 'renew_membership',
      samplePayload: {
        'type': 'membership_expiry',
        'membership_ends_at': '2026-08-31',
        'days_remaining': 7,
        'screen': 'renew_membership',
      },
      icon: Icons.alarm_rounded,
      accentColor: Color(0xFFF59E0B),
    ),

    // #13: Upcoming Membership Expiry Renewal
    NotificationCatalogItem(
      id: 13,
      title: 'Upcoming Membership Expiry – Renewal Reminder',
      typeKey: 'upcoming_membership_expired',
      channel: NotificationChannel.email,
      category: NotificationCategory.membership,
      description: 'Upcoming Membership Expiry Renewal',
      purpose: 'Advance email reminder dispatched 30 days prior to membership expiry.',
      timing: 'Advance email reminder dispatched 30 days prior to membership expiry.',
      defaultBody: 'Your annual membership is approaching its expiry date. Renew early to avoid interruption.',
      defaultScreen: 'profile',
      samplePayload: {
        'type': 'email',
        'mailable': 'UpcomingMembershipExpiryReminderMail',
        'user_id': 'user_001',
        'expiry_date': '2026-09-24',
        'screen': 'profile',
      },
      icon: Icons.calendar_month_outlined,
      accentColor: Color(0xFF6366F1),
    ),

    // #14: Membership Expiry Email Log
    NotificationCatalogItem(
      id: 14,
      title: 'Membership Expiry Email Sent',
      typeKey: 'membership_expiry_email_sent',
      channel: NotificationChannel.systemLog,
      category: NotificationCategory.system,
      description: 'Membership Expiry Email Log',
      purpose: 'System audit record emitted whenever an expiry email is dispatched to a user.',
      timing: 'System audit record emitted whenever an expiry email is dispatched to a user.',
      defaultBody: 'Membership Expiry Email Sent to recipient.',
      defaultScreen: 'profile',
      samplePayload: {
        'type': 'membership_expiry_email_sent',
        'sent_email_address': 'peer@example.com',
        'sent_at': '2026-08-24T12:00:00Z',
      },
      icon: Icons.outgoing_mail,
      accentColor: Color(0xFF64748B),
    ),

    // #15: Membership Status Updated
    NotificationCatalogItem(
      id: 15,
      title: 'Membership Status Updated',
      typeKey: 'membership_status_changed',
      channel: NotificationChannel.inAppPlusEmail,
      category: NotificationCategory.membership,
      description: 'Membership Status Updated',
      purpose: 'Admin manually alters user membership status tier or trial period.',
      timing: 'Admin manually alters user membership status tier or trial period.',
      defaultBody: 'Your membership status changed. Tap to view your updated perks.',
      defaultScreen: 'profile',
      samplePayload: {
        'type': 'membership_status_changed',
        'previous_status': 'trial',
        'membership_status': 'active',
        'updated_by_admin': true,
        'screen': 'profile',
      },
      icon: Icons.manage_accounts_outlined,
      accentColor: Color(0xFF10B981),
    ),

    // #16: Membership Upgraded
    NotificationCatalogItem(
      id: 16,
      title: 'Membership Updated',
      typeKey: 'membership_upgraded',
      channel: NotificationChannel.inAppPlusEmail,
      category: NotificationCategory.membership,
      description: 'Membership Upgraded',
      purpose: 'User upgrades to a higher tier membership.',
      timing: 'User upgrades to a higher tier membership.',
      defaultBody: 'Your membership status has been updated to your new tier.',
      defaultScreen: 'profile',
      samplePayload: {
        'type': 'membership_upgraded',
        'membership_type': 'Platinum Leader',
        'screen': 'profile',
      },
      icon: Icons.upgrade_rounded,
      accentColor: Color(0xFF8B5CF6),
    ),

    // #17: Free Trial Expired Mail
    NotificationCatalogItem(
      id: 17,
      title: 'Your Free Trial Has Expired',
      typeKey: 'FreeTrialExpiredMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.membership,
      description: 'Free Trial Expired Mail',
      purpose: "User's free trial evaluation window reaches completion.",
      timing: "User's free trial evaluation window reaches completion.",
      defaultBody: 'Your free trial has ended. Upgrade to a paid plan today to continue connecting with global leaders.',
      defaultScreen: 'profile',
      samplePayload: {
        'type': 'email',
        'mailable': 'FreeTrialExpiredMail',
        'user_id': 'user_001',
        'trial_ended_at': '2026-08-24T12:00:00Z',
        'screen': 'profile',
      },
      icon: Icons.hourglass_bottom_rounded,
      accentColor: Color(0xFFF97316),
    ),

    // #18: Circle Membership Expiry Reminder
    NotificationCatalogItem(
      id: 18,
      title: 'Circle Membership Expiring Soon',
      typeKey: 'CircleMembershipExpiryNotification',
      channel: NotificationChannel.inAppPlusEmail,
      category: NotificationCategory.circle,
      description: 'Circle Membership Expiry Reminder',
      purpose: 'Reminder for circle-specific annual membership renewals.',
      timing: 'Reminder for circle-specific annual membership renewals.',
      defaultBody: 'Your membership in the circle will expire soon. Renew your circle access now.',
      defaultScreen: 'circle_detail',
      samplePayload: {
        'type': 'circle_expiry',
        'notification_type': 'CircleMembershipExpiryNotification',
        'circle_id': 'circle_001',
        'circle_name': 'MSME Leaders',
        'expiry_date': '2026-09-01',
        'screen': 'circle_detail',
      },
      icon: Icons.event_repeat_rounded,
      accentColor: Color(0xFFF59E0B),
    ),

    // #19: Activities Summary
    NotificationCatalogItem(
      id: 19,
      title: 'Your Day on Peers Global Unity',
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.engagement,
      description: 'Activities Summary',
      purpose: 'Daily scheduled engagement job.',
      timing: 'Daily scheduled engagement job (21,008 occurrences in DB dump).',
      defaultBody: "Here's a quick look at today's top activities, deals, and discussions in your network.",
      defaultScreen: 'dashboard',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Activities Summary',
        'activity': 'Daily summary digest',
        'screen': 'dashboard',
      },
      icon: Icons.dashboard_outlined,
      accentColor: Color(0xFF3B82F6),
    ),

    // #20: Leaderboard Alert
    NotificationCatalogItem(
      id: 20,
      title: "Are You on Today's Leaderboard?",
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.engagement,
      description: 'Leaderboard Alert',
      purpose: 'Daily leaderboard calculation job.',
      timing: 'Daily leaderboard calculation job (21,001 occurrences in DB dump).',
      defaultBody: "Check today's Top Performers list – you might be closer than you think!",
      defaultScreen: 'leaderboard',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Leaderboard',
        'activity': 'Daily leaderboard update',
        'screen': 'leaderboard',
      },
      icon: Icons.emoji_events_outlined,
      accentColor: Color(0xFFEAB308),
    ),

    // #21: Ads & Curated Offers
    NotificationCatalogItem(
      id: 21,
      title: "Today's Top Pick for You",
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.deals,
      description: 'Ads & Curated Offers',
      purpose: 'Daily deal curation system.',
      timing: 'Daily deal curation system (20,681 occurrences in DB dump).',
      defaultBody: 'A handpicked curated offer just for you. Tap to grab it.',
      defaultScreen: 'offers',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Ads',
        'activity': 'Daily curated offer highlight',
        'screen': 'offers',
      },
      icon: Icons.local_offer_outlined,
      accentColor: Color(0xFF10B981),
    ),

    // #22: Inactivity Nudge (Short-term)
    NotificationCatalogItem(
      id: 22,
      title: 'We Miss You!',
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.engagement,
      description: 'Inactivity Nudge (Short-term)',
      purpose: 'User inactive for 2-3 consecutive days.',
      timing: 'User inactive for 2-3 consecutive days (20,603 occurrences in DB dump).',
      defaultBody: 'Your peer network has been busy today. Tap to see what you missed.',
      defaultScreen: 'feed',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'App-Wide',
        'activity': 'Short inactivity nudge',
        'screen': 'feed',
      },
      icon: Icons.favorite_border_rounded,
      accentColor: Color(0xFFEC4899),
    ),

    // #23: Peers Recommendation
    NotificationCatalogItem(
      id: 23,
      title: 'Meet Your Next Big Connection',
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.social,
      description: 'Peers Recommendation',
      purpose: 'Matchmaking engine generates peer recommendations.',
      timing: 'Matchmaking engine generates peer recommendations (20,000 occurrences in DB dump).',
      defaultBody: 'New peer recommendations are waiting for you. Say hello today!',
      defaultScreen: 'peer_profile',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Peers',
        'activity': 'Peer discovery recommendation',
        'screen': 'peer_profile',
      },
      icon: Icons.person_search_outlined,
      accentColor: Color(0xFF06B6D4),
    ),

    // #24: Events Management Nudge
    NotificationCatalogItem(
      id: 24,
      title: "Don't Miss What's Happening Near You",
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.events,
      description: 'Events Management Nudge',
      purpose: 'Weekly local event scanner.',
      timing: 'Weekly local event scanner (20,000 occurrences in DB dump).',
      defaultBody: 'Upcoming events are happening in your city this week. Tap to explore.',
      defaultScreen: 'events_list',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Events Management',
        'activity': 'Local event highlights',
        'screen': 'events_list',
      },
      icon: Icons.event_available_outlined,
      accentColor: Color(0xFF8B5CF6),
    ),

    // #25: Industry Insights
    NotificationCatalogItem(
      id: 25,
      title: "Today's Industry Insight",
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.engagement,
      description: 'Industry Insights',
      purpose: 'Daily industry tip generator based on user profile.',
      timing: 'Daily industry tip generator based on user profile (20,000 occurrences in DB dump).',
      defaultBody: 'A quick industry insight and tip for your profession. Cross-industry partnerships are key.',
      defaultScreen: 'insights',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Industries',
        'activity': 'Industry specific tip',
        'screen': 'insights',
      },
      icon: Icons.lightbulb_outline_rounded,
      accentColor: Color(0xFF3B82F6),
    ),

    // #26: Circles Activity Buzz
    NotificationCatalogItem(
      id: 26,
      title: 'This Circle Is Buzzing!',
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.circle,
      description: 'Circles Activity Buzz',
      purpose: "High-activity detection in user's joined circles.",
      timing: "High-activity detection in user's joined circles (19,386 occurrences in DB dump).",
      defaultBody: "MSME ONE added new members and discussions this week. See what's trending.",
      defaultScreen: 'circle_detail',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Circles',
        'activity': 'Circle trending highlight',
        'screen': 'circle_detail',
      },
      icon: Icons.trending_up_rounded,
      accentColor: Color(0xFFF59E0B),
    ),

    // #27: Collaboration Match
    NotificationCatalogItem(
      id: 27,
      title: 'New Collaboration Opportunities Await',
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.deals,
      description: 'Collaboration Match',
      purpose: 'New collaboration request matches user skills.',
      timing: 'New collaboration request matches user skills (19,386 occurrences in DB dump).',
      defaultBody: 'Peers are looking to collaborate in your industry. Tap to explore.',
      defaultScreen: 'collaborations',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Find & Build Collaboration',
        'activity': 'Collaboration match alert',
        'screen': 'collaborations',
      },
      icon: Icons.handshake_outlined,
      accentColor: Color(0xFF10B981),
    ),

    // #28: Referral Report
    NotificationCatalogItem(
      id: 28,
      title: "Know Someone Who'd Love This?",
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.social,
      description: 'Referral Report',
      purpose: 'Periodic referral encouragement.',
      timing: 'Periodic referral encouragement (9,000 occurrences in DB dump).',
      defaultBody: 'Refer a peer today and earn bonus coins instantly!',
      defaultScreen: 'referral',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Referral Report',
        'activity': 'Referral program push',
        'screen': 'referral',
      },
      icon: Icons.campaign_outlined,
      accentColor: Color(0xFF8B5CF6),
    ),

    // #29: Circle Categories Discovery
    NotificationCatalogItem(
      id: 29,
      title: 'Discover Something New Today',
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.circle,
      description: 'Circle Categories Discovery',
      purpose: 'Periodic category spotlight.',
      timing: 'Periodic category spotlight (8,544 occurrences in DB dump).',
      defaultBody: 'Explore new circle categories – fresh peers and opportunities await.',
      defaultScreen: 'circle_categories',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Circle Categories',
        'activity': 'Category exploration prompt',
        'screen': 'circle_categories',
      },
      icon: Icons.category_outlined,
      accentColor: Color(0xFF06B6D4),
    ),

    // #30: Impact Cycles Progress
    NotificationCatalogItem(
      id: 30,
      title: 'Your Impact Cycle Is Underway!',
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.impact,
      description: 'Impact Cycles Progress',
      purpose: 'Periodic impact cycle tracker nudge.',
      timing: 'Periodic impact cycle tracker nudge (8,332 occurrences in DB dump).',
      defaultBody: "You're progressing through this Impact Cycle. Keep contributing to climb higher.",
      defaultScreen: 'impact_dashboard',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Impact Cycles',
        'activity': 'Cycle progress reminder',
        'screen': 'impact_dashboard',
      },
      icon: Icons.volunteer_activism_outlined,
      accentColor: Color(0xFF10B981),
    ),

    // #31: Business Deals Prompt
    NotificationCatalogItem(
      id: 31,
      title: 'Closed a Deal Lately?',
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.deals,
      description: 'Business Deals Prompt',
      purpose: 'Prompt to log recent business transactions.',
      timing: 'Prompt to log recent business transactions (6,395 occurrences in DB dump).',
      defaultBody: 'Log your latest business win and let your network celebrate with you!',
      defaultScreen: 'add_deal',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Business Deals',
        'activity': 'Log deal prompt',
        'screen': 'add_deal',
      },
      icon: Icons.add_chart_rounded,
      accentColor: Color(0xFF10B981),
    ),

    // #32: Testimonials Prompt
    NotificationCatalogItem(
      id: 32,
      title: 'Made a Great Connection? Say It!',
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.social,
      description: 'Testimonials Prompt',
      purpose: 'Prompt to leave peer testimonials.',
      timing: 'Prompt to leave peer testimonials (6,334 occurrences in DB dump).',
      defaultBody: 'Give a quick testimonial to a peer who impressed you this week.',
      defaultScreen: 'give_testimonial',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Testimonials',
        'activity': 'Testimonial prompt',
        'screen': 'give_testimonial',
      },
      icon: Icons.star_outline_rounded,
      accentColor: Color(0xFFEAB308),
    ),

    // #33: Unused Coins Reminder
    NotificationCatalogItem(
      id: 33,
      title: "You've Got Coins Waiting!",
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.coins,
      description: 'Unused Coins Reminder',
      purpose: 'Detected unspent reward coin balance > 1000.',
      timing: 'Detected unspent reward coin balance > 1000 (4,215 occurrences in DB dump).',
      defaultBody: 'You have unused coins sitting in your wallet. Tap to explore rewards.',
      defaultScreen: 'wallet',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Coins',
        'activity': 'Unused wallet balance nudge',
        'screen': 'wallet',
      },
      icon: Icons.monetization_on_outlined,
      accentColor: Color(0xFFF59E0B),
    ),

    // #34: Recommend a Peer Prompt
    NotificationCatalogItem(
      id: 34,
      title: 'Know a Great Peer to Recommend?',
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.social,
      description: 'Recommend a Peer Prompt',
      purpose: 'Community growth nudge.',
      timing: 'Community growth nudge (4,019 occurrences in DB dump).',
      defaultBody: 'Help grow the community – recommend someone today and earn rewards.',
      defaultScreen: 'recommend_peer',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Recommend A Peer',
        'activity': 'Peer recommendation prompt',
        'screen': 'recommend_peer',
      },
      icon: Icons.person_add_alt_1_outlined,
      accentColor: Color(0xFF06B6D4),
    ),

    // #35: Rising Leader Showcase
    NotificationCatalogItem(
      id: 35,
      title: "Meet This Month's Rising Leader",
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.engagement,
      description: 'Rising Leader Showcase',
      purpose: 'Monthly rising leader announcement.',
      timing: 'Monthly rising leader announcement (3,021 occurrences in DB dump).',
      defaultBody: 'A featured peer grew their circle significantly this month. Get inspired!',
      defaultScreen: 'leader_spotlight',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Become A Leader',
        'activity': 'Leader story showcase',
        'screen': 'leader_spotlight',
      },
      icon: Icons.stars_rounded,
      accentColor: Color(0xFFEAB308),
    ),

    // #36: Life Impact Story Prompt
    NotificationCatalogItem(
      id: 36,
      title: 'Your Story Could Inspire Someone Today',
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.impact,
      description: 'Life Impact Story Prompt',
      purpose: 'Prompt to share impact stories.',
      timing: 'Prompt to share impact stories (2,951 occurrences in DB dump).',
      defaultBody: 'Share a Life Impact moment and motivate the community.',
      defaultScreen: 'add_story',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Life Impact',
        'activity': 'Story sharing prompt',
        'screen': 'add_story',
      },
      icon: Icons.auto_stories_outlined,
      accentColor: Color(0xFF10B981),
    ),

    // #37: Leadership Application Nudge
    NotificationCatalogItem(
      id: 37,
      title: 'Ready to Lead?',
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.engagement,
      description: 'Leadership Application Nudge',
      purpose: 'Leadership applications window opens.',
      timing: 'Leadership applications window opens (2,885 occurrences in DB dump).',
      defaultBody: 'Leadership applications are open. Step up and make your mark!',
      defaultScreen: 'apply_leadership',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Leadership',
        'activity': 'Leadership application push',
        'screen': 'apply_leadership',
      },
      icon: Icons.military_tech_outlined,
      accentColor: Color(0xFF8B5CF6),
    ),

    // #38: Weekly Community Digest
    NotificationCatalogItem(
      id: 38,
      title: 'This Week in Peers Global Unity',
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.engagement,
      description: 'Weekly Community Digest',
      purpose: 'Weekly newsletter digest.',
      timing: 'Weekly newsletter digest (2,748 occurrences in DB dump).',
      defaultBody: "Top deals, new members, and circle highlights – all in this week's digest.",
      defaultScreen: 'digest',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Notifications & Email',
        'activity': 'Weekly digest teaser',
        'screen': 'digest',
      },
      icon: Icons.newspaper_rounded,
      accentColor: Color(0xFF3B82F6),
    ),

    // #39: Event Gallery Flashback
    NotificationCatalogItem(
      id: 39,
      title: 'Remember This Moment?',
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.events,
      description: 'Event Gallery Flashback',
      purpose: 'Past event photo throwback nudge.',
      timing: 'Past event photo throwback nudge (2,666 occurrences in DB dump).',
      defaultBody: 'Relive highlights from Peers Business Meetup. Tap to see the gallery.',
      defaultScreen: 'gallery',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Event Gallery',
        'activity': 'Gallery throwback',
        'screen': 'gallery',
      },
      icon: Icons.photo_library_outlined,
      accentColor: Color(0xFFEC4899),
    ),

    // #40: Rewards Redemption Nudge
    NotificationCatalogItem(
      id: 40,
      title: 'Treat Yourself – Redeem Your Rewards!',
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.coins,
      description: 'Rewards Redemption Nudge',
      purpose: 'Store rewards campaign.',
      timing: 'Store rewards campaign (1,118 occurrences in DB dump).',
      defaultBody: 'Your coins can unlock exciting rewards today. Tap to browse the store.',
      defaultScreen: 'store',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'Wallet & Finance',
        'activity': 'Reward store push',
        'screen': 'store',
      },
      icon: Icons.redeem_rounded,
      accentColor: Color(0xFFF59E0B),
    ),

    // #41: Long Inactivity Nudge
    NotificationCatalogItem(
      id: 41,
      title: "We've Got So Much to Show You!",
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.engagement,
      description: 'Long Inactivity Nudge',
      purpose: 'User inactive for >14 days.',
      timing: 'User inactive for >14 days (148 occurrences in DB dump).',
      defaultBody: "It's been a while! New peers, deals, and events are waiting for you.",
      defaultScreen: 'feed',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'App-Wide',
        'activity': 'Prolonged inactivity re-engagement',
        'screen': 'feed',
      },
      icon: Icons.explore_outlined,
      accentColor: Color(0xFF06B6D4),
    ),

    // #42: Streak Keeper Alert
    NotificationCatalogItem(
      id: 42,
      title: 'Keep Your Streak Alive!',
      typeKey: 'engagement_reminder',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.engagement,
      description: 'Streak Keeper Alert',
      purpose: 'User reaches 3+ consecutive active days.',
      timing: 'User reaches 3+ consecutive active days (26 occurrences in DB dump).',
      defaultBody: "You've been active 3 days in a row. Open the app to keep it going!",
      defaultScreen: 'streak',
      samplePayload: {
        'notification_type': 'engagement_reminder',
        'feature': 'App-Wide',
        'activity': 'Streak maintenance nudge',
        'screen': 'streak',
      },
      icon: Icons.local_fire_department_outlined,
      accentColor: Color(0xFFEF4444),
    ),

    // #43: Circle Chat Message
    NotificationCatalogItem(
      id: 43,
      title: 'New message in Circle',
      typeKey: 'circle_chat_message',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.chat,
      description: 'Circle Chat Message',
      purpose: 'A message is posted in a Circle chat room.',
      timing: 'A message is posted in a Circle chat room.',
      defaultBody: 'New message posted in your circle chat.',
      defaultScreen: 'circle_chat',
      samplePayload: {
        'type': 'circle_chat_message',
        'circle_id': 'circle_001',
        'circle_name': 'MSME ONE',
        'sender_id': 'user_002',
        'message_id': 'msg_001',
        'screen': 'circle_chat',
      },
      icon: Icons.forum_outlined,
      accentColor: Color(0xFF0EA5E9),
    ),

    // #44: Direct Chat Message
    NotificationCatalogItem(
      id: 44,
      title: 'New message',
      typeKey: 'chat_message',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.chat,
      description: 'Direct Chat Message',
      purpose: 'A peer sends a direct chat message.',
      timing: 'A peer sends a direct chat message.',
      defaultBody: 'You have received a direct message.',
      defaultScreen: 'direct_chat',
      samplePayload: {
        'type': 'chat_message',
        'sender_id': 'user_002',
        'message_id': 'msg_002',
        'screen': 'direct_chat',
      },
      icon: Icons.chat_bubble_outline_rounded,
      accentColor: Color(0xFF0EA5E9),
    ),

    // #45: Follow Requested Notification
    NotificationCatalogItem(
      id: 45,
      title: 'New Follower Request',
      typeKey: 'follow_requested',
      channel: NotificationChannel.inAppPlusPush,
      category: NotificationCategory.social,
      description: 'Follow Requested Notification',
      purpose: 'User A requests to follow User B.',
      timing: 'User A requests to follow User B.',
      defaultBody: 'A peer has requested to follow you on Peers.',
      defaultScreen: 'follower_requests',
      samplePayload: {
        'notification_type': 'follow_requested',
        'requester_id': 'user_003',
        'screen': 'follower_requests',
      },
      icon: Icons.person_add_rounded,
      accentColor: Color(0xFF06B6D4),
    ),

    // #46: Follow Accepted Notification
    NotificationCatalogItem(
      id: 46,
      title: 'Follow Request Accepted',
      typeKey: 'follow_accepted',
      channel: NotificationChannel.inAppPlusPush,
      category: NotificationCategory.social,
      description: 'Follow Accepted Notification',
      purpose: "User B accepts User A's follow request.",
      timing: "User B accepts User A's follow request.",
      defaultBody: 'Your follow request was accepted. You are now connected!',
      defaultScreen: 'peer_profile',
      samplePayload: {
        'notification_type': 'follow_accepted',
        'user_id': 'user_004',
        'screen': 'peer_profile',
      },
      icon: Icons.how_to_reg_outlined,
      accentColor: Color(0xFF10B981),
    ),

    // #47: Unfollowed Notification
    NotificationCatalogItem(
      id: 47,
      title: 'Profile Update',
      typeKey: 'unfollowed',
      channel: NotificationChannel.inApp,
      category: NotificationCategory.social,
      description: 'Unfollowed Notification',
      purpose: 'User unfollows a peer (internal record update).',
      timing: 'User unfollows a peer (internal record update).',
      defaultBody: 'A peer is no longer following your profile updates.',
      defaultScreen: 'peer_profile',
      samplePayload: {
        'type': 'unfollowed',
        'user_id': 'user_005',
        'screen': 'peer_profile',
      },
      icon: Icons.person_remove_outlined,
      accentColor: Color(0xFF64748B),
    ),

    // #48: Profile Viewed Notification
    NotificationCatalogItem(
      id: 48,
      title: 'Someone viewed your profile!',
      typeKey: 'profile_viewed',
      channel: NotificationChannel.inAppPlusPush,
      category: NotificationCategory.social,
      description: 'Profile Viewed Notification',
      purpose: "Peer views another user's detailed profile page.",
      timing: "Peer views another user's detailed profile page.",
      defaultBody: 'A peer viewed your profile. Tap to see who visited.',
      defaultScreen: 'profile_analytics',
      samplePayload: {
        'notification_type': 'profile_viewed',
        'viewer_id': 'user_006',
        'screen': 'profile_analytics',
      },
      icon: Icons.visibility_outlined,
      accentColor: Color(0xFF8B5CF6),
    ),

    // #49: Referral Joined Mail
    NotificationCatalogItem(
      id: 49,
      title: 'Your Referral Has Joined!',
      typeKey: 'ReferralJoinedMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.social,
      description: 'Referral Joined Mail',
      purpose: 'A referred user completes registration using referral code.',
      timing: 'A referred user completes registration using referral code.',
      defaultBody: 'Great news! A peer just joined Peers Global Unity using your referral link.',
      defaultScreen: 'referral',
      samplePayload: {
        'type': 'email',
        'mailable': 'ReferralJoinedMail',
        'referrer_id': 'user_001',
        'referred_user_id': 'user_007',
        'screen': 'referral',
      },
      icon: Icons.group_add_outlined,
      accentColor: Color(0xFF10B981),
    ),

    // #50: P2P Meeting Workflow
    NotificationCatalogItem(
      id: 50,
      title: 'P2P Meeting Status Update',
      typeKey: 'p2p_meeting_status',
      channel: NotificationChannel.inAppPlusEmail,
      category: NotificationCategory.social,
      description: 'P2P Meeting Workflow',
      purpose: 'P2P Meeting lifecycle events (Request Created, Accepted, Rejected, Cancelled, Rescheduled).',
      timing: 'P2P Meeting lifecycle events (Request Created, Accepted, Rejected, Cancelled, Rescheduled).',
      defaultBody: 'Your 1-on-1 meeting request status has been updated.',
      defaultScreen: 'meeting_detail',
      samplePayload: {
        'notification_type': 'p2p_meeting_accepted',
        'meeting_id': 'meet_001',
        'status': 'accepted',
        'screen': 'meeting_detail',
      },
      icon: Icons.videocam_outlined,
      accentColor: Color(0xFF6366F1),
    ),

    // #51: Circle Join Request Status
    NotificationCatalogItem(
      id: 51,
      title: 'Circle Join Request Status',
      typeKey: 'circle_join_request',
      channel: NotificationChannel.inAppPlusEmail,
      category: NotificationCategory.circle,
      description: 'Circle Join Request Status',
      purpose: 'Circle admin approves or declines join request.',
      timing: 'Circle admin approves or declines join request.',
      defaultBody: 'Your request to join the circle has been updated.',
      defaultScreen: 'circle_detail',
      samplePayload: {
        'notification_type': 'circle_join_request',
        'circle_id': 'circle_001',
        'status': 'approved',
        'screen': 'circle_detail',
      },
      icon: Icons.group_work_outlined,
      accentColor: Color(0xFFF59E0B),
    ),

    // #52: Collaboration Created Mail
    NotificationCatalogItem(
      id: 52,
      title: 'New Collaboration Opportunity Created',
      typeKey: 'CollaborationCreatedMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.deals,
      description: 'Collaboration Created Mail',
      purpose: 'Peer creates a new collaboration requirement.',
      timing: 'Peer creates a new collaboration requirement.',
      defaultBody: "A peer posted a new collaboration opportunity in your network.",
      defaultScreen: 'collaborations',
      samplePayload: {
        'type': 'email',
        'mailable': 'CollaborationCreatedMail',
        'collaboration_id': 'collab_001',
        'title': 'AI Mobile App Partnership',
        'screen': 'collaborations',
      },
      icon: Icons.post_add_rounded,
      accentColor: Color(0xFF10B981),
    ),

    // #53: Collaboration Completed Mail
    NotificationCatalogItem(
      id: 53,
      title: 'Collaboration Project Completed',
      typeKey: 'CollaborationCompletedMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.deals,
      description: 'Collaboration Completed Mail',
      purpose: 'Collaboration owner marks project as completed.',
      timing: 'Collaboration owner marks project as completed.',
      defaultBody: 'Congratulations! The collaboration project has been successfully completed.',
      defaultScreen: 'collaborations',
      samplePayload: {
        'type': 'email',
        'mailable': 'CollaborationCompletedMail',
        'collaboration_id': 'collab_001',
        'screen': 'collaborations',
      },
      icon: Icons.task_alt_rounded,
      accentColor: Color(0xFF10B981),
    ),

    // #54: Coin Claim Submitted Mail
    NotificationCatalogItem(
      id: 54,
      title: 'Coin Claim Received',
      typeKey: 'CoinClaimSubmittedMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.coins,
      description: 'Coin Claim Submitted Mail',
      purpose: 'User submits a claim to redeem coin rewards.',
      timing: 'User submits a claim to redeem coin rewards.',
      defaultBody: 'We have received your claim for coins. Our team is reviewing it.',
      defaultScreen: 'wallet',
      samplePayload: {
        'type': 'email',
        'mailable': 'CoinClaimSubmittedMail',
        'claim_id': 'claim_001',
        'coin_amount': '500',
        'screen': 'wallet',
      },
      icon: Icons.toll_outlined,
      accentColor: Color(0xFFF59E0B),
    ),

    // #55: Coin Claim Approved
    NotificationCatalogItem(
      id: 55,
      title: 'Coin Claim Approved!',
      typeKey: 'coin_claim_approved',
      channel: NotificationChannel.inAppPlusEmail,
      category: NotificationCategory.coins,
      description: 'Coin Claim Approved',
      purpose: "Admin approves user's coin claim reward.",
      timing: "Admin approves user's coin claim reward.",
      defaultBody: 'Your coin claim has been approved and credited to your wallet.',
      defaultScreen: 'wallet',
      samplePayload: {
        'notification_type': 'coin_claim_approved',
        'claim_id': 'claim_001',
        'coins': '500',
        'screen': 'wallet',
      },
      icon: Icons.price_check_rounded,
      accentColor: Color(0xFF10B981),
    ),

    // #56: Coin Claim Rejected Mail
    NotificationCatalogItem(
      id: 56,
      title: 'Coin Claim Status Update',
      typeKey: 'CoinClaimRejectedMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.coins,
      description: 'Coin Claim Rejected Mail',
      purpose: 'Admin declines coin reward claim.',
      timing: 'Admin declines coin reward claim.',
      defaultBody: 'Your coin claim could not be processed at this time.',
      defaultScreen: 'wallet',
      samplePayload: {
        'type': 'email',
        'mailable': 'CoinClaimRejectedMail',
        'claim_id': 'claim_001',
        'reason': 'Insufficient activity balance.',
        'screen': 'wallet',
      },
      icon: Icons.money_off_rounded,
      accentColor: Color(0xFFEF4444),
    ),

    // #57: Impact Submitted
    NotificationCatalogItem(
      id: 57,
      title: 'Impact Submitted Successfully',
      typeKey: 'impact_submitted',
      channel: NotificationChannel.inAppPlusEmail,
      category: NotificationCategory.impact,
      description: 'Impact Submitted',
      purpose: 'User submits a social/business Impact activity record.',
      timing: 'User submits a social/business Impact activity record.',
      defaultBody: 'Your Impact activity has been submitted and is currently under review.',
      defaultScreen: 'impact_detail',
      samplePayload: {
        'notification_type': 'impact_submitted',
        'impact_id': 'imp_001',
        'screen': 'impact_detail',
      },
      icon: Icons.volunteer_activism_rounded,
      accentColor: Color(0xFF10B981),
    ),

    // #58: Impact Approved
    NotificationCatalogItem(
      id: 58,
      title: 'Impact Approved!',
      typeKey: 'impact_approved',
      channel: NotificationChannel.inAppPlusEmail,
      category: NotificationCategory.impact,
      description: 'Impact Approved',
      purpose: 'Admin approves submitted Impact activity.',
      timing: 'Admin approves submitted Impact activity.',
      defaultBody: 'Your Impact submission has been approved! Impact points added.',
      defaultScreen: 'impact_detail',
      samplePayload: {
        'notification_type': 'impact_approved',
        'impact_id': 'imp_001',
        'screen': 'impact_detail',
      },
      icon: Icons.verified_rounded,
      accentColor: Color(0xFF10B981),
    ),

    // #59: Story Submitted Mail
    NotificationCatalogItem(
      id: 59,
      title: 'Story Submitted for Review',
      typeKey: 'StorySubmittedMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.impact,
      description: 'Story Submitted Mail',
      purpose: 'User submits a Life Impact story for publication.',
      timing: 'User submits a Life Impact story for publication.',
      defaultBody: "Thank you for submitting your story. It is undergoing editorial review.",
      defaultScreen: 'impact_detail',
      samplePayload: {
        'type': 'email',
        'mailable': 'StorySubmittedMail',
        'story_id': 'story_001',
        'title': 'Empowering 100 Founders',
        'screen': 'impact_detail',
      },
      icon: Icons.menu_book_rounded,
      accentColor: Color(0xFF3B82F6),
    ),

    // #60: Story Approved Mail
    NotificationCatalogItem(
      id: 60,
      title: 'Your Story Has Been Published!',
      typeKey: 'StoryApprovedMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.impact,
      description: 'Story Approved Mail',
      purpose: 'Admin approves story submission.',
      timing: 'Admin approves story submission.',
      defaultBody: 'Congratulations! Your story is now live on the community feed.',
      defaultScreen: 'feed',
      samplePayload: {
        'type': 'email',
        'mailable': 'StoryApprovedMail',
        'story_id': 'story_001',
        'title': 'Empowering 100 Founders',
        'screen': 'feed',
      },
      icon: Icons.auto_awesome_rounded,
      accentColor: Color(0xFF10B981),
    ),

    // #61: Story Rejected Mail
    NotificationCatalogItem(
      id: 61,
      title: 'Story Review Update',
      typeKey: 'StoryRejectedMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.impact,
      description: 'Story Rejected Mail',
      purpose: 'Admin declines story submission.',
      timing: 'Admin declines story submission.',
      defaultBody: 'Your story submission requires revision before publication.',
      defaultScreen: 'impact_detail',
      samplePayload: {
        'type': 'email',
        'mailable': 'StoryRejectedMail',
        'story_id': 'story_001',
        'feedback': 'Please add more details about community outcome.',
        'screen': 'impact_detail',
      },
      icon: Icons.edit_note_rounded,
      accentColor: Color(0xFFEF4444),
    ),

    // #62: Certification Approved Mail
    NotificationCatalogItem(
      id: 62,
      title: 'Certification Approved',
      typeKey: 'CertificationApprovedMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.certifications,
      description: 'Certification Approved Mail',
      purpose: 'Admin verifies user professional certification badge.',
      timing: 'Admin verifies user professional certification badge.',
      defaultBody: 'Your professional certification has been verified and added to your profile badge.',
      defaultScreen: 'certificate',
      samplePayload: {
        'type': 'email',
        'mailable': 'CertificationApprovedMail',
        'cert_id': 'cert_001',
        'cert_name': 'Global Certified Entrepreneur',
        'screen': 'certificate',
      },
      icon: Icons.workspace_premium_rounded,
      accentColor: Color(0xFF8B5CF6),
    ),

    // #63: Admin Broadcast Campaign
    NotificationCatalogItem(
      id: 63,
      title: 'Peers Community Announcement',
      typeKey: 'admin_campaign',
      channel: NotificationChannel.inAppPlusEmail,
      category: NotificationCategory.system,
      description: 'Admin Broadcast Campaign',
      purpose: 'Admin triggers custom campaign email/push broadcast.',
      timing: 'Admin triggers custom campaign email/push broadcast.',
      defaultBody: 'A new platform broadcast announcement has been posted.',
      defaultScreen: 'home',
      samplePayload: {
        'notification_type': 'admin_campaign',
        'campaign_id': 'camp_001',
        'title': 'Grand Annual Meetup 2026',
        'body': 'Registration is now open for our annual leadership summit.',
        'screen': 'events_list',
      },
      icon: Icons.broadcast_on_personal_rounded,
      accentColor: Color(0xFFEC4899),
    ),

    // #64: Support Ticket Submitted Mail
    NotificationCatalogItem(
      id: 64,
      title: 'Support Ticket Received',
      typeKey: 'SupportTicketSubmittedMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.support,
      description: 'Support Ticket Submitted Mail',
      purpose: 'User submits help desk support ticket.',
      timing: 'User submits help desk support ticket.',
      defaultBody: 'We have received your support ticket. An agent will respond shortly.',
      defaultScreen: 'home',
      samplePayload: {
        'type': 'email',
        'mailable': 'SupportTicketSubmittedMail',
        'ticket_id': 'TICK-4819',
        'subject': 'Inquiry regarding Coin Redemption',
      },
      icon: Icons.support_agent_rounded,
      accentColor: Color(0xFF6366F1),
    ),

    // #65: Support Ticket Response Mail
    NotificationCatalogItem(
      id: 65,
      title: 'New Reply on Support Ticket',
      typeKey: 'SupportTicketResponseMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.support,
      description: 'Support Ticket Response Mail',
      purpose: 'Support agent replies to user ticket.',
      timing: 'Support agent replies to user ticket.',
      defaultBody: 'A support agent has replied to your ticket.',
      defaultScreen: 'home',
      samplePayload: {
        'type': 'email',
        'mailable': 'SupportTicketResponseMail',
        'ticket_id': 'TICK-4819',
        'agent_name': 'Priya S.',
      },
      icon: Icons.mark_chat_read_rounded,
      accentColor: Color(0xFF0EA5E9),
    ),

    // #66: Support Ticket Resolved Mail
    NotificationCatalogItem(
      id: 66,
      title: 'Support Ticket Resolved',
      typeKey: 'SupportTicketResolvedMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.support,
      description: 'Support Ticket Resolved Mail',
      purpose: 'Support ticket is marked as resolved/closed.',
      timing: 'Support ticket is marked as resolved/closed.',
      defaultBody: 'Your support ticket has been resolved. Let us know if you need further help.',
      defaultScreen: 'home',
      samplePayload: {
        'type': 'email',
        'mailable': 'SupportTicketResolvedMail',
        'ticket_id': 'TICK-4819',
        'status': 'resolved',
      },
      icon: Icons.check_box_rounded,
      accentColor: Color(0xFF10B981),
    ),

    // #67: Event Visitor QR Pass Mail
    NotificationCatalogItem(
      id: 67,
      title: 'Your Event Pass & QR Code',
      typeKey: 'EventVisitorQrMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.events,
      description: 'Event Visitor QR Pass Mail',
      purpose: 'User registers for an offline event and receives entry QR pass.',
      timing: 'User registers for an offline event and receives entry QR pass.',
      defaultBody: 'Attached is your digital entry pass and QR code for the event.',
      defaultScreen: 'event_pass',
      samplePayload: {
        'type': 'email',
        'mailable': 'EventVisitorQrMail',
        'event_id': 'evt_001',
        'qr_code_url': 'https://peersunity.com/qr/evt_001',
        'screen': 'event_pass',
      },
      icon: Icons.qr_code_2_rounded,
      accentColor: Color(0xFF8B5CF6),
    ),

    // #68: Website Form Confirmation Mail
    NotificationCatalogItem(
      id: 68,
      title: 'Thank You for Contacting Us',
      typeKey: 'WebsiteFormConfirmationMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.support,
      description: 'Website Form Confirmation Mail',
      purpose: 'Visitor submits contact form on public web portal.',
      timing: 'Visitor submits contact form on public web portal.',
      defaultBody: 'Thank you for reaching out to Peers Global Unity. We will reply within 24 hours.',
      defaultScreen: 'home',
      samplePayload: {
        'type': 'email',
        'mailable': 'WebsiteFormConfirmationMail',
        'form_id': 'form_001',
        'visitor_email': 'visitor@example.com',
      },
      icon: Icons.mark_email_read_rounded,
      accentColor: Color(0xFF3B82F6),
    ),

    // #69: Account Deletion Request Mail
    NotificationCatalogItem(
      id: 69,
      title: 'Account Deletion Request Received',
      typeKey: 'AccountDeletionRequestedMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.auth,
      description: 'Account Deletion Request Mail',
      purpose: 'User requests permanent account deletion.',
      timing: 'User requests permanent account deletion.',
      defaultBody: 'We received a request to delete your account. It will be scheduled accordingly.',
      defaultScreen: 'profile',
      samplePayload: {
        'type': 'email',
        'mailable': 'AccountDeletionRequestedMail',
        'user_id': 'user_001',
        'deletion_date': '2026-09-24',
        'screen': 'profile',
      },
      icon: Icons.no_accounts_rounded,
      accentColor: Color(0xFFEF4444),
    ),

    // #70: Account Deleted Notice Mail
    NotificationCatalogItem(
      id: 70,
      title: 'Account Successfully Deleted',
      typeKey: 'AccountDeletedMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.auth,
      description: 'Account Deleted Notice Mail',
      purpose: 'Account deletion process completes permanently.',
      timing: 'Account deletion process completes permanently.',
      defaultBody: 'Your account and associated personal data have been permanently removed.',
      defaultScreen: 'home',
      samplePayload: {
        'type': 'email',
        'mailable': 'AccountDeletedMail',
        'user_id': 'user_001',
        'deleted_at': '2026-08-24T12:00:00Z',
      },
      icon: Icons.delete_forever_rounded,
      accentColor: Color(0xFF64748B),
    ),

    // #71: Activity Actor Alert Mail
    NotificationCatalogItem(
      id: 71,
      title: 'Activity Update Confirmation',
      typeKey: 'ActivityActorMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.system,
      description: 'Activity Actor Alert Mail',
      purpose: 'System notification dispatched to the primary actor of an activity log event.',
      timing: 'System notification dispatched to the primary actor of an activity log event.',
      defaultBody: 'Your action was logged successfully on the platform.',
      defaultScreen: 'home',
      samplePayload: {
        'type': 'email',
        'mailable': 'ActivityActorMail',
        'action_id': 'act_001',
      },
      icon: Icons.task_rounded,
      accentColor: Color(0xFF0EA5E9),
    ),

    // #72: Activity Admin Alert Mail
    NotificationCatalogItem(
      id: 72,
      title: 'Admin Security Alert',
      typeKey: 'ActivityAdminMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.system,
      description: 'Activity Admin Alert Mail',
      purpose: 'System audit notification sent to platform security administrators.',
      timing: 'System audit notification sent to platform security administrators.',
      defaultBody: 'System security audit event recorded.',
      defaultScreen: 'home',
      samplePayload: {
        'type': 'email',
        'mailable': 'ActivityAdminMail',
        'alert_level': 'info',
        'event_type': 'role_permission_modified',
      },
      icon: Icons.security_rounded,
      accentColor: Color(0xFFEF4444),
    ),

    // #73: Activity Other User Mail
    NotificationCatalogItem(
      id: 73,
      title: 'Peer Activity Alert',
      typeKey: 'ActivityOtherUserMail',
      channel: NotificationChannel.email,
      category: NotificationCategory.system,
      description: 'Activity Other User Mail',
      purpose: 'System notification sent to secondary affected peer.',
      timing: 'System notification sent to secondary affected peer.',
      defaultBody: 'A peer performed an action related to your account.',
      defaultScreen: 'peer_profile',
      samplePayload: {
        'type': 'email',
        'mailable': 'ActivityOtherUserMail',
        'actor_id': 'user_008',
        'action_name': 'Endorsed Skill',
        'screen': 'peer_profile',
      },
      icon: Icons.notifications_active_rounded,
      accentColor: Color(0xFFF59E0B),
    ),

    // #74: App / System Update
    NotificationCatalogItem(
      id: 74,
      title: 'New App Version Available',
      typeKey: 'app_update',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.system,
      description: 'App / System Update',
      purpose: 'New app build release or system scheduled maintenance alert.',
      timing: 'New app build release or system scheduled maintenance alert.',
      defaultBody: 'A new version of Peers Global Unity is available! Update now for new features.',
      defaultScreen: 'app_store',
      samplePayload: {
        'notification_type': 'app_update',
        'version': '2.1.0',
        'force_update': false,
        'screen': 'app_store',
      },
      icon: Icons.system_update_rounded,
      accentColor: Color(0xFF0EA5E9),
    ),

    // #75: Brand Partner Joined Notification
    NotificationCatalogItem(
      id: 75,
      title: 'New Brand Partner Joined',
      typeKey: 'partner_joined',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.deals,
      description: 'Brand Partner Joined Notification',
      purpose: 'New corporate brand partner joins platform network.',
      timing: 'New corporate brand partner joins platform network.',
      defaultBody: 'Welcome a new Brand Partner to our network! Explore exclusive partner perks now.',
      defaultScreen: 'partner_detail',
      samplePayload: {
        'notification_type': 'partner_joined',
        'partner_id': 'bp_001',
        'screen': 'partner_detail',
      },
      icon: Icons.storefront_rounded,
      accentColor: Color(0xFF14B8A6),
    ),

    // #76: Brand Offer Added Notification
    NotificationCatalogItem(
      id: 76,
      title: 'New Partner Offer Available',
      typeKey: 'offer_added',
      channel: NotificationChannel.inAppPush,
      category: NotificationCategory.deals,
      description: 'Brand Offer Added Notification',
      purpose: 'Brand partner publishes a new deal or coupon.',
      timing: 'Brand partner publishes a new deal or coupon.',
      defaultBody: 'A new partner offer is available. Tap to claim exclusive savings!',
      defaultScreen: 'offer_detail',
      samplePayload: {
        'notification_type': 'offer_added',
        'offer_id': 'off_001',
        'screen': 'offer_detail',
      },
      icon: Icons.discount_rounded,
      accentColor: Color(0xFFF97316),
    ),
  ];

  /// Find item by Catalog ID (1 to 76)
  static NotificationCatalogItem? getById(int id) {
    try {
      return allItems.firstWhere((item) => item.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Match metadata by payload keys (type, notification_type, mailable, feature, action)
  static NotificationCatalogItem? findMatch(Map<String, dynamic> payload) {
    final type = (payload['type'] ?? '').toString().toLowerCase();
    final notifType = (payload['notification_type'] ?? '').toString().toLowerCase();
    final mailable = (payload['mailable'] ?? '').toString().toLowerCase();
    final feature = (payload['feature'] ?? '').toString().toLowerCase();
    final action = (payload['action'] ?? '').toString().toLowerCase();
    final notifiableType = (payload['notifiable_type'] ?? '').toString().toLowerCase();

    for (final item in allItems) {
      final itemKey = item.typeKey.toLowerCase();
      // Match by exact mailable
      if (mailable.isNotEmpty && itemKey == mailable) return item;
      // Match by exact typeKey
      if (type.isNotEmpty && itemKey == type) return item;
      if (notifType.isNotEmpty && itemKey == notifType) return item;
      // Match engagement reminders by feature
      if ((notifType == 'engagement_reminder' || type == 'engagement_reminder') &&
          item.typeKey == 'engagement_reminder') {
        final itemFeature = (item.samplePayload['feature'] ?? '').toString().toLowerCase();
        if (itemFeature.isNotEmpty && (feature.contains(itemFeature) || itemFeature.contains(feature))) {
          return item;
        }
      }
    }

    // Secondary partial matching
    for (final item in allItems) {
      final itemKey = item.typeKey.toLowerCase();
      if (itemKey.isNotEmpty &&
          (type.contains(itemKey) ||
              notifType.contains(itemKey) ||
              notifiableType.contains(itemKey) ||
              action.contains(itemKey))) {
        return item;
      }
    }

    return null;
  }
}
