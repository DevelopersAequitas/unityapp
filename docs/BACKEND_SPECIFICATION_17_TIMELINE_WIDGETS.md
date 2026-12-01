# Backend Technical Specification: 17 Timeline Feed Widgets & Admin Panel Controls

**Target Systems**: Backend API (Node.js / Laravel / Python / Go) & Admin Web Portal  
**Document Version**: 1.0.0  
**Associated Frontend**: Flutter Mobile Application (`PeersGlobal Unity`)  
**Date**: November 2026  

---

## 1. Executive Summary

The mobile app has implemented **17 specialized Timeline Feed Widgets** divided across three strategic waves. These widgets organically interleave between standard timeline posts to drive peer collaboration, community engagement, cross-city trade, and recognition.

To give administrators complete control over feed density, experiment visibility, and regional campaigns, the backend must provide:
1. **Admin Master Toggles**: A centralized configuration API and database storage enabling or disabling any of the 17 widgets in real-time without releasing app updates.
2. **Dynamic Service Endpoints**: Dedicated database schemas and REST endpoints for interactive features (e.g., 1-Tap Quick Pulse Polls, Chapter Photo Albums, Founder Desk Notes, Regional Leadership Councils, and Chapter Tournaments).

---

## 2. Part 1: Admin Panel Master Toggles (Global Config)

### 2.1 Database Schema: `timeline_card_configs`

Create a dedicated table or system settings key-value entry.

```sql
CREATE TABLE `timeline_card_configs` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  
  -- Original Core Widgets (00)
  `profile_completion_enabled` BOOLEAN NOT NULL DEFAULT TRUE,
  `suggested_peers_enabled` BOOLEAN NOT NULL DEFAULT TRUE,
  `you_can_help_enabled` BOOLEAN NOT NULL DEFAULT TRUE,
  `events_spotlight_enabled` BOOLEAN NOT NULL DEFAULT TRUE,
  `circle_vacancy_enabled` BOOLEAN NOT NULL DEFAULT TRUE,

  -- Wave 1 Widgets (01 - 04)
  `featured_peer_business_enabled` BOOLEAN NOT NULL DEFAULT TRUE,  -- 01: Featured Peer Business (Spotlight)
  `welcome_newest_peers_enabled` BOOLEAN NOT NULL DEFAULT TRUE,    -- 02: Welcome Newest Peers (Face Rail)
  `same_business_another_city_enabled` BOOLEAN NOT NULL DEFAULT TRUE, -- 03: Same Business, Cross-City Rail
  `peer_earned_title_enabled` BOOLEAN NOT NULL DEFAULT TRUE,       -- 04: A Peer Earned a Title (Celebration)

  -- Wave 2 Widgets (05 - 09)
  `be_first_to_reply_enabled` BOOLEAN NOT NULL DEFAULT TRUE,       -- 05: Be the First to Reply (Unanswered Asks)
  `quick_pulse_poll_enabled` BOOLEAN NOT NULL DEFAULT TRUE,        -- 06: 1-Tap Quick Pulse Poll
  `circle_photo_wall_enabled` BOOLEAN NOT NULL DEFAULT TRUE,       -- 07: Circle Photo Wall (Meeting Moments)
  `next_impact_title_enabled` BOOLEAN NOT NULL DEFAULT TRUE,       -- 08: Your Next Impact Title (Progress Ring)
  `business_anniversary_enabled` BOOLEAN NOT NULL DEFAULT TRUE,    -- 09: Business Anniversary Milestone

  -- Wave 3 Widgets (10 - 17)
  `record_intro_video_enabled` BOOLEAN NOT NULL DEFAULT TRUE,      -- 10: Record 30s Business Intro Prompt
  `meet_peer_on_video_enabled` BOOLEAN NOT NULL DEFAULT TRUE,      -- 11: Meet a Peer on 1-on-1 Video
  `meet_area_leaders_enabled` BOOLEAN NOT NULL DEFAULT TRUE,       -- 12: Meet Your Area Leaders
  `message_from_founder_enabled` BOOLEAN NOT NULL DEFAULT TRUE,    -- 13: Message from the Founder
  `vyapaarjagat_story_enabled` BOOLEAN NOT NULL DEFAULT TRUE,      -- 14: VyapaarJagat Case Story Spotlight
  `impact_tournament_enabled` BOOLEAN NOT NULL DEFAULT TRUE,       -- 15: Circle vs Circle Impact Tournament
  `peers_store_showcase_enabled` BOOLEAN NOT NULL DEFAULT TRUE,    -- 16: Peers Store B2B Deals Showcase
  `invite_joined_enabled` BOOLEAN NOT NULL DEFAULT TRUE,           -- 17: Someone Joined via Your Invite

  `updated_by` VARCHAR(64) NULL,
  `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- Seed default initial row
INSERT INTO `timeline_card_configs` (`id`) VALUES (1);
```

---

### 2.2 Mobile Client Endpoint: Fetch Active Config

- **Method**: `GET`
- **Route**: `/api/v1/config/timeline-cards` (or `/api/v1/timeline/config`)
- **Authentication**: Bearer Token (optional / public fallback allowed)
- **Response** (`200 OK`):

```json
{
  "success": true,
  "message": "Timeline cards configuration retrieved successfully.",
  "data": {
    "profile_completion_enabled": true,
    "suggested_peers_enabled": true,
    "you_can_help_enabled": true,
    "events_spotlight_enabled": true,
    "circle_vacancy_enabled": true,

    "featured_peer_business_enabled": true,
    "welcome_newest_peers_enabled": true,
    "same_business_another_city_enabled": true,
    "peer_earned_title_enabled": true,

    "be_first_to_reply_enabled": true,
    "quick_pulse_poll_enabled": true,
    "circle_photo_wall_enabled": true,
    "next_impact_title_enabled": true,
    "business_anniversary_enabled": true,

    "record_intro_video_enabled": true,
    "meet_peer_on_video_enabled": true,
    "meet_area_leaders_enabled": true,
    "message_from_founder_enabled": true,
    "vyapaarjagat_story_enabled": true,
    "impact_tournament_enabled": true,
    "peers_store_showcase_enabled": true,
    "invite_joined_enabled": true
  }
}
```
*(Note: Mobile app parser supports both `snake_case` and `camelCase` keys seamlessly).*

---

### 2.3 Admin Panel Endpoints: Manage Toggles

#### A. Fetch Current Admin Config
- **Method**: `GET`
- **Route**: `/api/v1/admin/timeline-cards/config`
- **Access**: Admin Role Required (`super_admin`, `community_manager`)

#### B. Update Config Toggles
- **Method**: `PATCH` / `PUT`
- **Route**: `/api/v1/admin/timeline-cards/config`
- **Payload**:
```json
{
  "quick_pulse_poll_enabled": false,
  "business_anniversary_enabled": true,
  "impact_tournament_enabled": true
}
```
- **Response** (`200 OK`):
```json
{
  "success": true,
  "message": "Timeline widget configuration updated successfully.",
  "data": { ... }
}
```

---

## 3. Part 2: Dedicated Endpoints & Schemas for Dynamic Widgets

While the app can render client-side fallbacks using loaded BLoC data, the backend team should implement the following endpoints to unlock full live server-driven functionality.

---

### Widget 06: 1-Tap Quick Pulse Poll (`quick_pulse_poll_feed_card.dart`)

Allows community-wide polling on business trends with real-time percentage fills.

#### 1. Database Schema
```sql
CREATE TABLE `polls` (
  `id` VARCHAR(36) PRIMARY KEY,
  `question` VARCHAR(255) NOT NULL,
  `expires_at` TIMESTAMP NOT NULL,
  `is_active` BOOLEAN DEFAULT TRUE,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE `poll_options` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `poll_id` VARCHAR(36) NOT NULL,
  `option_index` INT NOT NULL,
  `option_text` VARCHAR(255) NOT NULL,
  FOREIGN KEY (`poll_id`) REFERENCES `polls`(`id`) ON DELETE CASCADE
);

CREATE TABLE `poll_votes` (
  `id` BIGINT AUTO_INCREMENT PRIMARY KEY,
  `poll_id` VARCHAR(36) NOT NULL,
  `user_id` VARCHAR(36) NOT NULL,
  `option_index` INT NOT NULL,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY `unique_user_poll` (`poll_id`, `user_id`)
);
```

#### 2. Endpoints
- **Get Active Poll**: `GET /api/v1/polls/active`
  - Response includes: `poll_id`, `question`, `options`, `total_votes`, `votes_breakdown` (percentages and counts), `user_voted_option_index` (null if not voted yet).
- **Cast Vote**: `POST /api/v1/polls/{id}/vote`
  - Body: `{"option_index": 1}`
  - Returns updated vote counts and percentages.

---

### Widget 07: Circle Photo Wall (`circle_photo_wall_feed_card.dart`)

Pulls recent chapter meeting photos to display a 5-photo collage.

#### 1. Database Schema
```sql
CREATE TABLE `circle_meeting_albums` (
  `id` VARCHAR(36) PRIMARY KEY,
  `circle_id` VARCHAR(36) NOT NULL,
  `meeting_title` VARCHAR(255) NOT NULL,
  `meeting_date` DATE NOT NULL,
  `attendee_count` INT DEFAULT 0,
  `caption` TEXT NULL,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE `circle_meeting_photos` (
  `id` BIGINT AUTO_INCREMENT PRIMARY KEY,
  `album_id` VARCHAR(36) NOT NULL,
  `photo_url` VARCHAR(500) NOT NULL,
  `sort_order` INT DEFAULT 0,
  FOREIGN KEY (`album_id`) REFERENCES `circle_meeting_albums`(`id`) ON DELETE CASCADE
);
```

#### 2. Endpoint
- **Get Latest Circle Album**: `GET /api/v1/circles/{circle_id}/meeting-albums/latest`
  - Response:
```json
{
  "album_id": "alb_982",
  "circle_id": "c_12",
  "circle_name": "Surat Diamond Circle",
  "meeting_title": "Weekly Chapter Networking Meet",
  "meeting_meta": "Thursday Morning · 28 Peers Attended",
  "caption": "Discussions on Q4 expansion and supply chain credit agreements.",
  "photos": [
    "https://storage.../hero.jpg",
    "https://storage.../thumb1.jpg",
    "https://storage.../thumb2.jpg",
    "https://storage.../thumb3.jpg",
    "https://storage.../thumb4.jpg"
  ],
  "total_photos": 16
}
```

---

### Widget 08: Your Next Impact Title (`next_impact_title_feed_card.dart`)

Tracks a member's progress toward higher tiers (e.g., Gold Peer -> Diamond Peer).

#### 1. Endpoint
- **Get Member Title Progress**: `GET /api/v1/members/me/impact-title-progress`
- **Response**:
```json
{
  "current_title": "Gold Peer",
  "next_title": "Diamond Peer",
  "completed_acts": 7,
  "total_acts_required": 10,
  "progress_percentage": 70,
  "pending_requirements": [
    "2 Referrals given to circle peers",
    "1 Client testimonial received"
  ],
  "next_perk_summary": "Unlocks National Multi-City Spotlight and verified Diamond badge."
}
```

---

### Widget 09: Business Anniversary (`business_anniversary_feed_card.dart`)

Automatically spotlights companies celebrating 1, 3, 5, 10+ years this week.

#### 1. SQL Query for Candidate Generation
```sql
SELECT 
  c.id AS company_id,
  c.name AS company_name,
  c.founded_year,
  (YEAR(CURDATE()) - c.founded_year) AS years_completed,
  u.id AS founder_id,
  u.full_name AS founder_name,
  u.profile_photo_url,
  c.city,
  c.category_name,
  c.anniversary_quote,
  COALESCE(ca.congrats_count, 0) AS congrats_count
FROM companies c
JOIN users u ON c.owner_user_id = u.id
LEFT JOIN (
  SELECT company_id, COUNT(*) AS congrats_count 
  FROM company_anniversary_congrats 
  WHERE anniversary_year = YEAR(CURDATE())
  GROUP BY company_id
) ca ON ca.company_id = c.id
WHERE (YEAR(CURDATE()) - c.founded_year) >= 1
  AND MONTH(c.founded_date) = MONTH(CURDATE())
  AND DAY(c.founded_date) BETWEEN DAY(CURDATE()) - 3 AND DAY(CURDATE()) + 3;
```

#### 2. Congratulate API
- **Endpoint**: `POST /api/v1/companies/{id}/anniversary-congratulate`
- **Action**: Records congratulation from the active user, increments counter, and dispatches a notification to the company owner.

---

### Widget 12: Meet Your Area Leaders (`meet_area_leaders_feed_card.dart`)

Returns regional chapter executive committee (Presidents, Growth Leads, Governance).

#### 1. Endpoint
- **Get Area Leadership**: `GET /api/v1/regions/{region_id}/leadership` (or query by user city)
- **Response**:
```json
{
  "region_name": "Gujarat & West Regional Council",
  "leaders": [
    {
      "id": "usr_101",
      "name": "Harish Patel",
      "role": "Chapter President",
      "company": "Patel Exim Ltd.",
      "photo_url": "https://storage.../harish.jpg"
    },
    {
      "id": "usr_102",
      "name": "Sneha Shah",
      "role": "Growth & Expansion Lead",
      "company": "InnoTech Ventures",
      "photo_url": "https://storage.../sneha.jpg"
    }
  ]
}
```

---

### Widget 13: Message from Founder (`message_from_founder_feed_card.dart`)

Admin-curated monthly or bi-weekly thought leadership note from Dr. Pravin Parmar.

#### 1. Database Schema
```sql
CREATE TABLE `founder_notes` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `author_name` VARCHAR(100) NOT NULL DEFAULT 'Dr. Pravin Parmar',
  `author_title` VARCHAR(150) NOT NULL DEFAULT 'Founder & Chairman, VyapaarJagat & PeersGlobal',
  `author_photo_url` VARCHAR(500) NULL,
  `edition_tag` VARCHAR(50) NOT NULL DEFAULT 'November 2026 Edition',
  `headline` VARCHAR(255) NOT NULL,
  `body_quote` TEXT NOT NULL,
  `is_published` BOOLEAN DEFAULT TRUE,
  `published_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

#### 2. Endpoint
- **Get Latest Note**: `GET /api/v1/founder-desk/latest`

---

### Widget 15: Chapter Tournament Leaderboard (`impact_tournament_feed_card.dart`)

Gamifies inter-chapter engagement (points earned via referrals, closed business deals, guest invites).

#### 1. Endpoint
- **Get Active Tournament**: `GET /api/v1/tournaments/active`
- **Response**:
```json
{
  "tournament_id": "tourn_q4_2026",
  "tournament_name": "Q4 Regional Impact League",
  "time_left": "Ends in 4 days",
  "top_circles": [
    {"rank": 1, "name": "Surat Diamond Circle", "city": "Surat", "points": 1840},
    {"rank": 2, "name": "Ahmedabad Apex Circle", "city": "Ahmedabad", "points": 1620},
    {"rank": 3, "name": "Vadodara Innovators", "city": "Vadodara", "points": 1390}
  ],
  "user_circle": {
    "rank": 4,
    "name": "Pune Leaders Circle",
    "city": "Pune",
    "points": 1180,
    "points_to_podium": 210
  }
}
```

---

### Widget 16: Peers Store B2B Deals (`peers_store_showcase_feed_card.dart`)

Showcases top verified seller products with exclusive peer discount margins.

#### 1. Endpoint
- **Get Showcase Deals**: `GET /api/v1/store/showcase-deals?limit=2`
- **Response**:
```json
[
  {
    "id": "prod_1",
    "name": "Industrial Ultrasonic Degreasing Bath",
    "seller_name": "MicroTech Instruments",
    "seller_city": "Ahmedabad",
    "price_text": "₹48,000",
    "discount_tag": "15% Peer Off",
    "image_url": "https://storage.../cleaner.jpg"
  },
  {
    "id": "prod_2",
    "name": "Commercial Solar EPC Rooftop Package",
    "seller_name": "Surya Power & Infra",
    "seller_city": "Pune",
    "price_text": "₹2.4 Lakh",
    "discount_tag": "Exclusive B2B Deal",
    "image_url": "https://storage.../solar.jpg"
  }
]
```

---

### Widget 17: Invite Accepted / Referral Joined (`invite_joined_feed_card.dart`)

Triggers whenever someone signs up using the active user's referral link.

#### 1. Endpoint
- **Get Recent Accepted Invites**: `GET /api/v1/referrals/recent-accepted`
- **Response**:
```json
{
  "has_recent_join": true,
  "peer_id": "usr_9981",
  "peer_name": "Pooja Sharma",
  "peer_company": "Pixel Craft Digital Studio",
  "peer_city": "Mumbai",
  "peer_photo_url": "https://storage.../pooja.jpg",
  "points_earned": 50,
  "joined_at": "2026-11-29T10:14:00Z"
}
```

---

## 4. Part 3: Admin Web Portal UI Checklist

In the Admin Web Portal, add a **"Timeline Cards Management"** sub-tab under **Feed & Content Moderation**:

- [ ] **Master Section 1: Core System Cards (5 Toggles)**
  - [x] Profile Completion Nudge
  - [x] Suggested Peer Matches
  - [x] You Can Help Someone (Collab Asks)
  - [x] Upcoming Events Spotlight
  - [x] Circle Category Vacancy & Join
- [ ] **Master Section 2: Wave 1 Cards (4 Toggles)**
  - [x] 01: Featured Peer Business (Spotlight)
  - [x] 02: Welcome Newest Peers (Face Rail)
  - [x] 03: Same Business, Another City Rail
  - [x] 04: A Peer Earned a Title (Celebration)
- [ ] **Master Section 3: Wave 2 Cards (5 Toggles)**
  - [x] 05: Be the First to Reply (Unanswered Asks)
  - [x] 06: 1-Tap Quick Pulse Poll
  - [x] 07: Circle Photo Wall (Meeting Moments)
  - [x] 08: Your Next Impact Title (Progress Ring)
  - [x] 09: Business Anniversary Milestone
- [ ] **Master Section 4: Wave 3 Cards (8 Toggles)**
  - [x] 10: Record 30s Business Intro Prompt
  - [x] 11: Meet a Peer on 1-on-1 Video
  - [x] 12: Meet Your Area Leaders (Leadership Rail)
  - [x] 13: Message from the Founder
  - [x] 14: VyapaarJagat Case Story Spotlight
  - [x] 15: Circle vs Circle Impact Tournament
  - [x] 16: Peers Store B2B Deals Showcase
  - [x] 17: Someone Joined via Your Invite

*UI UX Requirement*: Include an **"Enable All"** and **"Restore Defaults"** button at the top right of the admin page.

---

## 5. Part 4: Implementation Priority Order for Backend Team

1. **Step 1 (Day 1 - Critical)**: Create `timeline_card_configs` table and serve `/api/v1/config/timeline-cards`. This allows the mobile app to sync with the admin panel immediately.
2. **Step 2 (Day 1 - Critical)**: Build Admin Panel UI settings page with the 22 toggles connected to `PATCH /api/v1/admin/timeline-cards/config`.
3. **Step 3 (Day 2)**: Implement Quick Pulse Poll (`/api/v1/polls/active` and `/api/v1/polls/{id}/vote`).
4. **Step 4 (Day 3)**: Implement Founder Note, Circle Albums, and Chapter Tournament endpoints.
5. **Step 5 (Day 4)**: Implement Business Anniversary automated scheduler and Referral Join attribution.
