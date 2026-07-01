import 'package:flutter/material.dart';
import 'package:unity/services/notification_navigation_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class DebugNotificationsScreen extends StatelessWidget {
  const DebugNotificationsScreen({super.key});

  static final List<Map<String, dynamic>> _mockNotifications = [
    {
      "id": 1,
      "title": "We Miss You!",
      "body": "Your peer network has been busy today. Tap to see what you missed.",
      "trigger_timing": "Once daily, 7–8 PM, if no app open detected",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/home",
        "notification_type": "re_engagement",
        "feature": "App-Wide"
      }
    },
    {
      "id": 2,
      "title": "Meet Your Next Big Connection",
      "body": "Dhruv Patel from Business could be a great connection. Say hello!",
      "trigger_timing": "Daily, morning slot (9–10 AM)",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/peer-discovery",
        "notification_type": "suggestion",
        "feature": "Peers"
      }
    },
    {
      "id": 3,
      "title": "This Circle Is Buzzing!",
      "body": "Design Thinkers added 12 new members this week. See what's trending.",
      "trigger_timing": "Daily, midday slot",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/circle-details",
        "circle_id": "9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d",
        "notification_type": "trending",
        "feature": "Circles"
      }
    },
    {
      "id": 4,
      "title": "Are You on Today's Leaderboard?",
      "body": "Check today's Top Performers list — you might be closer than you think!",
      "trigger_timing": "Once daily, evening slot",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/leaderboard",
        "notification_type": "engagement",
        "feature": "Leaderboard"
      }
    },
    {
      "id": 5,
      "title": "You've Got Coins Waiting!",
      "body": "You have 150 unused coins sitting in your wallet. Tap to explore rewards.",
      "trigger_timing": "Once daily if balance > 0 and unused for 3+ days",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/wallet",
        "notification_type": "reminder",
        "feature": "Coins"
      }
    },
    {
      "id": 6,
      "title": "Know Someone Who'd Love This?",
      "body": "Refer a peer today and earn bonus coins instantly!",
      "trigger_timing": "Once every 2 days if no referral sent in 7 days",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/referral",
        "notification_type": "marketing",
        "feature": "Referral Report"
      }
    },
    {
      "id": 7,
      "title": "Don't Miss What's Happening Near You",
      "body": "3 events are happening in your city this week. Tap to explore.",
      "trigger_timing": "Daily, morning slot",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/events",
        "notification_type": "alert",
        "feature": "Events Management"
      }
    },
    {
      "id": 8,
      "title": "Closed a Deal Lately?",
      "body": "Log your latest business win and let your network celebrate with you!",
      "trigger_timing": "Once every 3 days if no deal logged",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/log-deal",
        "notification_type": "prompt",
        "feature": "Business Deals"
      }
    },
    {
      "id": 9,
      "title": "Made a Great Connection? Say It!",
      "body": "Give a quick testimonial to a peer who impressed you this week.",
      "trigger_timing": "Once every 3 days",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/testimonials",
        "notification_type": "prompt",
        "feature": "Testimonials"
      }
    },
    {
      "id": 10,
      "title": "Your Story Could Inspire Someone Today",
      "body": "Share a Life Impact moment and motivate the community.",
      "trigger_timing": "Once weekly",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/life-impact",
        "notification_type": "engagement",
        "feature": "Life Impact"
      }
    },
    {
      "id": 11,
      "title": "Your Day on Peers Global",
      "body": "Here's a quick look at today's top activities, deals, and discussions in your circles.",
      "trigger_timing": "Once daily, end of day (8–9 PM)",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/daily-summary",
        "notification_type": "digest",
        "feature": "Activities Summary"
      }
    },
    {
      "id": 12,
      "title": "New Collaboration Opportunities Await",
      "body": "5 peers are looking to collaborate in your industry. Tap to explore.",
      "trigger_timing": "Daily, midday slot",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/collaboration",
        "notification_type": "suggestion",
        "feature": "Find & Build Collaboration"
      }
    },
    {
      "id": 13,
      "title": "Today's Industry Insight",
      "body": "A quick tip for Flutter Developer professionals: Cross-industry partnerships are the key source of 2026 innovation.. Tap to read more.",
      "trigger_timing": "Daily, morning slot",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/industry-insights",
        "notification_type": "info",
        "feature": "Industries"
      }
    },
    {
      "id": 14,
      "title": "Treat Yourself — Redeem Your Rewards!",
      "body": "Your coins can unlock exciting rewards today. Tap to browse the store.",
      "trigger_timing": "Once every 4 days if eligible balance exists",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/rewards-store",
        "notification_type": "reminder",
        "feature": "Wallet & Finance"
      }
    },
    {
      "id": 15,
      "title": "Remember This Moment?",
      "body": "Relive highlights from Q2 Leadership Summit. Tap to see the gallery.",
      "trigger_timing": "Once weekly, weekend slot",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/event-gallery",
        "notification_type": "engagement",
        "feature": "Event Gallery"
      }
    },
    {
      "id": 16,
      "title": "Ready to Lead?",
      "body": "Leadership applications are open. Step up and make your mark!",
      "trigger_timing": "Once weekly if user hasn't applied",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/leadership-application",
        "notification_type": "alert",
        "feature": "Leadership"
      }
    },
    {
      "id": 17,
      "title": "This Week in Peers Global",
      "body": "Top deals, new members, and circle highlights — all in this week's digest.",
      "trigger_timing": "Once weekly, Monday morning",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/newsletter",
        "notification_type": "digest",
        "feature": "Notifications & Email"
      }
    },
    {
      "id": 18,
      "title": "Keep Your Streak Alive!",
      "body": "You've been active 5 days in a row. Open the app to keep it going!",
      "trigger_timing": "Once daily if user has an active streak",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/home",
        "notification_type": "reminder",
        "feature": "App-Wide"
      }
    },
    {
      "id": 19,
      "title": "Meet This Month's Rising Leader",
      "body": "Dhruv Patel grew their circle by 40% this month. Get inspired!",
      "trigger_timing": "Once weekly",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/leader-profile",
        "leader_id": "a02ff85c-1b7d-4112-9c3f-4e0d7b3dcb72",
        "notification_type": "engagement",
        "feature": "Become A Leader"
      }
    },
    {
      "id": 20,
      "title": "Today's Top Pick for You",
      "body": "A handpicked offer from Advertiser. Tap to grab it.",
      "trigger_timing": "Once daily, afternoon slot",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/deals",
        "ad_url": "https://peersunity.com/insights/it-trends-2026",
        "notification_type": "marketing",
        "feature": "Ads"
      }
    },
    {
      "id": 21,
      "title": "Discover Something New Today",
      "body": "Explore the Technology category — new peers and opportunities await.",
      "trigger_timing": "Once every 2 days",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/categories",
        "notification_type": "suggestion",
        "feature": "Circle Categories"
      }
    },
    {
      "id": 22,
      "title": "Your Impact Cycle Is Underway!",
      "body": "You're 75% through this Impact Cycle. Keep contributing to climb higher.",
      "trigger_timing": "Once every 2 days during active cycle",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/impact-cycle",
        "notification_type": "reminder",
        "feature": "Impact Cycles"
      }
    },
    {
      "id": 23,
      "title": "We've Got So Much to Show You!",
      "body": "It's been a while! New peers, deals, and events are waiting for you.",
      "trigger_timing": "Once after 5+ days of inactivity",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/home",
        "notification_type": "re_engagement",
        "feature": "App-Wide"
      }
    },
    {
      "id": 24,
      "title": "Know a Great Peer to Recommend?",
      "body": "Help grow the community — recommend someone today and earn rewards.",
      "trigger_timing": "Once every 5 days",
      "data": {
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        "navigation_screen": "/recommendation",
        "notification_type": "prompt",
        "feature": "Recommend A Peer"
      }
    }
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text('Test Notification Routing', style: AppTypography.headingLarge),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _mockNotifications.length,
        itemBuilder: (context, index) {
          final item = _mockNotifications[index];
          final String title = item['title'];
          final String body = item['body'];
          final String timing = item['trigger_timing'];
          final Map<String, dynamic> data = item['data'];
          final String screen = data['navigation_screen'] ?? '';

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColor.borderLight),
            ),
            elevation: 0,
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              title: Text('#${item['id']}: $title', style: AppTypography.titleSmall),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(body, style: AppTypography.bodySmall),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Chip(
                        label: Text(screen, style: const TextStyle(fontSize: 10, color: Colors.white)),
                        backgroundColor: AppColor.primary,
                        padding: EdgeInsets.zero,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Timing: $timing',
                          style: AppTypography.captionSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              trailing: const Icon(Icons.play_arrow_rounded, color: AppColor.success, size: 32),
              onTap: () {
                // Simulate tapping this notification
                Navigator.pop(context); // Close debug menu to see effect
                NotificationNavigationService.instance.handleNotificationData(data);
              },
            ),
          );
        },
      ),
    );
  }
}
