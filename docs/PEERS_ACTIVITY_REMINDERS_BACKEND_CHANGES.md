# Peers Activity: reminders and notification taps, backend changes

Client: `lib/features/activity_planner/` (scheduler, plans, tap routing). Delta on `PEERS_ACTIVITY_BACKEND_SPECIFICATION.md` section 5.

## 1. What was wrong
A member set a due time and a reminder and nothing arrived. The client only **stored** `reminder_offsets_minutes`. It scheduled nothing, and the spec left delivery to a backend push that does not exist yet. Tapping a reminder also had nowhere to go.

## 2. What the app does now (no backend needed to work)
The phone schedules its own alerts, so they fire on time offline, with the app closed, and after a reboot.

| Item | Alert moment | Text |
|---|---|---|
| Task, timed | `due_at` minus each offset | "Due now", "Due in 10 minutes", "Due in 1 hour", "Due in 1 day" |
| Task, all day | 09:00 local on the due day minus each offset | same |
| Note | `remind_at` | "Note reminder" |
| Milestone | 09:00 local on `target_date` minus each `reminder_days_before` | "Milestone in N days" |

* Rebuilt after every create, edit, status change, snooze, reschedule, achieve and delete, and refreshed whenever Today or a list loads. A completed, cancelled, achieved or deleted item has its alerts removed. Moments in the past are skipped.
* Android: exact when the member allows exact alarms, otherwise within a few minutes. Android 14 and later do not grant exact alarms by default.
* iOS keeps about 64 pending local alerts; the nearest ones win.

## 3. Tap handling
Local alerts and server pushes use the same payload keys:

| Item | `type` | id key |
|---|---|---|
| Task | `planner_task_reminder` | `task_id` |
| Note | `planner_note_reminder` | `note_id` |
| Milestone | `planner_milestone_reminder` | `milestone_id` |

A tap opens Peers Activity on the right tab (Today for a task, Notes, Milestones). For a task it also opens the editor once Today has loaded, if the task is in Today (overdue, all-day or timed). Works from the foreground, background and a cold start.

## 4. What the backend must do
1. **Keep sending the push, with the same `type` and id keys above.** Include `title` (the item title) and `body`. Without the keys a tap opens nothing special.
2. **Avoid a double alert.** The phone already alerts. Either send the server push only to devices that have not scheduled locally, or give the push a stable `dedupe_key` such as `task_<id>_<offset>` so the app can treat both as one. Until decided, send the push as today and accept a possible double for members with two devices. **Decision needed.**
3. **Return the fields the plan needs on every read:** task `due_at` (UTC ISO), `is_all_day`, `reminder_offsets_minutes`, `status`; note `remind_at` (UTC ISO); milestone `target_date`, `reminder_days_before[]`, `status`. The app rebuilds alerts from these, so edits made on another device reach this phone the next time a list loads.
4. **Cancel server reminders** on complete, cancel, delete, achieve and on any change of due date or offsets (spec section 5 already says this).
5. `Today`, task list and milestone list responses must keep returning open items with their offsets, even for far-future dates.

## 5. Not covered
* No alert reaches a phone that never opens the app after an edit made on another device. Only the server push can do that.
* Snooze (10 minutes) on the alert itself is not built.

## 6. Test checklist
1. Task due in 5 minutes, reminder "At due time": alert fires at the due time with the app closed.
2. Offsets 10 and 60 give two alerts; editing the due time moves both, none are left at the old time.
3. All-day task due tomorrow, reminder "1 day before": fires today at 09:00.
4. Complete, cancel or delete the task: its alerts disappear.
5. Reboot the phone: pending alerts still fire.
6. Tap the alert with the app closed, in the background and open: Peers Activity opens, the task editor opens for a task in Today.
7. Push with `type: planner_task_reminder` and `task_id` opens the same.
8. Note with a reminder and a milestone with `[7, 1]` alert at the right times.
9. Android 14 with exact alarms off: alert arrives within a few minutes.
