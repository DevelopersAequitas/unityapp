# Peers Activity: Backend Specification (Today, Tasks, Notes, Calendar, Milestones, Goals, Vision)

Source design: `docs/Peers-Activity.drawio` (V2), pages 3 to 19 and the "safe first release" note on page 21.
Client code: `lib/features/activity_planner/`, `lib/features/planner_notes/`, `lib/features/planner_calendar/`, `lib/features/planner_milestones/`, `lib/features/planner_goals/`, `lib/features/planner_vision/`. This document is the contract that code already calls. **None of these endpoints exist yet**, so until they are built the Peers Activity screens show their error state. Nothing in the client uses mock data.

## 1. Scope

| In phase 1 | Not in phase 1 (see section 9) |
|---|---|
| Today agenda (overdue, all day, scheduled) | Server-side Google Calendar sync (not needed, see section 4.8) |
| Tasks: create, edit, list, complete, reopen, cancel, delete | Subtasks, repeat, attachments, links and tags |
| Priority, status, due date, optional time or all day | Sharing and assigning to other members |
| Reminder offsets (stored and delivered by the backend) | Sharing a milestone or goal with other members |
| Private people links (existing Peers members) | Automatic counting from deals and referrals (section 10), manual check-ins work first |
| Notes: private, meeting template, action items that become tasks (section 4.7) | Note files and voice notes |
| Calendar: month view and day agenda of Peers tasks (section 4.8) | Writing events to Google Calendar |

## 2. Conventions (match existing endpoints)

* Base URL: the existing API base (`/api/v1`). Auth: the existing bearer token. Every endpoint below is **owner-only**.
* Success body: `{ "data": <payload> }`. The client also accepts the payload at the top level, but use `data`.
* Error body: the client shows the first of `errors.<field>[0]`, then `message`, then `error`. Use `422` with `{ "message": "...", "errors": { "title": ["Add a title to save"] } }` for validation.
* Other tasks' ids, and ids that belong to another member, return `404`, never `403`, so ids cannot be probed.
* Timestamps are ISO 8601 in UTC with `Z` (for example `2027-01-15T08:30:00Z`). All-day dates are plain `YYYY-MM-DD` in the member's local calendar and are never converted.
* The client sends `utc_offset_minutes` (for example `330` for IST) on writes and on `GET /planner/today`. Use it to decide what "today" means. Do not assume a server time zone.
* The existing membership and paywall layer (`/me/activity-limits`, a `403` with a limit body) is handled by the client generically. **Decision needed:** does Peers Activity count against a plan limit? The design does not say, so the safe default is no limit.

## 3. Task object

```json
{
  "id": "tsk_123",
  "title": "Send quotation",
  "description": "Include both pricing options",
  "is_all_day": false,
  "due_at": "2027-01-15T08:30:00Z",
  "due_date": null,
  "priority": "high",
  "status": "todo",
  "reminder_offsets_minutes": [10, 60],
  "people": [
    { "id": "usr_9", "name": "Rajesh Patel", "company": "ABC Industries", "photo_url": "https://..." }
  ],
  "completed_at": null,
  "created_at": "2027-01-10T05:00:00Z",
  "updated_at": "2027-01-10T05:00:00Z"
}
```

| Field | Rules |
|---|---|
| `title` | Required, trimmed, 1 to 200 characters. |
| `description` | Optional, up to 5,000 characters. `null` clears it. |
| `is_all_day` | `true` means use `due_date` and leave `due_at` null. `false` means use `due_at` and leave `due_date` null. With no due date at all, both are null and `is_all_day` is `false`. |
| `priority` | `low`, `medium` (default), `high`. |
| `status` | `todo` (default), `in_progress`, `waiting`, `completed`, `cancelled`. Open means `todo`, `in_progress` or `waiting`. |
| `reminder_offsets_minutes` | Integers 0 to 10,080, unique, at most 5. Allowed only when a due date exists; reject with `422` otherwise. The client currently offers 0, 10, 30, 60 and 1440. |
| `people` | Response only. Written through `person_ids`. |
| `completed_at` | Set when status becomes `completed`; cleared on any other status. |

**Overdue is not stored.** It is computed: an open timed task is overdue once `due_at` has passed. An open all-day task is overdue once its `due_date` has ended in the member's local time.

## 4. Endpoints

### 4.1 `GET /planner/today?date=YYYY-MM-DD&utc_offset_minutes=330`

Returns one day for the member. `date` is the member's local date.

```json
{
  "data": {
    "date": "2027-01-15",
    "overdue":  [ /* task objects */ ],
    "all_day":  [ /* task objects */ ],
    "timed":    [ /* task objects */ ]
  }
}
```

* `overdue`: open tasks that are overdue as of now (see section 3), including today's timed tasks whose time has already passed. Sorted by due moment, oldest first.
* `all_day`: tasks with `due_date = date`, any status except `cancelled`. Sorted by priority (high first), then `created_at`.
* `timed`: tasks with `due_at` inside the member's local `date`, that are not already in `overdue`, any status except `cancelled`. Sorted by `due_at`.
* A task appears in exactly one list. An empty day returns three empty arrays.

### 4.2 `GET /planner/tasks?status=open|completed|all&page=1&per_page=20`

```json
{
  "data": {
    "items": [ /* task objects */ ],
    "pagination": { "page": 1, "per_page": 20, "total": 42, "total_pages": 3 }
  }
}
```

* `open`: open tasks, due date ascending with tasks that have no due date last. `completed`: `completed` only, newest `completed_at` first. `all`: everything including `cancelled`, newest `updated_at` first.
* The client reads only `items`, `pagination.page` and `pagination.total_pages`.

### 4.3 `POST /planner/tasks` (returns `201` with the task in `data`)

Request body. Only `title` is required; omitted fields take the defaults above.

```json
{
  "title": "Send quotation",
  "description": "Include both pricing options",
  "is_all_day": false,
  "due_at": "2027-01-15T08:30:00Z",
  "due_date": null,
  "priority": "high",
  "status": "todo",
  "reminder_offsets_minutes": [10, 60],
  "person_ids": ["usr_9"],
  "utc_offset_minutes": 330
}
```

* `person_ids`: up to 20 existing members. Unknown ids return `422`. Linking is **private and creates no notification, invitation or connection** (design page 7).
* `utc_offset_minutes`: integer from -840 to 840. Needed to compute all-day reminders and "today".

### 4.4 `PATCH /planner/tasks/{id}`

The editor sends the full set of editable fields on every save. Apply every field present in the body. A key sent as `null` clears that field (`description`, `due_at`, `due_date`). `person_ids` replaces the whole link set. Returns `200` with the task. Changing the due date, the all-day flag or the reminder offsets re-plans reminders (section 5).

### 4.5 `PATCH /planner/tasks/{id}/status`

Body `{ "status": "completed" }`. Returns `200` with the updated task. Moving to `completed` sets `completed_at`; moving to any other status clears it. Moving to `completed` or `cancelled` cancels pending reminders; reopening re-plans reminders that are still in the future.

### 4.6 `DELETE /planner/tasks/{id}`

Returns `204` (or `200`). Soft delete is recommended. Pending reminders are cancelled and the task disappears from every list.

## 4.7 Notes

Private to the member. Never shared, never visible to a linked person.

* `GET /planner/notes?filter=all|pinned&q=&page=1&per_page=20` returns `data.items[]` and `data.pagination { page, total_pages, total }`. Pinned notes first, then newest `updated_at`. `q` matches title, body and linked person name.
* `POST /planner/notes` returns `201` with the note in `data`. `PATCH /planner/notes/{id}` replaces title, template, body, pin, people and action items. `DELETE /planner/notes/{id}` returns `204` and **keeps** tasks already created from its items.
* Note object: `id`, `title` (required), `template` (`general` or `meeting`), `body`, `is_pinned`, `people[]` (same shape as tasks), `action_items[] { id, text, is_done, task_id|null }`, `updated_at` (UTC ISO).
* In a request, `people` is a list of member ids (`person_ids`) and `action_items` is a list. An item **without** `id` is new. An item with an `id` that is missing from the list is removed. Blank items are dropped by the client.
* `POST /planner/notes/{noteId}/action-items/{itemId}/task` creates a task titled with the item text and returns `201` with the **task** (same shape as section 3). It stores `task_id` on the item. Calling it twice returns `409`. When the linked task is completed the item becomes `is_done: true`; reopening the task unchecks it.
* A note references only members the caller can already see through `/peers`. Unknown ids return `422`.

## 4.8 Calendar

Google events are read **on the device** with the phone's calendar database (package `device_calendar_plus`, Android Calendar Provider and iOS EventKit). The backend does not talk to Google, stores no Google tokens, and receives no device events. Consequences for the backend:

* No Google OAuth client, no Calendar scope, and no Google sensitive-scope verification are needed.
* Do **not** add any endpoint that accepts calendar events from the app. Treat any such request as a privacy bug.
* The only calendar endpoint is for Peers tasks: `GET /planner/calendar?from=YYYY-MM-DD&to=YYYY-MM-DD&utc_offset_minutes=330` (`to` exclusive). It returns `data.items[]`: `id`, `title`, `is_all_day`, and either `start_date`/`end_date` (plain dates, `end_date` inclusive) for all-day tasks or `start_at`/`end_at` (UTC ISO) for timed tasks. Use `end_at = start_at` when the task has no duration. Tasks with no due date, and cancelled tasks, are not returned. Completed tasks are returned.
* Maximum range: 62 days, otherwise `422`.

Client-side behaviour worth knowing when testing: connecting asks the OS for calendar permission; the member's calendar choices and on/off flag are saved on the phone only and cleared at logout; if permission is refused or a read fails, Peers tasks still show. A device with no Google account added to the phone shows no Google events (the screen says so).

## 4.9 Milestones (design page 9)

Namespace `/planner/milestones`. **Do not reuse `/milestones`**, the coin and badge feature. Owner-only, private.

* `GET /planner/milestones?view=key_dates|achievements|anniversaries&page=1&per_page=20` returns `data.items[]` and `data.pagination`. `key_dates`: open milestones, soonest `target_date` first (overdue ones included, flagged by the client from the date). `achievements`: achieved, newest `achieved_on` first. `anniversaries`: achieved milestones with `has_anniversary`, soonest `next_anniversary` first.
* Milestone object: `id`, `title`, `category` (`business`), `target_date`, `original_target_date` (set once on create, never changed), `status` (`open` or `achieved`), `goal { id, name }|null`, `person` (same shape as task people)`|null`, `reminder_days_before[]` (for example `[7, 1]`), `tasks[] { id, title, is_done }`, `has_anniversary`, `next_anniversary|null`, `achieved_on|null`, `evidence { url, name }|null`.
* `POST /planner/milestones` (`201`) body: `title` (required), `category`, `target_date` (required), `goal_id`, `person_id`, `reminder_days_before[]`, `has_anniversary`. `PATCH /planner/milestones/{id}` takes the same fields. `DELETE` returns `204` and **keeps** linked tasks.
* `POST /planner/milestones/{id}/tasks` body `{ "title" }` creates a normal task (section 3) linked to the milestone and returns `201` with the **task**. Tasks are listed in the milestone as `tasks[]`; completing the task flips `is_done`. **Completing every task never changes `status`.** Only the achieve call does (page 9: finishing tasks does not confirm the outcome).
* `POST /planner/milestones/{id}/reschedule` body `{ "target_date" }` returns the milestone. Keeps `original_target_date`. Also re-plans reminders.
* `POST /planner/milestones/{id}/achieve` body `{ "achieved_on", "evidence": { "url", "name" }|omitted, "has_anniversary" }` returns the milestone with `status: achieved`. `achieved_on` may differ from `target_date`; both stay. When `has_anniversary` is true set `next_anniversary` to the next yearly date. The proof file is uploaded first with the existing `POST /files/upload` and the returned URL is passed here.
* Reminders: for each `reminder_days_before` value send a push at 09:00 local on `target_date - n days` (same default as section 5). Skip when achieved. Payload `type: "planner_milestone_reminder"`, `milestone_id`. Overdue: the client flags `status: open` with a past `target_date` and offers rescheduling; no push is required.
* Appears in Today: **not required in this phase.** The design lists milestones under Today only through reminders.

## 4.10 Goals (design pages 15 to 19)

Private to the owner. `visibility` is always `private` in this phase.

**Goal object:** `id`, `name`, `category` (`sales`, `networking`, `referrals`, `collections`, `expansion`, `custom`), `measure` (preset key: `deal_value`, `new_customers`, `connections`, `one_to_ones`, `referrals_given`, `referrals_received`, `outstanding_balance`, `open_branch`, `custom`), `target_type` (`currency`, `count`, `percentage`, `reduction`, `yes_no`, `task_completion`, `frequency`), `currency` (`INR`), `baseline_value`, `target_value`, `current_value`, `period_start`, `period_end` (dates), `tracking_mode` (`manual`, `automatic`, `hybrid`), `source` (`none`, `deals_received`, `referrals_given`, `referrals_received`, `connections`, `one_to_ones`, `tasks_completed`), `status` (`on_track`, `at_risk`, `achieved`, `closed`), `check_in { weekday 1..7 (Monday=1), minutes_after_midnight, utc_offset_minutes }|null`, `parent_goal { id, name }|null`, `last_update` (short text, for example "Updated today"), `next_action|null`, `achieved_on|null`, `linked_tasks[]`, `linked_notes[]`, `linked_milestones[]` (each `{ id, title|name, subtitle? }`), `history[] { at, previous_target, previous_period_end, reason }`.

**The server owns `current_value` and `status`.** The client only displays them, and derives from them: progress (`(current - baseline) / (target - baseline)`, reversed for `reduction`, 0 or 1 for `yes_no`), expected pace (days elapsed / total days), days left, remaining and "required per day". Do not send those. Examples from page 16, 18 that the client reproduces: 10,00,000 of 25,00,000 = 40%; 8 of 30 = 27%; 60 to 90 at 75 = 50%; reduction 100 to 0 at 50 = 50%; 12 of 20 = 60%; 2 of 3 = 67%. A `frequency` goal compares `current_value` (this week's count) with `target_value` (the weekly target).

* `GET /planner/goals?filter=active|achieved|all&page=1&per_page=20` returns `data.items[]` and `data.pagination`. `active` is `on_track` plus `at_risk`; `achieved` is `achieved`; `all` includes `closed`.
* `POST /planner/goals` (`201`) body: `name`, `category`, `measure`, `target_type`, `currency`, `baseline_value`, `target_value`, `period_start`, `period_end`, `tracking_mode`, `source`, `visibility`, `check_in|null`, `task_ids[]`, `note_ids[]`, `milestone_ids[]`, `parent_goal_id|null`, `priority_id|null`. Validation (`422`): name required; `target_value != baseline_value` unless `yes_no`; `period_end >= period_start`; `source` must fit `measure` (for example `deal_value` requires `deals_received` when `tracking_mode` is not `manual`); linked ids must belong to the caller. When `priority_id` is set, store `goal_id` on that vision priority (section 4.11).
* `GET /planner/goals/{id}`; `PATCH /planner/goals/{id}` same body. Editing the target through PATCH is allowed for fixing typos; **changing the plan with a reason goes through reviews** and writes `history`. `DELETE` returns `204`, deletes its check-ins, keeps tasks and notes.
* `GET /planner/goals/{id}/check-ins?page=` and `GET /planner/check-ins?page=` (all goals, newest first) return `data.items[] { id, goal { id, name }, date, value, reference|null, note|null, source (manual or automatic) }`.
* `POST /planner/goals/{id}/check-ins` body `{ "value", "date", "reference|null", "note|null" }` returns `201` with `{ "check_in": {...}, "possible_match": { "deal_id", "label" }|null, "goal": {...} }` (`goal` optional). Meaning of `value` by type: `currency`, `count`, `task_completion`, `frequency` **add** to `current_value`; `percentage`, `reduction` **set** `current_value`; `yes_no` sets 1 for done. `date` may not be in the future or before `period_start`.
* **Hybrid matching (page 17):** when `tracking_mode` is `hybrid` and the entry resembles an eligible Peers deal not yet counted (same amount within the period, or the same `reference` as a deal ID), return `possible_match`. The client asks the owner. `POST /planner/goals/{id}/check-ins/{checkInId}/match` body `{ "deal_id": "..." | null }` returns the goal. With a deal id: link, **keep one contribution** (do not add the deal on top), keep the manual entry in history. With `null`: keep separate.
* **Counting rules (page 17):** an automatic or hybrid goal counts each deal **once by deal ID**. If a deal amount is corrected, recalculate `current_value` and keep an audit row. Only deals inside `period_start..period_end` count. Duplicate check-ins with the same `reference` on the same goal return `409`.
* `POST /planner/goals/{id}/reviews` (page 19) body `{ "decision": "keep|adjust|close", "helped", "blocked", "next_action", "new_target_value"?, "new_period_end"?, "reason" }` returns the goal. `adjust` requires `reason` and at least one of the new values (`422` otherwise); push the previous target and end date into `history` **before** changing them; never rewrite old check-ins. `close` sets `status: closed`. `helped` and `blocked` are private reflections stored only for the owner. `next_action` free text is stored; the client may separately create a task.
* `POST /planner/goals/{id}/achievement` body `{ "audience": "self|family|friends|team", "share": false }` returns the goal (`status: achieved`, `achieved_on` set). Saved to the owner's timeline. Default private. `share: true` with an audience other than `self` is the preview-and-confirm flow done on the client; **sharing delivery is undefined in the design** (open decision 8), so for now accept and store the audience, and deliver nothing.
* Status thresholds are decided by the server (open decision 4). The client shows the status string only.
* Goals appear in Today ("Today opens the scheduled check-in", page 19): see section 4.12.

## 4.11 Vision board and guided plan (design pages 10 to 14)

Optional and entirely private. All endpoints under `/planner/vision`, owner-only. Answers are plain strings keyed by the field names below, so the client can add questions without a backend release; store them as JSON and return exactly what was sent. Unknown keys are kept.

* `GET /planner/vision/overview` returns `{ has_profile, timeline_count, lesson_count, idea_count, priority_count }`.
* About me: `GET /planner/vision/profile` returns the object (`{}` when none yet) and `PUT /planner/vision/profile` upserts. Keys: `one_word`, `mission`, `next_chapter`.
* Timeline: `GET /planner/vision/timeline` returns `data.items[]`; `POST`, `PATCH /{id}`, `DELETE /{id}`. Keys: `period` (required), `milestone`, `achievement`, `obstacle`, `influence`, `energy` (`Low`, `Medium`, `High`, `Very high`).
* Lessons: `/planner/vision/lessons` same verbs. Keys: `proud_moment` (required), `lesson`, `would_change`, `next_step`. Only `next_step` can become a goal, and only when the member taps "Draft a goal"; the lesson itself is never copied.
* Ideas: `/planner/vision/ideas` same verbs. Keys: `title` (required), `outcome`, `year` (`1` to `10`, required). Every entry object is `{ id, ...keys }`, with each key a string. Deleting an idea that holds a priority slot also frees the slot.
* `GET /planner/vision/board` returns `{ ideas[], priorities[] }`. `priorities[]` item: `{ id, slot (1..4), idea { id, title }, first_step, smart{}, purpose{}, obstacles{}, next_action{}, goal_id|null, task_id|null }`.
* `POST /planner/vision/priorities` body `{ "idea_id", "slot", "first_step" }` returns the board. **Replace, never reject:** if the slot is taken, move the old priority out (keep the idea on the board). `first_step` is required (`422`) when the idea's `year` is greater than 1 (page 12: "first step for later ambitions"). At most four priorities.
* `DELETE /planner/vision/priorities/{id}` frees the slot and returns the board.
* `PATCH /planner/vision/priorities/{id}` body `{ "<section>": { ...keys } }` where section is one of:
  * `smart`: `specific`, `measurable`, `achievable`, `relevant`, `time_bound` (page 13)
  * `purpose`: `why_now`, `knowledge_gap`, `skill`, `person_to_be`, `behaviour` (page 14)
  * `obstacles`: `internal`, `external`, `main_constraint`, `countermeasure`, `support`, `private_note` (page 14; `private_note` is never returned to anyone else, ever)
  * `next_action`: `task_title`, `due_at` (UTC ISO), `milestone`, `repeat_practice`, `progress_rule`
  Returns the full priority. Saving one section never clears the others.
* `POST /planner/vision/priorities/{id}/next-action/task` body `{ "add_to_today": bool, "utc_offset_minutes" }` creates a normal task (section 3) from `next_action` (title from `task_title`, due from `due_at`; `add_to_today` with no due date sets due today as an all-day task using the offset), stores `task_id`, and returns the priority. Calling again returns `409`.
* The annual progress rule (page 13: "count each deal once") is the goal counting rule in section 4.10, not a vision rule.

## 4.12 Today additions (page 19)

`GET /planner/today` may return a fourth list, **optional so the existing client keeps working until it ships**: `data.reviews[] { goal { id, name }, due_at (UTC ISO), kind: "check_in" }`. Include a goal when its `check_in` slot (weekday plus minutes in the goal's `utc_offset_minutes`) falls on the requested date and `status` is open. The client does not read this list yet; wire it before enabling the server-side addition so nothing fails to parse. Weekly goal check-in reminders use push `type: "planner_goal_checkin"`, `goal_id`.

## 5. Reminders

The client **does not schedule anything on the device**. It only stores offsets. Delivery is the backend's job, through the existing push channel.

* Reminder moment = due moment minus offset.
* For a timed task the due moment is `due_at`. For an all-day task it is **09:00 local time on `due_date`** (`due_date` at 09:00 minus `utc_offset_minutes`). Confirm this default with product.
* Do not send reminders for tasks that are `completed`, `cancelled` or deleted, or whose reminder moment is already in the past when planned.
* Push payload `data` must include `type: "planner_task_reminder"` and `task_id`. Existing routing in `push_notification_service.dart` reads `type`, so a client change is needed to open the task on tap. That is small client follow-up work and is not done yet.
* Design page 6 also lists snooze (10 minutes). Phase 1 does not include it, so it needs a `POST /planner/tasks/{id}/snooze` endpoint later.

## 6. Suggested data model

```
planner_tasks
  id, user_id (owner), title, description,
  is_all_day, due_at (utc, nullable), due_date (date, nullable),
  priority, status, completed_at,
  created_at, updated_at, deleted_at

planner_task_people          -- private links, never exposed to the linked member
  task_id, person_user_id, created_at   (unique task_id + person_user_id)

planner_task_reminders
  id, task_id, offset_minutes, fire_at (utc), sent_at (nullable), cancelled_at (nullable)
```

Indexes: `(user_id, status, due_at)`, `(user_id, due_date)`, `(user_id, completed_at)`, `(fire_at)` where `sent_at IS NULL AND cancelled_at IS NULL`.

## 7. Privacy rules

* A member sees only their own tasks. Linking someone never shows that person the task, and never changes their data.
* Removing a connection, or blocking a member, must not delete the owner's task. Show the link as a normal person entry. **Decision needed:** whether a blocked member may still be linked when creating new tasks.
* Do not reuse the single-text `GET/PUT /members/{id}/note` private note for task content. The two features stay separate.

## 8. Test checklist (run after the backend is deployed)

1. Create a task with only a title: `201`, defaults applied.
2. Create with `due_date` and `is_all_day: true`: it appears in `all_day` on that date for a member with offset `+330` and with offset `-300`.
3. Create a timed task just before and just after local midnight: it lands on the correct local day.
4. A timed task whose time has passed appears in `overdue`; completing it removes it from Today.
5. `reminder_offsets_minutes` with no due date returns `422`.
6. Edit a due date: old reminders are cancelled, new ones planned.
7. Complete, reopen, cancel and delete: reminders cancelled or re-planned as in section 4.5 and 4.6.
8. Another member requesting your task id gets `404`.
9. `GET /planner/tasks` pagination: `total_pages` correct, no duplicates across pages.
10. Offline and error states: kill the network on the device and confirm each screen shows its error or offline prompt, not a blank screen.
11. Notes: create, pin, search by person name, edit (add and remove an item), delete. Another member requesting your note id gets `404`.
12. Create a task from an action item: the item shows `task_id`; a second call returns `409`; completing the task checks the item; deleting the note keeps the task.
13. `GET /planner/calendar` for a month: all-day tasks land on the right local day for offsets `+330` and `-300`; a range over 62 days returns `422`; cancelled and undated tasks are absent.
14. Confirm no log, table or request in the backend contains device calendar data.
15. Milestones: create with target date and reminders `[7, 1]`; complete all linked tasks and confirm `status` stays `open`; achieve with a proof upload and a different `achieved_on`; `original_target_date` and `target_date` both survive a reschedule; anniversaries tab lists it; another member's id returns `404`.
16. Goals: create each category preset; check the 10,00,000 of 25,00,000 = 40% example through manual check-ins; a `reduction` goal moves down; validation (`422`) on equal baseline and target and on an end before the start.
17. Hybrid goal: add a manual entry matching an uncounted deal and confirm `possible_match`; link it and confirm the total counts once; keep separate and confirm it counts as two. Correct the deal amount and confirm `current_value` recalculates with an audit row. Same `reference` twice returns `409`.
18. Review: adjusting without a reason returns `422`; adjusting keeps the earlier target and end date in `history`; closing sets `closed`; achieving with `share: false` stays private.
19. Vision: assign four priorities, replace slot 2 and confirm the replaced idea is still on the board; year 3 idea without `first_step` returns `422`; save `obstacles` and then `smart` and confirm neither clears the other; create the next-action task twice and confirm `409` the second time; delete an idea in a slot and confirm the slot is free.
20. Privacy: `private_note`, `helped`, `blocked` and all vision answers are absent from every response except the owner's.

## 9. Later phases (not required for phase 1)

Listed so schema and naming choices today do not block them. Each needs its own contract before client work starts.

| Phase | Design pages | Backend work |
|---|---|---|
| Note files and voice | 8 | Notes themselves are in section 4.7. Files and voice notes can reuse the existing media upload. Not built on the client yet. |
| Subtasks and task sharing | 5, 7 | Not built on the client yet. |
| Deal and referral counting | 17 | Counting rules are in section 4.10; the existing-API changes are in section 10. |
| Calendar write-back | 4 | Optional. Adding tasks to Google Calendar would need a write permission on the device or the Calendar OAuth scope with Google verification. Not planned. |
| Sharing and assigning | 5, 7 | Recipient, access level, notification and accept/decline rules. The design does not define them yet. |

## 10. Changes needed in existing APIs before automatic goal tracking

The design says to start with manual check-ins wherever automatic counting rules are unresolved (page 21). These gaps in existing endpoints are why:

* **Business deals** (`/activities/business-deals`): create and read only. Page 17's correction ("D-104: ₹2.5L to ₹2L") needs an edit endpoint with an audit trail. There is no `currency` field, no status, and a deal requires a `to_user_id`, so a private "external deal" cannot be recorded. Creating a deal also creates a post and awards coins, which a goal flow must not trigger by accident.
* **Totals by period:** goals need sums and counts over a date range (deals received, referrals given, one-to-one meetings, connections). Today the client would have to page through every record. A server-side aggregate is needed.
* **Referrals:** `/activities/referrals/statuses` returns names only. Product must say which statuses qualify, and how withdrawals and duplicates are treated.
* **P2P meetings:** `meeting_date` is a date only, with no time or reminder, and creating one sends an invitation to the other member. It is not the same as a private calendar entry on Today.

## 11. Open decisions for product

1. Does Peers Activity count against membership limits?
2. Reminder moment for all-day tasks (this document assumes 09:00 local).
3. May a blocked member be linked to new tasks?
4. Status thresholds for goals ("On track", "At risk"). The design does not define them.
5. Where Peers Activity opens from. Phase 1 uses a menu entry named "Peers Activity" under Activities and Billing.
6. Device calendars need native code (calendar plugin and the `READ_CALENDAR` permission). Shorebird patches cannot deliver native changes, so the first build with Notes and Calendar must go out as a normal store release.
7. Google Calendar reads depend on the member's Google account being added to the phone. Product to confirm this is acceptable versus a server-side Google connection (needs Google verification and token storage).
8. Sharing an achievement (page 19): audiences `family`, `friends`, `team` are stored but nothing is delivered. Product must define who `family` and `friends` are, and what a shared post looks like.
9. Do milestones and goals count against membership limits, and are there caps per member?
10. Business-deal edit endpoint and audit trail (section 10) and the qualifying referral statuses must exist before `automatic` and `hybrid` goals can be switched on server-side. Until then the API should accept the modes but compute only from manual check-ins.
11. Client release note: this version adds two native plugins (`device_calendar_plus` and `file_picker`). It needs a store release; Shorebird cannot deliver it.
