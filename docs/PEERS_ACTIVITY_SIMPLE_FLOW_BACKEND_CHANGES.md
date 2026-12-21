# Peers Activity: simple flow, backend changes

This note goes with the app change that replaces the bottom writing bar with one
floating **Add** button, and turns **Today** into one plain list.

## 1. Do you need a backend change for this release?

**No.** The app works with the endpoints that exist today. Nothing below is
needed to ship. Section 3 lists changes that make it faster and more accurate.
They are optional, and the app keeps working if they are never made.

## 2. What the app does now, and where it leans on the backend

### Today is one list

The list is built in this order, each task once:

1. Overdue tasks, from `GET /planner/today` (`overdue`).
2. Tasks due today, from `GET /planner/today` (`all_day`, then `timed`).
3. Tasks due in the next 7 days.
4. Follow-ups.

Steps 3 and 4 do **not** come from `/planner/today`. The app reads up to
**3 pages** of open tasks with `GET /planner/tasks?status=open` and works them
out on the phone:

- **Next 7 days:** an open task whose due time is from tomorrow up to 8 days away.
- **Follow-up:** an open task that has one or more `people` attached, or whose
  title contains the word "follow".

Pull-to-refresh, finishing a task, snoozing and rescheduling all reload both
calls.

### The Add button

On Tasks, Notes, Milestones and Goals the button opens that tab's own form. On Today and Calendar it opens the Add sheet. Both use the endpoints that already exist:

| Choice | Endpoint used |
| --- | --- |
| A typed line that is a task or reminder | `POST /planner/tasks` |
| A typed line that is a note | `POST /planner/notes` |
| Task, Note, Goal, Milestone buttons | their normal editors and endpoints |
| Meeting | the existing P2P meeting request |
| Record | the existing record meeting flow, which saves a meeting note |
| Suggestions | `GET /planner/templates`, see `PEERS_ACTIVITY_SUGGESTIONS_BACKEND_CHANGES.md` |

The typed line is understood on the phone ("Call Ravi tomorrow 5pm" becomes a
task with a date). No request is sent until the member taps Save.

## 3. Optional backend changes

### 3.1 Return the week and the follow-ups from `/planner/today` (recommended)

**Why:** today the phone downloads up to 3 pages of tasks only to pick a few.
That is slow on a weak connection, and a member with more than 3 pages of open
tasks can miss a task that is due this week.

Add two arrays to the response of `GET /planner/today`. Keep the existing keys
unchanged.

```json
{
  "date": "2026-12-21",
  "overdue":   [ { "...task..." } ],
  "all_day":   [ { "...task..." } ],
  "timed":     [ { "...task..." } ],
  "upcoming":  [ { "...task..." } ],
  "follow_ups":[ { "...task..." } ]
}
```

Rules:

- `upcoming`: open tasks (status not `completed` or `cancelled`) due from
  tomorrow 00:00 up to and including day 7, in the member's time zone, soonest
  first, at most 10.
- `follow_ups`: open tasks with `is_follow_up = true` (see 3.2), earliest due
  first, tasks with no due date last, at most 10.
- A task is returned in one array only. Order of priority: `overdue`, then
  today, then `upcoming`, then `follow_ups`.
- Use the same task shape as the other arrays.

**No app release is needed.** The app already looks for `upcoming` and
`follow_ups`. When both are present it uses them and stops calling
`/planner/tasks` for Today. When either is missing it works them out on the
phone as before. So the backend can add them at any time, and the app already
released will switch over by itself.

### 3.2 A real `is_follow_up` flag on a task (recommended)

**Why:** guessing from "has a person" or "title contains follow" is wrong in
both directions. A task that only mentions a person is not a follow-up. A task
called "Ping Ravi again" is.

- Add `is_follow_up` (boolean, default `false`) to the task, in the response of
  every task endpoint, and accept it on `POST` and `PUT /planner/tasks`.
- The app reads `is_follow_up` and uses it instead of guessing. The task form
  has a **Follow-up** switch, and the app sends `is_follow_up` (true or false)
  on create and edit. Tasks added from the quick line send nothing, so the
  backend should apply the backfill rule (title contains "follow" and a person
  is attached) when the field is missing on create.
- Existing tasks: set `true` where the title contains "follow" (case blind) and
  at least one person is attached. Everything else `false`.

### 3.3 Suggestions from the member's own data (optional, later)

The shared list of suggestions, set in the admin panel, is a separate and required change: see `PEERS_ACTIVITY_SUGGESTIONS_BACKEND_CHANGES.md`. This section is only about suggestions made for one member.

**Why:** the suggestions in the Add sheet are the same for everyone. A better
list would say "Follow up with Anita, you met on Friday".

```
GET /planner/suggestions?tab=today|tasks|calendar|notes|milestones|goals&limit=6
```

```json
{
  "data": [
    {
      "id": "sg_01",
      "kind": "task",
      "title": "Follow up with Anita Shah",
      "reason": "You met on Friday",
      "due_in_days": 1,
      "person_id": "usr_123"
    }
  ]
}
```

- `kind` is one of `task`, `note`, `milestone`, `goal`.
- Return an empty list when there is nothing useful. The app does not read this
  endpoint yet.
- Only use data the member can already see (their own meetings, connections and
  open tasks).

### 3.4 Not needed

- A server-side parser for typed lines. The phone does it, works offline, and
  the member sees the result before saving.
- A new "recent meets" endpoint. Recent meets are no longer shown on Today, so
  nothing reads them there. Meetings still appear in Calendar.

### Finishing a task

A task is shown as done for half a second, then folds away, and only then is `PATCH /planner/tasks/{id}/status` sent (the same call as before). Finishing, snoozing, moving or deleting a task on Today or Tasks reloads the other list with the same `GET /planner/today` and `GET /planner/tasks` calls. No new fields or endpoints.

## 4. What is no longer used by the app

Nothing is removed from the API. These only stop being called from Today:

- Recent meetings (`PlannerMeetingsCubit` still feeds the Calendar tab).
- The "quick options" of the old bottom bar (due date, reminder, priority, pin,
  meeting). They still exist in the editors.

## 5. Check list for the backend developer

- [ ] (Optional) `GET /planner/today` returns `upcoming` and `follow_ups` as in 3.1.
- [ ] (Optional) Tasks carry `is_follow_up` as in 3.2.
- [ ] (Optional) `GET /planner/suggestions` as in 3.3.
- [ ] Nothing else. No migration is needed for the app change itself.
