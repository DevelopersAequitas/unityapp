# Peers Activity: Tasks module, backend changes (v2)

Source design: `docs/Peers-Activity.drawio` (V2) pages 3, 5, 6 and 7. This document is the **delta** on top of `PEERS_ACTIVITY_BACKEND_SPECIFICATION.md` sections 3 and 4.1 to 4.6. Everything in that file still applies. Client code: `lib/features/activity_planner/`. No mock data is used; until these changes exist the new fields are simply absent and the screens show empty sections, so the **old API keeps working**. Every new request field is optional.

## 1. What the member can now do

| Design | Client behaviour |
|---|---|
| Quick add (page 5) | A one-line field on the Tasks tab creates a task with only a title. |
| Details (page 5) | Behind "More details": repeat, reminders, subtasks, attachments, link, tags, goal, milestone, people. |
| Status (page 6) | To do, In progress, Waiting for reply, Completed, Cancelled. Choosing Waiting asks the member to set the follow-up date. |
| Snooze and reschedule (pages 3, 6) | Menu on every open task: Snooze 10 min, Reschedule. |
| Repeat (page 6) | Daily, weekly, monthly, yearly, every N, optional end date. Editing asks "this task only" or "this and future". |

Not built, and why: sharing and assigning (design does not define recipients or access, open decision 3), two-way Google Calendar export (design page 4 marks it optional, section 4.8 of the main spec says it is not planned), editing a single subtask title inline (subtasks are added, ticked and removed).

## 2. Task object additions (responses)

Add these keys to the task object (main spec section 3). Missing keys are treated as empty.

```json
{
  "subtasks": [ { "id": "st_1", "title": "Draft done", "is_done": true } ],
  "repeat": { "frequency": "weekly", "interval": 1, "ends_on": "2027-02-12" },
  "series_id": "ser_9",
  "tags": ["Sales"],
  "link_url": "https://example.com/proposal",
  "goal": { "id": "g_1", "name": "Q1 revenue" },
  "milestone": { "id": "m_1", "title": "Contract signed" },
  "attachments": [ { "url": "https://.../Quote.pdf", "name": "Quote.pdf" } ]
}
```

* `repeat.frequency`: `daily`, `weekly`, `monthly`, `yearly`. `interval` 1 to 30. `ends_on` is a plain `YYYY-MM-DD` or `null`. A task without repetition has `repeat: null`.
* `goal` and `milestone` are `null` when not linked. `milestone.title` and `goal.name` are the display strings.
* `subtasks[].id` is stable. The client shows "1 of 2" from `is_done`.
* `series_id` is optional for the client and needed for "this and future".

## 3. Request additions

`POST /planner/tasks` and `PATCH /planner/tasks/{id}` accept, besides today's fields:

| Field | Meaning |
|---|---|
| `subtasks[]` | **Full list.** An item with `id` is kept or updated, an item without `id` is new, an existing id missing from the list is deleted. Each: `{ id?, title, is_done }`. Blank titles are never sent. |
| `repeat` | Object as above, or `null` to stop repeating. Requires a due date (`due_at` or `due_date`), otherwise `422` with `errors.repeat`. |
| `apply_to` | `this` or `future`. Only used when editing a repeating task. Default `this`. |
| `tags[]` | Strings, trimmed, case-insensitive unique, max 10 per task, max 30 chars each (`422` above that). |
| `link_url` | `http` or `https` URL, max 2000 chars, or `null`. |
| `goal_id`, `milestone_id` | Ids owned by the caller, or `null`. Another member's id returns `422`. |
| `attachments[]` | `{ url, name }` returned by the existing `POST /files/upload`. Max 10 per task. The client uploads first, then saves the task. |

Validation errors use the same shape as the main spec (`422` with `errors.<field>[0]`).

## 4. New endpoints

### 4.1 `POST /planner/tasks/{id}/snooze`
Body `{ "minutes": 10 }`. Re-delivers the task's reminder `minutes` from now (one extra alert), **does not change the due date or the due-time overdue rule** (page 6: "Keep 2 pm due time"). Returns the task. `409` when the task is not open or has no due time. Always `10` for now; accept 5 to 120.

### 4.2 `POST /planner/tasks/{id}/reschedule`
Body: `{ "is_all_day": bool, "due_at": "UTC ISO"|null, "due_date": "YYYY-MM-DD"|null, "utc_offset_minutes": 330 }`. Moves the due moment and **re-plans every reminder offset** (page 3 "Move task and refresh alert"). Returns the task. `409` for completed or cancelled tasks. For a repeating task this moves only this occurrence.

`PATCH /planner/tasks/{id}/status` is unchanged (`todo`, `in_progress`, `waiting`, `completed`, `cancelled`).

## 5. Repeat rules (page 6)

* A repeating task is a **series**. Each occurrence is its own task row with its own status, so completed history stays (page 6: "Retain completed history").
* **Completing** an occurrence creates the next one immediately, with the same fields, the due moment moved by the rule, **subtasks copied unchecked** (page 6: "New unchecked subtasks"), reminders re-planned, and the same `series_id`. Do not create it when the next date is after `ends_on`. The client reloads the list after completing a repeating task, so the next occurrence must be in the response of the next `GET /planner/tasks`.
* **Cancelling** an occurrence cancels only that one and still creates the next. Cancelling the whole series is a later feature.
* **Weekly** keeps the weekday of the due date. **Monthly** keeps the day number; when the month is shorter use its last day (31 Jan becomes 28 Feb, then 31 Mar). **Yearly** keeps the date (29 Feb becomes 28 Feb in non-leap years). The time of day stays; compute in the member's `utc_offset_minutes`, not UTC, so a 9 am task stays at 9 am.
* **Skipping:** do not back-fill missed occurrences. The next occurrence is generated from the **completed occurrence's due date**, not from "now", so completing a task late does not drift the series.
* `PATCH` on a repeating task with `apply_to: "future"` updates this occurrence and all later ones in the series (title, description, priority, tags, reminders, subtasks template and the repeat rule). With `this` only this row changes. Changing the repeat rule always applies to future occurrences.
* `DELETE /planner/tasks/{id}` removes one occurrence. `DELETE ...?apply_to=future` is not used yet.

## 6. Today and Tasks lists

* `GET /planner/today` and `GET /planner/tasks` return the new keys on each task. No change to grouping. A snoozed or rescheduled task appears in the right section after the next fetch.
* Only the **next open occurrence** of a series appears in lists. Do not return future occurrences that were not generated yet.
* `GET /planner/tasks?status=open` sorts overdue first, then soonest due, then undated (unchanged).
* `waiting` tasks stay in the open filter. The client shows "Waiting for reply" on them and asks for a follow-up date by using the due date.

## 7. Suggested data model additions

```
planner_tasks            + series_id, repeat_frequency, repeat_interval, repeat_ends_on,
                           link_url, goal_id (nullable), milestone_id (nullable)
planner_task_subtasks    id, task_id, title, is_done, position
planner_task_tags        task_id, tag (lower-cased, unique with task_id)
planner_task_attachments id, task_id, url, name, created_at
```

Use the same `utc_offset_minutes` that was stored with the task for occurrence math. Keep subtask `position` so order never changes between loads.

## 8. Privacy

* Subtasks, tags, links, attachments and linked goals and milestones are visible only to the task owner. A linked person never sees them.
* Attachments are private files. Do not expose their URLs without the owner's token.
* Deleting a goal or milestone sets the task's link to `null`; it never deletes the task.

## 9. Test checklist

1. Create a task with only a title: still `201`, all new keys empty.
2. Create with 2 subtasks and 1 done: response order and ids are stable; `PATCH` with one subtask removed deletes it.
3. `repeat` without a due date returns `422`. `interval` 0 or 31 returns `422`.
4. Weekly task due Friday 9 am IST: complete it, the next row is the following Friday 9 am IST with unchecked subtasks and a fresh reminder plan. Complete it two weeks late: the next due date is one week after the **completed** occurrence's due date.
5. Monthly on 31 Jan: occurrences land on 28 Feb (or 29), 31 Mar, 30 Apr.
6. `ends_on` reached: completing the last occurrence creates nothing.
7. `PATCH` with `apply_to: "future"` changes later occurrences; `this` changes only the one row.
8. Snooze a task at 1:55 pm due 2 pm: an extra alert arrives about 10 minutes later and the due time stays 2 pm. Snooze an all-day task returns `409`.
9. Reschedule from Friday 2 pm to Monday 2 pm: old reminders cancelled, new ones planned, task leaves Overdue.
10. Tags: duplicates in different case collapse; 11 tags returns `422`.
11. `goal_id` of another member returns `422`; deleting the goal clears the task's `goal`.
12. Another member cannot read, snooze, reschedule or attach to your task (`404`).
13. Offline and error states on the device: Tasks, quick add and the menu each show an error, never a blank screen.

## 10. Open decisions for product

1. Sharing and assigning (page 5 "Visibility: Share with selected users", "Assignee"). Needs recipient, access level, notification and decline rules before client work.
2. Should cancelling an occurrence offer "cancel the whole series"?
3. Snooze length: fixed 10 minutes (design) or a choice (5, 10, 30)?
4. Do tags and attachments count toward any storage or plan limit?
5. Calendar export of timed tasks (page 4 optional): still out of scope?

## 11. Addendum: repeat day, linked people

### 11.1 Repeat on a chosen day
`repeat` gains two optional keys, in responses and requests:

```json
{ "frequency": "monthly", "interval": 1, "ends_on": null, "weekday": 5, "week_of_month": 2 }
```

* `weekday`: 1 (Monday) to 7 (Sunday). Used by `weekly` (one day only) and by `monthly` when `week_of_month` is set. `null` means the weekday of `due_at`.
* `week_of_month`: 1 to 4, or `-1` for the last one ("the last Friday"). Only for `monthly`. `null` means the same **day number** each month (clamped to the month's last day).
* The client already moves `due_at` to the first matching date, so the stored first occurrence always matches the rule. Validate this and return `422 errors.repeat` when `due_at` does not match `weekday` or `week_of_month`.
* When completing an occurrence, compute the next one from the rule, not by adding days: weekly = same weekday after `interval` weeks; monthly = day number, or the nth/last weekday of the target month. Keep the time of day in the member's `utc_offset_minutes`.
* Tests: weekly Friday completed on a Sunday gives next Friday; monthly 2nd Friday gives 12 Feb 2027 after 8 Jan; last Friday in a 4-Friday vs 5-Friday month; `week_of_month` with `daily` or `yearly` is ignored.

### 11.2 Linked people who are not Peers members
Task create and update accept `external_people[]` next to `person_ids[]`: `{ "name": "Rajesh Patel", "phone": "+91...", "company": "ABC Industries" }`. Only `name` is required.

* Store them privately on the task owner's side. They are never invited, messaged or matched to a member automatically.
* Return them in `people[]` with `id: null` (or empty), `name`, `phone`, `company`. The client treats an empty id as "not a member".
* Replace semantics: the list sent is the full list. Max 10 per task. Trim names to 80 characters.
* Contacts access is requested on the device only when the member chooses "Phone contacts". Denying it never blocks "Enter manually".
