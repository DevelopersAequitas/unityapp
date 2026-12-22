# Speed Networking: start sound + pinned notification when the app is terminated

Audience: backend team. The app side is already done (see "What the app does now").
This document says exactly what the server must send so that, when the user has
**swiped the app away**, the phone still plays the start sound and shows the
pinned ("sticky") notification / Live Activity.

Bundle ids: Android `com.peers.peersunity` (dev: `com.peers.peersunity.dev`),
iOS `com.brapps.pgu` (dev: `com.brapps.pgu.dev`).

---

## 0. Short version

| Platform | What must be sent | Why |
|---|---|---|
| Android | FCM **data-only**, `android.priority = HIGH`, short TTL, `type = speed_collaboration_live` | A `notification` block is drawn by the system with the wrong channel and no pinning. Normal priority is delayed in Doze and cannot start the pinned service. |
| iOS (sound) | APNs **alert** push (`apns-push-type: alert`, priority 10) with `sound: speed_networking_started.wav` | iOS never starts a swiped-away app for silent pushes. Only a visible alert can play the sound. |
| iOS (pinned) | APNs **Live Activity push-to-start** (`apns-push-type: liveactivity`) using the push-to-start token the app uploads | The only way to get something pinned on the Lock Screen while the app is terminated. iOS 17.2+ only. |

---

## 1. What the app expects and already sends

### 1.1 Push types (field `type` inside `data`)

Start (any of): `speed_collaboration_live`, `speed_collab_live_start`,
`speed_networking_live`, `speed_networking_live_start`.

End (any of): `speed_collaboration_ended`, `speed_collab_live_end`,
`speed_networking_ended`, `speed_networking_live_end`.

### 1.2 Data keys (all values are strings in FCM)

| Key | Example | Notes |
|---|---|---|
| `type` | `speed_collaboration_live` | required |
| `event_id` | `"4512"` | required (also used for the tap deep link) |
| `event_title` | `Founders Speed Networking` | |
| `end_time` | `2026-12-21T15:30:00Z` or epoch seconds/ms | when the countdown ends. For `state=upcoming` this is only informational. |
| `state` | `live` or `upcoming` | `upcoming` = the "TODAY" pinned card (silent). Default `live`. |
| `is_live` | `true` / `false` | alternative to `state` |
| `is_registered` | `true` / `false` | decides the button text |

### 1.3 Token registration (already implemented in the app)

The app calls `POST /user/push-token` (existing endpoint) with these **extra**
fields for iOS Live Activities (the normal FCM token call is unchanged):

```json
{ "platform": "ios", "live_activity_token_type": "push_to_start",
  "live_activity_push_to_start_token": "<hex>" }
```
```json
{ "platform": "ios", "live_activity_token_type": "activity_update",
  "live_activity_token": "<hex>", "event_id": "4512" }
```

Backend must store both per user/device. `push_to_start` is long-lived (replace
when a new one arrives). `activity_update` is per running activity/event.

### 1.4 `GET /speed-networking/sticky-notification`

Used only while the app is running (resume + every 60 s). It does **not** run
when the app is terminated, so it cannot replace the pushes below.

---

## 2. Android: FCM payload

Send one push when the event goes live (and one `upcoming` push in the morning
if you want the "TODAY" card), one `ended` push at the end.

### 2.1 Go live (HTTP v1)

```json
{
  "message": {
    "token": "<fcm token>",
    "data": {
      "type": "speed_collaboration_live",
      "event_id": "4512",
      "event_title": "Founders Speed Networking",
      "end_time": "2026-12-21T15:30:00Z",
      "state": "live",
      "is_registered": "true"
    },
    "android": {
      "priority": "HIGH",
      "ttl": "300s"
    }
  }
}
```

Rules (each one caused a real failure):

1. **No `notification` object.** With it, Android draws the message itself in
   the default channel (woodblock sound, dismissible) and the pinned
   notification is added on top, so the user sees two.
2. **`android.priority = HIGH`.** Only high-priority FCM is delivered at once in
   Doze and lets the app start the pinned foreground service from the
   background (Android 12+). Normal priority is the Admin SDK default for
   data-only messages.
3. **Short `ttl`** (for example 300 s). A "LIVE NOW" push that arrives an hour
   late is wrong. Use `0s` if you do not want it queued at all.
4. Do not set `android.notification.channel_id` / `sound` (no `notification`).
5. All `data` values must be strings.

### 2.2 Upcoming ("TODAY", silent card)

Same as above with `"state": "upcoming"` and `end_time` = start time.

### 2.3 End

```json
{
  "message": {
    "token": "<fcm token>",
    "data": { "type": "speed_collaboration_ended", "event_id": "4512" },
    "android": { "priority": "HIGH", "ttl": "60s" }
  }
}
```

### 2.4 Things the server cannot fix (tell the user)

* Samsung "Sleeping apps / Deep sleeping apps" and battery "Restricted" stop
  all pushes. The user must set the app to *Unrestricted* and remove it from
  the sleeping lists.
* *Force stop* from Settings blocks every push until the app is opened once.
  A normal swipe from Recents is fine.
* Do Not Disturb / silent mode mutes the channel sound by design.

---

## 3. iOS

### 3.1 Why a silent (data-only) push is useless here

When the user swipes the app away iOS does **not** wake it for
`content-available` pushes. The Dart background handler never runs, so nothing
can be built locally. Everything must be visible to the OS on its own.

### 3.2 Alert push with sound (works terminated, iOS 15+)

Through FCM HTTP v1. Send this as a **separate message to iOS tokens only**: it
has a `notification` block, which must never go to Android (see 2.1).

```json
{
  "message": {
    "token": "<fcm token>",
    "notification": { "title": "LIVE NOW · Founders Speed Networking",
                      "body": "Speed Networking is live! Join 1-on-1 collaboration now." },
    "data": {
      "type": "speed_collaboration_live",
      "event_id": "4512",
      "event_title": "Founders Speed Networking",
      "end_time": "2026-12-21T15:30:00Z",
      "state": "live"
    },
    "apns": {
      "headers": { "apns-push-type": "alert", "apns-priority": "10" },
      "payload": {
        "aps": {
          "sound": "speed_networking_started.wav",
          "interruption-level": "time-sensitive",
          "thread-id": "speed-networking",
          "mutable-content": 1
        }
      }
    }
  }
}
```

* The sound file `speed_networking_started.wav` (2.7 s, PCM, under the 30 s
  iOS limit) is already inside the app bundle.
* `apns-priority` must be `10` (5 is delayed).
* `time-sensitive` only breaks through Focus/Scheduled Summary if the app has the
  *Time Sensitive Notifications* capability (see 3.5).
* This notification is a normal one: it is **not** sticky. iOS has no sticky
  notifications.

### 3.3 Live Activity push-to-start (the pinned card, iOS 17.2+)

FCM cannot be relied on for this: it does not let you choose the
`liveactivity` push type or the `<bundle>.push-type.liveactivity` topic. Call
APNs directly (HTTP/2, same `.p8` auth key as other pushes).

Request:

```
POST https://api.push.apple.com/3/device/<live_activity_push_to_start_token>
        (sandbox: https://api.sandbox.push.apple.com/3/device/...)
apns-push-type: liveactivity
apns-topic: com.brapps.pgu.push-type.liveactivity     (dev app: com.brapps.pgu.dev.push-type.liveactivity)
apns-priority: 10
authorization: bearer <jwt>
```

Body (names are exact: they must match the Swift types
`SpeedCollaborationActivityAttributes` and its `ContentState`):

```json
{
  "aps": {
    "timestamp": 1797000000,
    "event": "start",
    "attributes-type": "SpeedCollaborationActivityAttributes",
    "attributes": {
      "eventId": "4512",
      "eventTitle": "Founders Speed Networking",
      "deepLinkUrl": "peersunity://speed-collaboration?event_id=4512"
    },
    "content-state": {
      "statusText": "LIVE NOW",
      "endTimeEpochSeconds": 1797003600,
      "participantsCount": 0,
      "isEnded": false,
      "isLive": true,
      "isRegistered": true
    },
    "stale-date": 1797003600,
    "alert": {
      "title": "LIVE NOW",
      "body": "Founders Speed Networking is live. Join now.",
      "sound": "speed_networking_started.wav"
    }
  }
}
```

* `timestamp`, `stale-date`, `endTimeEpochSeconds` are Unix **seconds**.
* `endTimeEpochSeconds` is required; the other `content-state` keys default if
  omitted.
* `alert` is what makes the phone play the sound and light the screen. Without
  it the activity appears silently.
* The sound goes **inside `alert`** (`alert.sound`), not at `aps.sound`.
* If you send both 3.2 and 3.3 the user hears the sound twice (this is what the backend does today). Either keep 3.2 for the sound and send 3.3 without the `alert` block (the card then appears silently), or send 3.3 with `alert.sound` only to users that have a push-to-start token. For users that
  have a push-to-start token, send 3.3 only; for the rest send 3.2.
* Only iOS 17.2+ devices that opened the app at least once and have Live
  Activities enabled (Settings > Peers > Live Activities) produce a token.

### 3.4 Update / end of the activity

Use the **activity update token** (`live_activity_token`, per event):

```
POST https://api.push.apple.com/3/device/<live_activity_token>
apns-push-type: liveactivity
apns-topic: com.brapps.pgu.push-type.liveactivity
apns-priority: 10
```
```json
{ "aps": { "timestamp": 1797003600, "event": "end", "dismissal-date": 1797003600,
           "content-state": { "statusText": "ENDED", "endTimeEpochSeconds": 1797003600,
                              "participantsCount": 0, "isEnded": true, "isLive": false } } }
```

The app now listens for activities that iOS itself started from a push and
uploads their update token (`activity_update`), but iOS only gives the app
background time for that at its own discretion. Always also set `stale-date`
on the start push so a card that never receives an `end` still turns stale.

### 3.5 Xcode capability (manual, one time)

Add **Time Sensitive Notifications** to the Runner target (Signing &
Capabilities) so `interruption-level: time-sensitive` is honoured. The
entitlement file is intentionally not edited by script because it needs a
re-generated provisioning profile.

### 3.6 Environment

`Runner.entitlements` uses `aps-environment = production`. Xcode swaps it to
development for debug builds installed from Xcode, so a debug/dev build needs
the **sandbox** APNs host and sandbox tokens; TestFlight/App Store builds use
production.

---

## 4. What the app does now (for reference)

* Android: the native FCM receiver shows the pinned notification with sound,
  also when terminated. A phone-side alarm fires at the event start time as a
  backup (needs only that the user opened the app before the event).
* iOS: a scheduled local alert with the start sound fires at the start time as a
  backup; the app uploads push-to-start and activity tokens.

---

## 5. Test plan

### Android (Samsung SM-A528B, Android 14)

1. Install the dev build, open the app, log in, allow notifications.
2. Settings > Battery > Background usage limits: make sure Peers is not in
   *Sleeping apps / Deep sleeping apps*; set battery to *Unrestricted*.
3. Check the sound mode is not Silent/Do Not Disturb and the media/notification
   volume is up.
4. Open the app once so it knows today's event, then **swipe it from Recents**
   (do not use Force stop).
5. Server test A (push): send the payload in 2.1. Expected: sound + heads-up,
   pinned "LIVE NOW" notification with countdown that cannot be swiped away.
6. Server test B (no push): schedule an event that starts in 3 minutes, open the
   app, swipe it away, wait. Expected: at start time the same sound and pinned
   notification (exact if "Alarms & reminders" is allowed, a few minutes late if not).
7. Send the end payload (2.3). Expected: the notification disappears.
8. Repeat with the "upcoming" push first (silent card), then the live push:
   expected sound at the moment it turns LIVE.
9. Debug aid: `adb logcat -d | findstr /i "SpeedCollab"`; and
   `adb shell dumpsys notification --noredact | findstr 904201` should show
   channel `peers_speed_collab_live_channel_v2` right after the live push.

### iPhone (real device, iOS 17.2+ for the pinned card)

1. Install, log in, allow notifications and Live Activities
   (Settings > Peers Global).
2. Open the app for a minute (so the push-to-start token is uploaded; ask the
   backend to confirm they stored it), then **swipe it away**.
3. Send the alert push (3.2). Expected: banner + start sound.
4. Send the push-to-start (3.3). Expected: Live Activity on the Lock Screen and
   Dynamic Island + sound.
5. Send the end push (3.4). Expected: the activity disappears.
6. iOS 16.x / older: only step 3 is possible (no pinned card from a terminated app).

---

## 6. Backend status (unity-app-new, changes made but not yet run)

* `SpeedNetworkingEventObserver` (new): pushes "live" / "ended" when the event status changes
  through any code path (lobby open after start time, `nextRound()`, lazy "ended" checks), after the
  HTTP response is sent. Only events with a `scheduled_start_time` trigger the "live" push.
* `SpeedCollaborationLivePushService`: one push round per event and kind (cache lock, released if
  every send failed); Android `ttl` 600 s (start) / 3600 s (end); Live Activity start has
  `stale-date`, `isRegistered: true`, and no alert (the FCM alert plays the sound once).
* `FcmService`: optional `ttl` for data-only pushes; `interruption-level: time-sensitive` on the
  iOS Speed Networking alert only.

## 7. "TODAY" card when the app is closed (added)

Backend: command `speed-networking:push-upcoming` (every minute, in background) sends, once per
event, when the upcoming window opens (same rule as the sticky API: start of the event day, or
`SPEED_NETWORKING_STICKY_SHOW_FROM_TIME`, or `..._LEAD_MINUTES` before the start):

* Android: data-only FCM `type=speed_collaboration_live`, `state=upcoming`, `is_live=false`,
  `is_registered` per user, `end_time` = the START time. Pinned silently, Register/Registered button.
* iOS 17.2+: Live Activity push-to-start with `statusText: TODAY`, `isLive: false`, no alert.
  At live time the LIVE push creates a new card; the app ends the older card of the same event.

Settings: `SPEED_NETWORKING_UPCOMING_PUSH_ENABLED` (kill switch) and
`SPEED_NETWORKING_UPCOMING_PUSH_AUDIENCE` = `all` (default, everyone who can see the event) or
`registered`. Tip: set `SPEED_NETWORKING_STICKY_SHOW_FROM_TIME=08:00` so the card is not pushed at midnight.
Known limit: if an event is cancelled or never starts, the pinned TODAY card stays on phones with
a closed app until the app is opened once.
