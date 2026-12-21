# Peers Activity: suggestions from the admin panel

The suggestions in Peers Activity (the chips under a list, on an empty screen
and in the Add sheet) now come **only from the backend**. The app no longer has
a built-in list.

**This is required for suggestions to appear.** Until the backend below is
live, the app shows no suggestions anywhere. Nothing else breaks: lists, forms,
the Add button and empty screens work as before.

## 1. What the app does

- On opening Peers Activity, on pulling Today down to refresh, and after the
  member saves something there, the app calls `GET /planner/templates`.
- It shows what comes back, in the order sent, grouped by `kind`.
- If a call fails, or returns nothing, **nothing is shown** for suggestions. The
  app does not keep a copy and has no fallback list.
- A suggestion the app cannot use is skipped: an unknown `kind`, or an empty
  `title`. The rest still show.
- The member's own text is never sent. The call carries no member data other
  than the login token.

## 2. API

```
GET /planner/templates
Authorization: Bearer <token>
```

Return only suggestions that are **active**, already **sorted** by
`sort_order` (smallest first). The app keeps that order.

The app accepts either a plain list or a list inside `data`:

```json
{
  "data": [
    {
      "id": "tpl_01",
      "kind": "task",
      "title": "Follow up with a new connection",
      "chip": "Follow-up",
      "hint": "Message them while the meeting is fresh",
      "icon": "handshake",
      "body": "Send a short message, mention where we met and suggest a one-to-one.",
      "priority": "medium",
      "in_days": 1,
      "hour": 10,
      "reminders": [30],
      "is_meeting": false,
      "is_yearly": false,
      "has_date": true,
      "is_follow_up": true,
      "measure_key": null
    }
  ]
}
```

### Fields

| Field | Type | Needed | Meaning |
| --- | --- | --- | --- |
| `id` | string | yes | Stable id. The app does not show it. |
| `kind` | string | yes | `task`, `note`, `milestone` or `goal`. Where the suggestion shows and which form it opens. |
| `title` | string | yes | The text filled into the form's title or name. Up to 120 characters. |
| `chip` | string | no | Short name on the chip, up to 20 characters. If empty the app shows `title`. |
| `hint` | string | no | One line of help. Up to 80 characters. |
| `icon` | string | no | An icon name from the list in section 4. Unknown or empty shows a plain icon. |
| `body` | string | no | Task description, or the note text. Line breaks as `\n`. |
| `priority` | string | no | Tasks only: `low`, `medium` (default) or `high`. |
| `in_days` | integer | no | Tasks: due this many days from today. Milestones: target date this many days from today. Default 0. |
| `hour` | integer or null | no | Tasks only: hour of the day, 0 to 23. `null` makes it an all-day task. |
| `reminders` | list of integers | no | Tasks: minutes before due. Milestones: days before. |
| `is_meeting` | boolean | no | Notes only: lay the note out as meeting minutes. |
| `is_yearly` | boolean | no | Milestones only: repeats every year. |
| `has_date` | boolean | no | Default `true`. `false` fills in no date. |
| `is_follow_up` | boolean | no | Tasks only: the task starts marked as a follow-up. Default `false`. |
| `measure_key` | string or null | no | Goals only: one of the measures Peers already tracks, for example `deal_value` or `new_customers`. |

Fields that do not apply to a `kind` are ignored.

### Errors

Any non-2xx status is treated as "no suggestions". Please return `200` with an
empty list when the admin has turned everything off.

## 3. Admin panel

A page **Peers Activity, Suggestions** with:

- A table of suggestions: kind, title, chip, icon, active, order. Filter by
  kind. Search by title.
- **Add, edit and delete** a suggestion with the fields in section 2.
  Validate the lengths. `title` is required.
- An **Active** switch on each row. Turning it off removes the suggestion from
  the API at once.
- **Reorder** by drag, which sets `sort_order` inside each kind.
- An **icon picker** that offers only the names in section 4, with a small
  preview.
- A hint under each field that tells the admin which `kind` uses it, such as
  "Hour: tasks only".
- Keep a short limit that fits a phone: up to 8 active suggestions per kind
  works well. The app does not cut the list.

Suggested table:

| Column | Type |
| --- | --- |
| `id` | uuid |
| `kind` | enum(task, note, milestone, goal) |
| `title` | varchar(120) |
| `chip` | varchar(20) |
| `hint` | varchar(80) |
| `icon` | varchar(40) |
| `body` | text |
| `priority` | enum(low, medium, high) |
| `in_days` | int |
| `hour` | smallint null |
| `reminders` | int[] |
| `is_meeting` | boolean |
| `is_yearly` | boolean |
| `has_date` | boolean |
| `is_follow_up` | boolean |
| `measure_key` | varchar(40) null |
| `sort_order` | int |
| `active` | boolean |
| `updated_at` | timestamp |

## 4. Icon names

`account_balance`, `autorenew`, `badge`, `cake`, `description`, `event_note`,
`fact_check`, `favorite`, `flag`, `forum`, `group_add`, `groups`, `handshake`,
`how_to_reg`, `hub`, `insights`, `mic`, `move_to_inbox`, `payments`, `people`,
`person_add`, `rate_review`, `receipt_long`, `record_voice_over`,
`rocket_launch`, `storefront`, `support_agent`, `trending_up`,
`volunteer_activism`.

The app draws an outline icon for each name. Any other name shows a plain
bolt icon. If you need more icons, tell the app team and we will add the names
in an app update. Until then, older apps show the plain icon for a name they
do not know.

## 5. Seed data

The suggestions that used to be built into the app (27 of them: 7 tasks, 6
notes, 6 milestones, 8 goals) are in
[`PEERS_ACTIVITY_SUGGESTIONS_SEED.json`](PEERS_ACTIVITY_SUGGESTIONS_SEED.json),
already in the shape above, with `sort_order` and `active: true`. Please load
it as the first rows, so the app looks the same on day one. The admin can then
edit, switch off or add to them.

`goal` rows use `measure_key` values the app already understands:
`deal_value`, `new_customers` and the other keys in the seed file.

## 6. Check list for the backend developer

- [ ] Table in section 3 and an admin page to manage it.
- [ ] `GET /planner/templates` returns active rows, sorted, in the shape above.
- [ ] Load the seed file.
- [ ] Return `200` with `[]` or `{"data": []}` when nothing is active.
- [ ] No new fields are needed on tasks, notes, milestones or goals.

## 7. Later, optional

Personal suggestions ("Follow up with Anita, you met on Friday") can use the
same fields plus `person_id` and `reason`. See section 3.3 of
`PEERS_ACTIVITY_SIMPLE_FLOW_BACKEND_CHANGES.md`. The app does not read them yet.
