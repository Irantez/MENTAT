---
# Daily log — committed record for one working day.
# Format contract: ../../time-log.md (§ Daily log format). This template IS the skeleton;
# the writers copy it. today.md is the LIVE working copy of today's daily; on day-close it lands here.
# Tenant constants (wall, rest target) come from mentat.config.yml — see ../../cadence.md.
date: <YYYY-MM-DD>
week: <YYYY-Www>
opened:                      # <YYYY-MM-DD HH:MM> m-morning open = day's left edge (denominator for residual light)
closed:                      # <YYYY-MM-DD HH:MM> set on day-close (today.md → here); empty while live
day_type: working           # working ({{config.cadence.workdays}}: deep debits the wall) | off-wall (other days / off-schedule: deep → deep_offwall). Auto by day-of-week.
# --- budget block: mirrors today.md, frozen at confirm/close (actuals vs targets) ---
deep_budget_day:            # the day's deep ceiling — budget-engine output (hours). EMPTY on an off-wall day.
deep_wall: {{config.cadence.deep_wall_weekly_h}}   # ref: cadence.md / config — NOT a re-baked value
deep_week_used:             # cumulative deep used ENTERING the day (a read of _week.md)
rest_budget_day:            # rest target/floor (tenant default; budget-model.md) — not a cap
calendar_committed_deep:    # hours of pre-existing [#deep] events debited today
# --- actuals (the day's truth, the thing the rollup sums) ---
deep_done:                  # Σ this day's block open→closed deltas. working → feeds deep_used (wall); off-wall → feeds deep_offwall
rest_done:                  # rest hours actually done this day
light_done:                 # residual: (closed − opened) − deep_done − rest_done (derived; floor 0)
---

## Plan (as confirmed)
<!-- today.md's deep block plan (each block = ONE project/area) + rest, frozen at confirm. e.g.
- [x] <project/area-slug> — block 1 (HH:MM–HH:MM) · <len> · ev:abc123   (tasks worked inside listed under it)
- [x] h-soup — Cook soup · 45m   (rest)
-->

## Transitions
<!-- append-only, status-vocabulary-agnostic. One line per meaningful status change.
     grammar:  HH:MM  <id>  <from>→<to>   <free note / ±budget delta>
     <id> = project/area slug for block lines, t-… for task lines.
     NOTE: gating is just backlog→todo — NO deep/light tag prompt (deep is conferred by the block).
     e.g.
HH:MM  <slug>  (scheduled)→open   block start; scope: <…>      (no delta — stamps block-start clock)
HH:MM  t-x  backlog→todo   (gated)
HH:MM  t-x  todo→doing     (start)
HH:MM  t-x  doing→done     exec +Xh; completed <YYYY-MM-DD>    (task elapsed — CALIBRATION ONLY, no wall delta)
HH:MM  <slug>  open→closed       deep +Xh; <what was done>     (block elapsed close−open = THE wall debit)
     OFF-WALL block (off-wall day, or a working-day block outside the open→close span):
HH:MM  <slug>  open→closed       deep +Xh (off-wall); <what was done>
     OFF-BLOCK task classified deep at done (§7) → recorded as a retroactive (off-wall) block on its area.
-->
