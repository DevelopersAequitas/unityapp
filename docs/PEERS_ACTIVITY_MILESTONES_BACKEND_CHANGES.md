# Peers Activity: Milestones module, backend changes

Delta on `PEERS_ACTIVITY_BACKEND_SPECIFICATION.md` section 4.9 (Milestones). Every new field is optional, so the existing API keeps working. Client: `lib/features/planner_milestones/`.

## 1. What changed for the member
* The editor uses cards (Milestone, Target date, Links, Reminders), a floating Save button, and Delete at the end of the form.
* Quick target dates: 1 week, 1 month, 3 months, end of year, plus a calendar picker.
* The linked contact can come from My connections, phone contacts, or be typed by hand.

## 2. Request additions (`POST /planner/milestones`, `PATCH /planner/milestones/{id}`)
| Field | Rule |
|---|---|
| `external_person` | `{ "name": "Rajesh Patel", "phone": "+91...", "company": "ABC" }`. Name required (max 80 characters). Or `null`. |
| `person_id` | Unchanged (Peers members only). |

* Send one of `person_id` or `external_person`, never both. Both returns `422 errors.person`.
* Store `external_person` privately for the owner. Never invite, notify or match it to a member automatically.
* Changing from one kind of contact to the other replaces the old one.

## 3. Response additions
`person` may now be a non-member: `{ "id": null, "name": "Rajesh Patel", "phone": "+91...", "company": "ABC" }`. The app treats an empty `id` as "not a member".

## 4. No other API change
Quick target dates only fill the normal `target_date` (`YYYY-MM-DD`). Achieve, reschedule, evidence, anniversary and task endpoints are unchanged.

## 5. Test checklist
1. Create a milestone with `external_person`: returned in `person` with `id: null`.
2. Send both `person_id` and `external_person`: `422`.
3. Switch a milestone from a member to `external_person` and back: only the latest is kept.
4. Another member cannot read your milestone or its external contact (`404`).
5. Deleting a milestone deletes its external contact; linked tasks are kept.
6. Old clients that send only `person_id` or neither still work.

## 6. Open decisions
1. Should an external contact later be matched to a member if they join (offer the member a link, never automatic)?
2. Maximum number of milestones per goal, if any.
