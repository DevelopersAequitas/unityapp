# Unity App Notification System - Technical Design Specification
**Backend Implementation Guide for Laravel (Reverb & FCM)**

This document serves as the absolute technical reference for implementing the push notification and real-time event systems. It defines database structures, API contracts, notification templates, scheduling queries, and client deep-linking conventions.

---

## 1. System Architecture Flow

The system uses a **dual-delivery mechanism** (Push notifications via FCM and WebSockets via Laravel Reverb) to ensure users receive messages instantly when active, or via system trays when inactive.

```mermaid
sequenceDiagram
    autonumber
    actor UserA as User A (Sender)
    participant API as Laravel API Server
    participant DB as MySQL Database
    participant Reverb as Laravel Reverb (WebSockets)
    participant FCM as Firebase Cloud Messaging (Push)
    actor UserB as User B (Recipient)

    UserA->>API: Trigger Action (e.g. create post / request meeting)
    API->>DB: Save transaction / post / meeting
    
    rect rgb(240, 248, 255)
        note right of API: Trigger Notification Event Dispatcher
        API->>DB: Insert record into `notifications` table
    end

    par Dispatch Broadcast
        API->>Reverb: Broadcast event to private channel `private-user.{user_id}`
        Reverb-->>UserB: Real-time update (increments unread count in UI)
    and Dispatch Push Notification
        API->>DB: Look up active push tokens for User B
        API->>FCM: Dispatch push payload (high priority)
        FCM-->>UserB: System Tray notification (deep-links to target screen)
    end
```

---

## 2. Database Schema & Migrations

### A. Push Tokens Table (`push_tokens`)
Stores FCM tokens linked to user accounts, devices, and platforms to enable targeting.

```php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('push_tokens', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->text('token'); // FCM Device Token
            $table->enum('platform', ['android', 'ios', 'unknown']);
            $table->string('device_id')->index(); // Unique per device instance
            $table->string('app_version')->nullable();
            $table->timestamps();
            
            // Ensures a user only has one token active per physical device
            $table->unique(['user_id', 'device_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('push_tokens');
    }
};
```

### B. Notifications Table (`notifications`)
Stores the notification log that users retrieve inside the app's notification center.

```php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('notifications', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('type'); // e.g. post_mention, p2p_meeting_request
            $table->json('payload'); // Contains title, body, notification_type, data
            $table->timestamp('read_at')->nullable();
            $table->timestamps();
            
            $table->index(['user_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('notifications');
    }
};
```

---

## 3. Complete API Documentation

### A. Register Push Token
Register or refresh an FCM token for the currently authenticated user.

* **Endpoint:** `POST /api/v1/user/push-token` AND `POST /api/v1/push-tokens`
* **Headers:**
  ```http
  Authorization: Bearer <token>
  Content-Type: application/json
  Accept: application/json
  ```
* **Request Body:**
  ```json
  {
    "token": "d9X7s8a9A1b...e9r8s7t6y5u4i3o2p1",
    "platform": "ios",
    "device_id": "F53B67C6-6927-41F8-8AF2-DF52F2886D26",
    "app_version": "1.4.2"
  }
  ```
* **Validation Rules:**
  * `token`: required, string
  * `platform`: required, in: `android`, `ios`, `unknown`
  * `device_id`: required, string
  * `app_version`: optional, string
* **Response (`201 Created`):**
  ```json
  {
    "success": true,
    "message": "Push token registered successfully",
    "data": {
      "id": 142,
      "device_id": "F53B67C6-6927-41F8-8AF2-DF52F2886D26",
      "platform": "ios",
      "updated_at": "2026-06-17T18:05:00Z"
    }
  }
  ```

---

### B. Get Notifications List
Retrieve paginated notifications for the authenticated user.

* **Endpoint:** `GET /api/v1/notifications?page=1&per_page=20`
* **Headers:**
  ```http
  Authorization: Bearer <token>
  Accept: application/json
  ```
* **Response (`200 OK`):**
  ```json
  {
    "success": true,
    "data": [
      {
        "id": "2d1b827e-856c-48d6-95ee-d0df54dfbdc9",
        "type": "p2p_meeting_request",
        "is_read": false,
        "read_at": null,
        "created_at": "2026-06-17T18:00:00Z",
        "payload": {
          "title": "New Meeting Request",
          "body": "John Doe requested a P2P meeting with you.",
          "notification_type": "p2p_meeting_request",
          "activity_type": "meeting",
          "data": {
            "meeting_id": "845",
            "requester_id": "42"
          }
        }
      }
    ],
    "meta": {
      "current_page": 1,
      "last_page": 5,
      "per_page": 20,
      "total": 98
    }
  }
  ```

---

### C. Mark Single Notification as Read
* **Endpoint:** `PUT /api/v1/notifications/{id}/read`
* **Headers:**
  ```http
  Authorization: Bearer <token>
  Accept: application/json
  ```
* **Response (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Notification marked as read."
  }
  ```

---

### D. Mark All Notifications as Read
* **Endpoint:** `POST /api/v1/notifications/read-all`
* **Headers:**
  ```http
  Authorization: Bearer <token>
  Accept: application/json
  ```
* **Response (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "All notifications marked as read successfully."
  }
  ```

---

### E. Clear All Notifications
* **Endpoint:** `POST /api/v1/notifications/clear`
* **Headers:**
  ```http
  Authorization: Bearer <token>
  Accept: application/json
  ```
* **Response (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Notification history cleared."
  }
  ```

---

### F. Post Share Tracking Event
* **Endpoint:** `POST /api/v1/posts/{id}/share`
* **Description:** Triggered by the client when standard OS copy-link or share-dialog functions are completed.
* **Headers:**
  ```http
  Authorization: Bearer <token>
  Content-Type: application/json
  Accept: application/json
  ```
* **Response (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Share logged. Notification dispatched to post owner."
  }
  ```

---

## 4. Push Notification Payload Design (FCM / APNs)

To prevent delivery failures, payload delivery structures must differentiate between Android and iOS rules:
* **Android:** Uses FCM `data` messages (without the top-level `notification` tag) to wake up the app and run the local `PushNotificationService` channel layout.
* **iOS:** Must contain a standard `notification` block for the Apple Push Notification service (APNs) daemon to intercept it in sleep states.

### A. Android Push Delivery Format
```json
{
  "message": {
    "token": "android_device_token",
    "android": {
      "priority": "high",
      "ttl": "86400s"
    },
    "data": {
      "title": "Meeting Request",
      "body": "John Doe requested a P2P meeting.",
      "type": "p2p_meeting_request",
      "notification_type": "p2p_meeting_request",
      "activity_type": "meeting",
      "meeting_id": "845",
      "requester_id": "42"
    }
  }
}
```

### B. iOS Push Delivery Format
```json
{
  "message": {
    "token": "ios_device_token",
    "notification": {
      "title": "Meeting Request",
      "body": "John Doe requested a P2P meeting."
    },
    "apns": {
      "headers": {
        "apns-priority": "10"
      },
      "payload": {
        "aps": {
          "alert": {
            "title": "Meeting Request",
            "body": "John Doe requested a P2P meeting."
          },
          "badge": 1,
          "sound": "default"
        }
      }
    },
    "data": {
      "type": "p2p_meeting_request",
      "notification_type": "p2p_meeting_request",
      "activity_type": "meeting",
      "meeting_id": "845",
      "requester_id": "42"
    }
  }
}
```

---

## 5. Notification Routing Matrix & Key Matchers

The Flutter app maps navigation by checking the presence of keywords in the notification metadata. Ensure your database storage and FCM payloads pass at least one matching string in `type`, `notification_type`, `activity_type`, or `notifiable_type`.

| Category | Deep-link Matcher Keyword | Destination Screen in App | Expected Payload Parameters |
| :--- | :--- | :--- | :--- |
| **Chat Message** | `"message"` or `"chat"` | `ChatScreen` | `chat_id`, `sender_id` |
| **Peers / Follow** | `"connection"` or `"follow"` | `MyPeersScreen` | None (opens connection tab) |
| **P2P Meetings** | `"meeting"` or `"p2p"` | `MeetingScheduleScreen` | `meeting_id` |
| **Circles** | `"circle"` | `CircleJoinRequestsScreen` | `circle_id` |
| **Business Deals**| `"business_deal"` | `BusinessDealsScreen` | `deal_id` |
| **Testimonials** | `"testimonial"` | `TestimonialsScreen` | `testimonial_id` |
| **Referrals** | `"referral"` | `ReferralsScreen` | `referral_id` |
| **Requirements** | `"requirement"` | `MyRequirementsScreen` | `requirement_id` |
| **Visitors** | `"visitor"` or `"register_visitor"` | `RegisterVisitorHistoryScreen` | `visitor_id` |
| **Events** | `"event"` | `CircleCalendarScreen` or `EventDetailsScreen` | `event_id` |
| **Posts** | `"post"` or `"post_detail"` | `PostDetailScreen` | `post_id` |

---

## 6. Complete Event Catalog (Payload Configurations)

### 6.1 User-Triggered Notifications

---

#### 1. New Post Added
* **Trigger Event:** User uploads a public text/media feed update.
* **Target Audience:** All connected peers of the author, and members of the author's circles.
* **Payload Structure:**
  ```json
  {
    "type": "post_created",
    "notification_type": "new_post",
    "activity_type": "post",
    "data": {
      "post_id": "892",
      "author_id": "76",
      "author_name": "Sarah Jenkins"
    }
  }
  ```
* **Content Templates:**
  * *Template (with text):* `Sarah Jenkins posted: "[First 40 chars of text]..."`
  * *Template (media only):* `Sarah Jenkins shared a new photo.`

---

#### 2. Member Mention in Post/Comment
* **Trigger Event:** Mentioning a member (`@Name`) inside post description or comment text.
* **Target Audience:** The mentioned user.
* **Payload Structure:**
  ```json
  {
    "type": "post_mention",
    "notification_type": "mention",
    "activity_type": "post",
    "data": {
      "post_id": "892",
      "comment_id": "402", // Optional, only if comment
      "author_id": "76"
    }
  }
  ```
* **Content Templates:**
  * *Post Template:* `[Author Name] mentioned you in a post.`
  * *Comment Template:* `[Author Name] mentioned you in a comment.`

---

#### 3. Share Post Logged
* **Trigger Event:** Another user triggers native share on a post.
* **Target Audience:** Post owner.
* **Payload Structure:**
  ```json
  {
    "type": "post_shared",
    "notification_type": "share",
    "activity_type": "post",
    "data": {
      "post_id": "892",
      "sharer_id": "104"
    }
  }
  ```
* **Content Template:** `[Sharer Name] shared your post!`

---

#### 4. New Member Registered
* **Trigger Event:** Successful account activation.
* **Target Audience:** All active system users (or restricted by matching local cities/industry groups).
* **Payload Structure:**
  ```json
  {
    "type": "new_member_joined",
    "notification_type": "connection",
    "activity_type": "connection",
    "data": {
      "new_user_id": "564",
      "industry": "Real Estate"
    }
  }
  ```
* **Content Template:** `Welcome [New User Name] ([Industry]) to the network! Say hello.`

---

#### 5. Connection profile completed
* **Trigger Event:** A connected user hits 100% profile completeness metric.
* **Target Audience:** All connected peers of the user.
* **Payload Structure:**
  ```json
  {
    "type": "connection_profile_completed",
    "notification_type": "connection",
    "activity_type": "connection",
    "data": {
      "user_id": "12"
    }
  }
  ```
* **Content Template:** `[Peer Name] just completed their profile. Check out their new skills!`

---

#### 6. New Event Added
* **Trigger Event:** Event registration table inserts a new row.
* **Target Audience:** All users in the host circle or system-wide.
* **Payload Structure:**
  ```json
  {
    "type": "event_created",
    "notification_type": "event",
    "activity_type": "event",
    "data": {
      "event_id": "45"
    }
  }
  ```
* **Content Template:** `New Event: "[Event Title]" scheduled for [Date]. RSVP now!`

---

#### 7. Event Live Notification
* **Trigger Event:** Server clock hits the event's start time boundary.
* **Target Audience:** All RSVP "Yes" or "Maybe" registrants.
* **Payload Structure:**
  ```json
  {
    "type": "event_live",
    "notification_type": "event",
    "activity_type": "event",
    "data": {
      "event_id": "45"
    }
  }
  ```
* **Content Template:** `"[Event Title]" is LIVE now. Tap to join the session.`

---

#### 8. Business Deal / P2P Meetings
* **Trigger Event:** Logging business deals, referrals, testimonials, or meeting statuses.
* **Target Audience:** Participants.
* **Payload Structure:**
  ```json
  {
    "type": "p2p_meeting_request",
    "notification_type": "meeting",
    "activity_type": "meeting",
    "data": {
      "meeting_id": "845"
    }
  }
  ```
* **Content Template:** `[Requester Name] requested a P2P meeting with you on [Date].`

---

### 6.2 Automated Engagement Notifications (Cron Logs)

These notification classes are dispatched via automated backend console commands (e.g. daily cron queues in Laravel Scheduler `app/Console/Kernel.php`).

---

#### 1. Inactivity Warnings (3, 7, and 10 Days)
* **Frequency:** Daily cron checker.
* **Selection Logic:** Checks `last_active_at` date values on `users` tables.
* **Payload Structure:**
  ```json
  {
    "type": "inactivity_reminder",
    "notification_type": "inactivity",
    "activity_type": "inactivity",
    "data": {
      "days_inactive": 7
    }
  }
  ```
* **Templates:**
  * **Day 3:** `Catch up on what you missed! 👀 See new requirements and circles updates.`
  * **Day 7:** `Your network is growing! 📈 Peer members completed new deals this week.`
  * **Day 10:** `We miss you! 🤝 Schedule a P2P meeting today to expand your outreach.`

---

#### 2. Profile Completion Reminder
* **Frequency:** Every 3 days.
* **Selection Logic:** Target users with `profile_completeness_percentage < 100`.
* **Payload Structure:**
  ```json
  {
    "type": "profile_completion_reminder",
    "notification_type": "profile",
    "activity_type": "profile",
    "data": {
      "current_percentage": 65
    }
  }
  ```
* **Template:** `Get 5x more business deals! 👤 Complete your profile now (Currently [X]% complete).`

---

#### 3. Membership Expiry Alert
* **Frequency:** Checked daily.
* **Selection Logic:** Active subscription expires in exactly 7 days or 3 days.
* **Payload Structure:**
  ```json
  {
    "type": "pro_expiration_warning",
    "notification_type": "subscription",
    "activity_type": "subscription",
    "data": {
      "days_remaining": 3
    }
  }
  ```
* **Template:** `Your PRO membership expires in [X] days! Renew now to retain circle benefits.`

---

#### 4. Leaderboard Rank Change Alert
* **Frequency:** Weekly or immediately upon daily calculation.
* **Selection Logic:** User drops down from top positions.
* **Payload Structure:**
  ```json
  {
    "type": "leaderboard_rank_drop",
    "notification_type": "leaderboard",
    "activity_type": "leaderboard",
    "data": {
      "previous_rank": 3,
      "new_rank": 8
    }
  }
  ```
* **Template:** `You've been overtaken! 🏆 Another member moved ahead of you. Log activity to reclaim your spot.`

---

## 7. Eloquent Query Reference for Cron Schedules

To help backend developers implement the scheduling routines easily, here are the Eloquent-based scheduling query logic constructs.

### A. Select Inactive Users
```php
// Dispatch to users inactive for exactly 3, 7, or 10 days
$inactivityMilestones = [3, 7, 10];

foreach ($inactivityMilestones as $days) {
    User::whereDate('last_active_at', '=', now()->subDays($days))
        ->chunk(200, function ($users) use ($days) {
            foreach ($users as $user) {
                // Dispatch notifications matching Milestone $days templates
                NotificationService::sendInactivityAlert($user, $days);
            }
        });
}
```

### B. Select Incomplete Profiles
```php
// Every 3 days, remind users with profile completeness below 100%
User::where('profile_completeness_percentage', '<', 100)
    ->where(function($query) {
        $query->whereNull('last_profile_reminder_sent_at')
              ->orWhereDate('last_profile_reminder_sent_at', '<=', now()->subDays(3));
    })
    ->chunk(200, function ($users) {
        foreach ($users as $user) {
            NotificationService::sendProfileReminder($user);
            $user->update(['last_profile_reminder_sent_at' => now()]);
        }
    });
```

### C. Select Expiring Pro Subscriptions
```php
// Run daily to warn users whose subscriptions are expiring in exactly 7 or 3 days
$warningDays = [3, 7];

foreach ($warningDays as $days) {
    Subscription::where('status', 'active')
        ->whereDate('expires_at', '=', now()->addDays($days)->toDateString())
        ->with('user')
        ->chunk(100, function ($subscriptions) use ($days) {
            foreach ($subscriptions as $sub) {
                if ($sub->user) {
                    NotificationService::sendExpirationWarning($sub->user, $days);
                }
            }
        });
}
```

---

## 8. Real-time WebSockets (Laravel Reverb / Pusher)

When user events occur, broadcast them over Reverb so the mobile app updates counts immediately.

### Channel Naming Conventions
* **Direct User Notifications:** Private channel named `private-user.{user_id}`
  * *Event Bound:* `notification.received`
  * *Payload Structure:*
    ```json
    {
      "unread_count": 5,
      "notification": {
        "id": "uuid",
        "title": "New Meeting Request",
        "body": "John Doe requested a P2P meeting."
      }
    }
    ```
* **Chat Typing Status:** Private channel named `private-chat.{chatId}`
  * *Events Bound:* `chat.typing` or `typing`
  * *Payload Structure:*
    ```json
    {
      "chat_id": "chat_uuid_here",
      "user_id": "sender_uuid_here",
      "is_typing": true
    }
    ```
* **Event Popups:** Public channel named `events`
  * *Event Bound:* `event.popup`
  * *Payload Structure:*
    ```json
    {
      "id": "event_id_here",
      "title": "Live Annual Meeting",
      "description": "The main event has started.",
      "action_url": "join_link_here"
    }
    ```
