# Peers Activity: Goals module, backend changes

Delta on `PEERS_ACTIVITY_BACKEND_SPECIFICATION.md` section 4.10 (Goals). Client: `lib/features/planner_goals/`.

## 1. What changed for the member
The goal editor and dashboard were restyled to match Tasks, Notes and Milestones:
* Gradient background, cards (Goal, Target, Period, Owner, Tracking, Supporting work, Check-in) and a floating primary button for each step (Choose a measure, Choose tracking, Create goal).
* Quick periods: This month, This quarter, This year, Next 90 days, plus the two date pickers.
* Goal cards carry a coloured side bar (blue achieved, red at risk, grey otherwise). The detail screen groups the goal and its history in cards.

## 2. API changes
**None.** Quick periods only fill the normal `period_start` and `period_end` (`YYYY-MM-DD`). Create, update, check-in, review, adjust, achieve, matching and dashboard endpoints and their fields are unchanged.

## 3. Things the server must already guarantee (checked against design pages 15 to 19)
1. `period_end` after `period_start` (`422` otherwise). "This quarter" and "This year" always satisfy it.
2. Progress by type: currency, count, percentage, reduction, yes or no, task completion, frequency (design page 18). Status On track, At risk, Achieved from the expected pace marker (page 16).
3. Count each deal or referral once, replace corrections, never double count on sync (page 17).
4. Adjusting a goal keeps the previous target and date in `history[]` with a reason (page 19).
5. Achievement is private by default; sharing is an explicit, optional step (page 19).

## 4. Test checklist
1. Create a goal with each quick period: dates stored exactly, no timezone shift.
2. This quarter in a Q4 date range ends on 31 December.
3. Old clients that send custom dates still work.
4. Dashboard values and statuses are unchanged after the restyle.

## 5. Open decisions
1. Should "This quarter" follow the calendar quarter (as now) or the member's business financial year (April to March in India)?
