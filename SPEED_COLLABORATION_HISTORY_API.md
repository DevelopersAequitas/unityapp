# Speed Collaboration History — Backend API Changes

**For:** Backend team (`unity-app-new`, `SpeedNetworkingApiController@history`)
**From:** Mobile team (`unity_app`)
**Priority:** High — the History screen is slow for every user with past sessions.

---

## 1. Problem

Opening **Speed Collaboration History** in the app currently triggers one `GET /speed-networking/history` call **plus one `GET /speed-networking/events/{eventId}/summary` call per past event**, because the history items do not include the per-event counts (peers met, lives impacted, coins). A user with 20 past events causes 20+ extra requests before the screen can show totals.

From a real device log (dev):

```
GET /speed-networking/history?page=1&per_page=25        200
GET /speed-networking/active-event                       200
GET /speed-networking/events/1c551255-…/summary          200
GET /speed-networking/events/b2973953-…/summary          200
… 9 more /summary calls …
GET /speed-networking/events/c589b398-…/summary          404  "Speed Collaboration event not found."
GET /speed-networking/events/abf2062e-…/summary          404
… 6 more 404s …
```

The 404s are events that were deleted on the server.

### 1.1 Status on dev (verified 30 Nov 2026)

`GET /speed-networking/history` on `devunity` already returns the format in section 3: `meta`, `totals`, and per-item `summary` counts. With it, the app makes **one** request and **no** `/summary` calls.

Checked with a dev account: `/history` returned 1 event (`test 8`, 2 peers met). The 10 older events that used to appear in the app all return `/summary` with **0 peers met**, so the server is correct to leave them out. The app had been showing them from sessions recorded locally on the phone; it now trusts the server whenever `/history` succeeds.

## 2. What the app does now (already shipped on our side)

- History screen makes **one** request for page 1 and shows the list immediately.
- Infinite scroll requests `page=2, 3, …` with `per_page=15`.
- If an item has **no counts**, the app loads that event's `/summary` lazily in the background (max 3 in parallel) and fills the card in. Events whose `/summary` returns **404** are removed from the list.
- When `/history` succeeds it is the source of truth. Sessions cached on the phone are used only offline.
- If the response includes a `totals` object, the "All-time summary" card uses it. Without it, the app can only sum the pages loaded so far, which is wrong once there is more than one page.

As soon as the backend returns the counts inline (section 3), the app makes **zero** `/summary` calls on this screen — no app release needed, it already reads these fields.

---

## 3. Required changes to `GET /speed-networking/history`

### 3.1 Request

```
GET /api/v1/speed-networking/history?page=1&per_page=15
Authorization: Bearer <token>
```

| Param      | Type | Default | Notes                         |
|------------|------|---------|-------------------------------|
| `page`     | int  | 1       | 1-based                       |
| `per_page` | int  | 15      | Clamp to max 50               |

### 3.2 Which events to return

- **All** events the **current user participated in** (has at least one match row as `user_a_id` or `user_b_id`).
- Only **completed / ended** events (`status` completed, or `actual_end_time` not null). The live event is not history.
- **Exclude deleted or cancelled events.** The app must never receive an event whose `/summary` would return 404.
- Order: newest first (`actual_end_time` desc, fallback `scheduled_start_time` desc).

### 3.3 Each item must include its summary counts inline

Same field names and same rules as `GET /speed-networking/events/{eventId}/summary`, so the two endpoints always agree:

| Field                              | Type   | Meaning |
|------------------------------------|--------|---------|
| `event_id`                         | uuid   | Event id (used to open `/summary` on tap) |
| `title`                            | string | Event title |
| `status`                           | string | `completed` |
| `scheduled_start_time`             | ISO-8601 UTC | Shown as the card date |
| `actual_end_time`                  | ISO-8601 UTC, nullable | |
| `summary.peers_met_count`          | int    | Peers the user actually met (same filtering as `/summary`: skipped-before-call and blocked peers excluded) |
| `summary.qualifying_peers_count`   | int    | Meetings with call duration **≥ 120 s** (these log a P2P meeting) |
| `summary.life_impact_earned`       | int    | Lives impacted earned in this event |
| `summary.coins_earned`             | int    | Coins earned in this event (currently 3,000 per qualifying meeting) |
| `summary.total_interactions_count` | int    | Optional, same as `/summary` |

Do **not** include `interacted_peers` in the list — it makes the payload heavy and the app loads the full peer list from `/summary` only when the user taps an event.

### 3.4 Pagination meta (standard Laravel paginator)

```json
"meta": { "current_page": 1, "last_page": 4, "per_page": 15, "total": 52 }
```

The app also accepts the paginator nested in `data` (`data.data`, `data.current_page`, `data.last_page`) or a boolean `meta.has_more`. Please pick one and keep it stable.

### 3.5 All-time totals for the user

Top-level `totals`, computed over **all** of the user's history (not just this page). Return it on every page (or at least on page 1).

| Field                 | Type | Meaning |
|-----------------------|------|---------|
| `sessions_count`      | int  | Number of history events (= `meta.total`) |
| `peers_met_count`     | int  | Sum of `peers_met_count` over all events |
| `life_impact_earned`  | int  | Sum over all events |
| `coins_earned`        | int  | Sum over all events |

### 3.6 Example response

```json
{
  "status": "success",
  "message": "Speed Collaboration history fetched.",
  "data": [
    {
      "event_id": "1c551255-5711-461f-9458-6510f0dbadcf",
      "title": "Founders Collaboration Night",
      "status": "completed",
      "scheduled_start_time": "2026-11-28T13:30:00Z",
      "actual_end_time": "2026-11-28T14:32:10Z",
      "summary": {
        "peers_met_count": 4,
        "qualifying_peers_count": 3,
        "life_impact_earned": 3,
        "coins_earned": 9000,
        "total_interactions_count": 4
      }
    }
  ],
  "meta": { "current_page": 1, "last_page": 4, "per_page": 15, "total": 52 },
  "totals": {
    "sessions_count": 52,
    "peers_met_count": 188,
    "life_impact_earned": 140,
    "coins_earned": 420000
  }
}
```

Empty history: `"data": []`, `meta.total: 0`, all totals `0`, HTTP 200 (not 404).

---

## 4. Implementation notes

- Compute the per-event counts in **one query** with aggregates over `speed_networking_matches` grouped by `event_id` (e.g. `withCount` / conditional `SUM(CASE WHEN duration_seconds >= 120 …)`), joined to the paginated events. No per-event service calls in a loop.
- Reuse the exact filtering already used by `getSessionSummary()` (skips, blocks, matches that never reached `in_call`) — counts on the History card must equal the counts on the event's summary screen.
- `totals` can be a second aggregate query over the same filtered match set (no pagination).
- Suggested indexes if missing: `speed_networking_matches(user_a_id, event_id)`, `speed_networking_matches(user_b_id, event_id)`, `speed_networking_events(status, actual_end_time)`.
- Target: p95 < 300 ms for a user with 100 past events.

## 5. Related: `/summary` for deleted events

`GET /speed-networking/events/{id}/summary` returning **404** for a deleted event is fine and the app now handles it. The fix is to stop listing such events in `/history` (section 3.2).

## 6. Acceptance checklist

- [ ] For a user with N past sessions with meetings, `meta.total == N` and paging through returns all N.
- [ ] `/history?page=1&per_page=15` returns at most 15 items, newest first, with `meta` and `totals`.
- [ ] Every item has `summary.peers_met_count`, `qualifying_peers_count`, `life_impact_earned`, `coins_earned`.
- [ ] For any event, these counts equal the same fields from `/events/{id}/summary`.
- [ ] Deleted / cancelled / live events are not listed.
- [ ] Last page: `current_page == last_page`; requesting beyond it returns `data: []`.
- [ ] `totals` equal the sum over all pages.
- [ ] New user with no history: 200 with empty `data` and zero totals.
- [ ] Opening History in the app shows **one** `/history` request and **no** `/summary` requests in the logs.
