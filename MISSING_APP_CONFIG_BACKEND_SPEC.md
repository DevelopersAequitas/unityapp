# 🚀 Backend /app-config Missing Keys & Enhancement Specification

This document lists all **feature keys, label keys, icon groups, and dashboard widget toggles** that have been implemented in the Flutter mobile application but are **currently missing** in the `/app-config` backend API response.

Providing these keys in the backend Admin Control Panel (`/app-config`) will allow full dynamic control over feature visibility, labels, icons, and menus without needing new app releases.

---

## 1. 🔑 Missing Feature Toggles (`data.features`)

Add the following boolean keys to the `"features"` object:

```json
{
  "features": {
    /* === EXISTING KEYS (ALREADY PRESENT) === */
    "community_feed": true,
    "peers": true,
    "circles": true,
    "highlights": true,
    "impact_score": false,
    "events": false,
    "referrals": false,
    "business_deals": false,
    "p2p_meetings": false,
    "testimonials": false,
    "requirements": false,
    "collaborations": false,
    "collaboration_ask": false,
    "visitor_registration": false,
    "add_impact": false,
    "claim_coins": false,
    "coins_wallet": false,
    "leaderboard": false,
    "chat_messaging": false,
    "badges": false,
    "gratitude_score": false,
    "circulars": false,
    "gallery": false,
    "videos": false,
    "meeting_schedule": false,
    "invoices": false,
    "blocked_users": false,
    "welcome_creative": false,
    "feedback": false,
    "qr_scan": false,
    "leadership_form": false,
    "recommend_peer": false,
    "geo_nearby": false,
    "become_mentor": false,
    "become_speaker": false,
    "partner_with_us": false,
    "sme_story": false,
    "leadership_certificate": false,
    "entrepreneur_certificate": false,

    /* === ⚠️ NEW MISSING KEYS TO ADD === */
    "invite_friends": false,
    "last_month_activity": false,
    "introduced_peers": false,
    "birthday_anniversary": false,
    "business_profile": false,
    "collab_preferences": false,
    "all_activities": false,
    "user_posts": false,
    "subscriptions": false,
    "menu": true,
    "help_support": true,
    "rate_app": true,
    "share_app": true,
    "settings": true,
    "logout": true,
    "share_profile": true,
    "qr_code_modal": true,
    "intro_videos": false,
    "bookmarks": false,
    "circle_directory": false,
    "district_directory": false,
    "notifications": true,
    "coins_badge": false,
    "brand_partners": false,
    "match_suggestions": false,
    "ads": false,
    "connections": true,
    "matches": false,
    "requests": true,
    "peers_search": true,
    "tutorials": false
  }
}
```

### Feature Key Breakdown:
| Feature Key | Location / Screen | Action when `false` |
| :--- | :--- | :--- |
| `invite_friends` | Highlights Grid | Hides "Invite Friends" card |
| `last_month_activity` | Highlights Grid & Profile Menu | Hides "Last Month Activity" card/tile |
| `introduced_peers` | Highlights Grid & Plus Menu | Hides "Top Community Builders" item |
| `birthday_anniversary` | Plus Menu (`ActivitiesBottomSheet`) | Hides "Birthday & Anniversary" item |
| `business_profile` | User Profile & Edit Profile Hub | Hides Company/Business details on profile & hides Business Info tab in Edit Profile |
| `collab_preferences` | User Profile | Hides Mentor, Cross-city, Speaker badges |
| `all_activities` | User Profile Header | Hides Activities Summary icon in AppBar |
| `user_posts` | User Profile & Member Profile | Hides timeline posts section & empty state |
| `subscriptions` | Entire App | When `false`, disables paywall blocks completely (all features become free/unlocked) |
| `menu` | User Profile Header | Hides 3-lines Menu button from Profile AppBar |
| `help_support` | Drawer & Menu Screen | Hides "Help & Support" item |
| `rate_app` | Drawer & Menu Screen | Hides "Rate App" item |
| `share_app` | Drawer & Menu Screen | Hides "Share App" item |
| `settings` | Drawer & Menu Screen | Hides "Settings" item |
| `logout` | Drawer & Menu Screen | Hides "Logout" item |
| `share_profile` | Profile Header & Member Popup | Hides "Share Profile" button & option |
| `qr_code_modal` | Profile Header | Hides Digital Business Card QR icon |
| `intro_videos` | Home Feed & Profile Header | Hides Video Pitch carousel/button |
| `bookmarks` | Home Feed & Profile Header | Hides Bookmarked Peers carousel/button |
| `circle_directory` | Home Feed | Hides Circle Directory preview section |
| `district_directory` | Home Feed | Hides District Directory preview section |
| `notifications` | Home AppBar | Hides Notification bell icon |
| `coins_badge` | Home AppBar | Hides Coins balance chip |
| `brand_partners` | Home Feed | Hides Brand Partners sponsor carousel |
| `match_suggestions` | Home Feed (in-between posts) | Disables Peer Match suggestion inserts |
| `ads` | Home Feed (in-between posts) | Disables Sponsored Ads cards |
| `connections` | My Peers Top Stats Card | Hides "Connections" stat card |
| `matches` | My Peers Top Stats Card | Hides "Matches" stat card |
| `requests` | My Peers Top Stats Card | Hides "Requests" stat card |
| `peers_search` | My Peers AppBar | Hides Search bar in Network screen |
| `tutorials` | Menu Screen | Hides "Tutorials" tile |

---

## 2. 🏷️ Missing Translation Labels (`data.labels`)

Add the following dynamic string labels to `"labels"`:

```json
{
  "labels": {
    /* === ⚠️ NEW MISSING LABELS TO ADD === */
    "actions_section_title": "CORE COLLABORATION ACTIONS",
    "impact_section_title": "IMPACT DASHBOARD",
    "follow_us_on": "Follow Us On",
    "menu": "Menu",
    "profile": "Profile",
    "connections": "Connections",
    "near_me": "Near Me",
    "matches": "Matches",
    "requests": "Requests",
    "posts": "Posts",
    "help_support": "Help & Support",
    "invite_friends": "Invite Friends",
    "top_community_builders": "Top Community Builders",
    "last_month_activity": "Last Month Activity",
    "birthday_anniversary": "Birthday & Anniversary",
    "share_profile": "Share Profile",
    "schedule_meeting": "Schedule Meeting",
    "propose_collaboration": "Propose Collaboration",
    "connect_to_collaborate": "Connect to Collaborate",
    "withdraw_request": "Withdraw Request",
    "remove_connection": "Remove Connection",
    "report_profile": "Report Profile",
    "block_user": "Block User",
    "business_info": "Business Info",
    "my_preferences": "My Preferences"
  }
}
```

---

## 3. 🖼️ Missing Icons in `data.icons`

The following items should be added to their respective groups inside `"icons"`:

### A. Under `"highlights_grid"`:
```json
[
  {
    "icon_key": "highlights_invite_friends",
    "icon_name": "Invite Friends",
    "icon_group": "highlights_grid",
    "source_type": "iconsax",
    "icon_library": "Iconsax",
    "default_icon": "Iconsax.people",
    "selected_icon": null,
    "icon_url": null,
    "selected_icon_url": null,
    "fallback_asset": null,
    "feature_key": "invite_friends",
    "menu_key": "invite_friends",
    "screen_name": "HighlightsScreen",
    "usage_location": "Highlights Grid",
    "is_active": false,
    "sort_order": 15
  },
  {
    "icon_key": "highlights_last_month_activity",
    "icon_name": "Last Month Activity",
    "icon_group": "highlights_grid",
    "source_type": "iconsax",
    "icon_library": "Iconsax",
    "default_icon": "Iconsax.activity",
    "selected_icon": null,
    "icon_url": null,
    "selected_icon_url": null,
    "fallback_asset": null,
    "feature_key": "last_month_activity",
    "menu_key": "last_month_activity",
    "screen_name": "HighlightsScreen",
    "usage_location": "Highlights Grid",
    "is_active": false,
    "sort_order": 16
  },
  {
    "icon_key": "highlights_top_community_builders",
    "icon_name": "Top Community Builders",
    "icon_group": "highlights_grid",
    "source_type": "iconsax",
    "icon_library": "Iconsax",
    "default_icon": "Iconsax.crown",
    "selected_icon": null,
    "icon_url": null,
    "selected_icon_url": null,
    "fallback_asset": null,
    "feature_key": "introduced_peers",
    "menu_key": "top_community_builders",
    "screen_name": "HighlightsScreen",
    "usage_location": "Highlights Grid",
    "is_active": false,
    "sort_order": 17
  }
]
```

### B. Under `"plus_menu"`:
```json
[
  {
    "icon_key": "plus_birthday_anniversary",
    "icon_name": "Birthday & Anniversary",
    "icon_group": "plus_menu",
    "source_type": "iconsax",
    "icon_library": "Iconsax",
    "default_icon": "Iconsax.cake",
    "selected_icon": null,
    "icon_url": null,
    "selected_icon_url": null,
    "fallback_asset": null,
    "feature_key": "birthday_anniversary",
    "menu_key": "birthday_anniversary",
    "screen_name": "Plus Menu",
    "usage_location": "Central plus floating menu",
    "is_active": false,
    "sort_order": 11
  },
  {
    "icon_key": "plus_sme_story",
    "icon_name": "Share Your SME Story",
    "icon_group": "plus_menu",
    "source_type": "iconsax",
    "icon_library": "Iconsax",
    "default_icon": "Iconsax.book_1",
    "selected_icon": null,
    "icon_url": null,
    "selected_icon_url": null,
    "fallback_asset": null,
    "feature_key": "sme_story",
    "menu_key": "sme_story",
    "screen_name": "Plus Menu",
    "usage_location": "Central plus floating menu",
    "is_active": false,
    "sort_order": 12
  },
  {
    "icon_key": "plus_introduced_peers",
    "icon_name": "Top Community Builders",
    "icon_group": "plus_menu",
    "source_type": "iconsax",
    "icon_library": "Iconsax",
    "default_icon": "Iconsax.crown",
    "selected_icon": null,
    "icon_url": null,
    "selected_icon_url": null,
    "fallback_asset": null,
    "feature_key": "introduced_peers",
    "menu_key": "introduced_peers",
    "screen_name": "Plus Menu",
    "usage_location": "Central plus floating menu",
    "is_active": false,
    "sort_order": 13
  }
]
```

### C. New Group `"menu_screen"` (Optional for Profile Menu):
```json
"menu_screen": [
  {
    "icon_key": "menu_circulars",
    "icon_name": "Circulars",
    "feature_key": "circulars",
    "is_active": false,
    "sort_order": 1
  },
  {
    "icon_key": "menu_gallery",
    "icon_name": "Gallery",
    "feature_key": "gallery",
    "is_active": false,
    "sort_order": 2
  },
  {
    "icon_key": "menu_videos",
    "icon_name": "Videos",
    "feature_key": "videos",
    "is_active": false,
    "sort_order": 3
  },
  {
    "icon_key": "menu_tutorials",
    "icon_name": "Tutorials",
    "feature_key": "tutorials",
    "is_active": false,
    "sort_order": 4
  },
  {
    "icon_key": "menu_meeting_schedule",
    "icon_name": "Meeting Schedule",
    "feature_key": "meeting_schedule",
    "is_active": false,
    "sort_order": 5
  },
  {
    "icon_key": "menu_invoices",
    "icon_name": "Invoices",
    "feature_key": "invoices",
    "is_active": false,
    "sort_order": 6
  },
  {
    "icon_key": "menu_blocked_users",
    "icon_name": "Blocked Users",
    "feature_key": "blocked_users",
    "is_active": false,
    "sort_order": 7
  },
  {
    "icon_key": "menu_welcome_creative",
    "icon_name": "Welcome Creative",
    "feature_key": "welcome_creative",
    "is_active": false,
    "sort_order": 8
  },
  {
    "icon_key": "menu_last_month_activity",
    "icon_name": "Last Month Activity",
    "feature_key": "last_month_activity",
    "is_active": false,
    "sort_order": 9
  },
  {
    "icon_key": "menu_rate_app",
    "icon_name": "Rate App",
    "feature_key": "rate_app",
    "is_active": true,
    "sort_order": 10
  },
  {
    "icon_key": "menu_share_app",
    "icon_name": "Share App",
    "feature_key": "share_app",
    "is_active": true,
    "sort_order": 11
  },
  {
    "icon_key": "menu_settings",
    "icon_name": "Settings",
    "feature_key": "settings",
    "is_active": true,
    "sort_order": 12
  },
  {
    "icon_key": "menu_feedback",
    "icon_name": "Submit Feedback",
    "feature_key": "feedback",
    "is_active": false,
    "sort_order": 13
  },
  {
    "icon_key": "menu_help_support",
    "icon_name": "Help & Support",
    "feature_key": "help_support",
    "is_active": true,
    "sort_order": 14
  },
  {
    "icon_key": "menu_collaborations",
    "icon_name": "Collaborations",
    "feature_key": "collaborations",
    "is_active": false,
    "sort_order": 15
  },
  {
    "icon_key": "menu_logout",
    "icon_name": "Logout",
    "feature_key": "logout",
    "is_active": true,
    "sort_order": 16
  }
]
```

---

## 4. 🎛️ Missing Keys in `data.dashboard_widgets`

Add the following toggles for the home dashboard:

```json
{
  "dashboard_widgets": {
    "banner_carousel": true,
    "leaderboard_preview": false,
    "impact_tracker": false,
    "upcoming_events": false,
    "hot_deals": false,
    "membership_banner": true,
    "feed_composer": true,
    "circle_preview": false,
    "community_feed": true,
    "green_coins_summary": false,
    "intro_videos": false,
    "bookmarks": false,
    "district_directory": false,
    "brand_partners": false,
    "connections_section": false
  }
}
```

---

## 5. 🌐 Social Links Configuration (`data.social_links`)

Ensure these links are present and populated per brand:

```json
{
  "social_links": {
    "linkedin": "https://linkedin.com/company/fempreneur",
    "instagram": "https://instagram.com/fempreneur",
    "facebook": "https://facebook.com/fempreneur",
    "youtube": null,
    "website": "https://fempreneur.club"
  }
}
```
