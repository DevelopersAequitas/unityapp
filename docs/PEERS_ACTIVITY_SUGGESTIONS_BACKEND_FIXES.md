# Peers Activity: suggestions, what is still missing on the backend

We read the backend summary for `GET /api/v1/planner/templates`, the admin APIs
and the seed. The structure is right. The items below still need to be done
before this is finished. Items 1 to 3 are fixes. Items 4 to 6 are missing
pieces.

The first doc to read for the full API is
`PEERS_ACTIVITY_SUGGESTIONS_BACKEND_CHANGES.md`. The seed is
`PEERS_ACTIVITY_SUGGESTIONS_SEED.json`.

## 1. Do not seed again when the table is empty

**Problem:** `PlannerTemplateService` seeds the 27 defaults "if empty". If an
admin deletes the suggestions, or removes the last one, the defaults come back
on the next request. Then suggestions can never be turned off.

**Fix:**

- Seed once only: in the SQL script or a migration that runs one time.
- Remove the "if the table is empty, insert defaults" code from the request
  path.
- An empty table must return `200` with `{ "data": [] }` and stay empty.

**Check:** delete or deactivate all rows, call the member API three times, the
answer stays `{ "data": [] }`.

## 2. Create the table in a migration, not during a request

**Problem:** the service creates the table, and seeds it, while handling a
request. Schema changes and a first insert of 27 rows should not run on a
member's request. Two requests at once can also race.

**Fix:** move table creation, indexes and the seed into one migration (the
`planner_templates.sql` script is fine as that migration). Remove the schema
check from the service. The same applies to the `is_follow_up` column on tasks.

## 3. Send the right JSON types

The app reads each field strictly. A value of the wrong type is dropped without
any error, so the suggestion opens with missing values.

| Field | Must be | Not |
| --- | --- | --- |
| `reminders` | a JSON list of integers, `[30, 60]` | the string `"{30,60}"` (a raw Postgres array), `null` is fine for none |
| `is_meeting`, `is_yearly`, `has_date`, `is_follow_up` | `true` or `false` | `"t"`, `"f"`, `1`, `0`, `"true"` |
| `hour` | an integer 0 to 23, or `null` | `"10"` as a string |
| `in_days` | an integer | `"1"` as a string |
| `priority` | `"low"`, `"medium"` or `"high"` | anything else |
| `kind` | `"task"`, `"note"`, `"milestone"` or `"goal"` | anything else |
| `body` | a string, line breaks as `\n` | `null` is fine for none |

If the table uses a Postgres `int[]` column for `reminders`, cast it in the
model or the resource so it is returned as a real list.

**Check:** call the API and look at one row of each kind. The expected result
is in the example of the first doc. Paste a real response of a task row, a
milestone row and a goal row to the app team so they can compare.

## 4. Add `is_follow_up` to a suggestion

**Missing:** the suggestions doc has an `is_follow_up` field on a suggestion
(task suggestions only). When it is `true`, the task form opens with the
**Follow-up** switch already on. The backend summary does not mention it.

**Do:**

- Add the column `is_follow_up boolean not null default false` to
  `planner_templates`.
- Return `is_follow_up` as `true` or `false` in `GET /planner/templates`.
- Accept it in the admin create and update requests.
- In the seed, set it to `true` for the row **"Follow up with a new
  connection"** and `false` for all others. The updated seed file has this.
- Show it in the admin page as a switch, only for kind `task`.

## 5. The admin panel page

**Missing:** the summary lists the admin **APIs**. The doc also asks for the
admin **page** that uses them. If the page does not exist yet, please build it:

- A table of suggestions with kind, title, chip, icon, active and order. Filter
  by kind and by active. Search by title.
- Add and edit in a form with every field of the suggestion. Show a hint for
  which kind uses each field (for example "Hour: tasks only").
- An **Active** switch on each row, which saves at once.
- Drag to reorder inside a kind, saved with
  `POST /api/v1/admin/planner/templates/reorder`.
- An icon picker that uses `allowed_icons` from the list API, with a preview.
- A delete button with a confirmation.
- Validation that matches the API: `title` required, 120 characters; `chip`
  20; `hint` 80; `kind` one of the four.

Suggested limit: warn the admin when a kind has more than 8 active
suggestions, because they are shown as chips on a phone.

## 6. Quick-added tasks need the same follow-up rule

**Missing:** tasks added from the quick line in the app do not send
`is_follow_up`. When the field is missing on `POST /planner/tasks`, set it with
the same rule as the backfill: **true** when the title contains "follow" (any
case) and at least one person is attached, otherwise **false**. When the app
sends the field, use what it sends.

## 7. Check list

- [ ] 1. The member API never re-seeds. An empty table gives `{ "data": [] }`.
- [ ] 2. Table, indexes and seed are in one migration. No schema work in a
      request.
- [ ] 3. A real response has a list for `reminders`, real booleans, and
      numbers for `hour` and `in_days`. A sample of three rows sent to the app
      team.
- [ ] 4. `is_follow_up` on suggestions: column, API, admin request, seed row.
- [ ] 5. Admin page built and working.
- [ ] 6. A task created without `is_follow_up` gets the rule from item 6.

## 8. How the app team will test it

On a dev build, open Peers Activity and look for "Suggested tasks" under the
Tasks list, "Suggested notes" under Notes, and so on. Turn one suggestion off
in the admin page, pull Today down to refresh, and it should disappear.
Delete all of one kind: that section should disappear too and must not come
back.
