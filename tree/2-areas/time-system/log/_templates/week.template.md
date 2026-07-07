---
# Weekly log — the wall rollup + week authority for cumulative deep.
# Format contract: ../../time-log.md (§ Weekly log format). Owned by m-weekly-review:
# rolls the working-day dailies up here; weekly close, next-week lock.
# Wall constant comes from mentat.config.yml — see ../../cadence.md.
week: <YYYY-Www>
span: <Mon YYYY-MM-DD … Fri YYYY-MM-DD>
status: open                # open | closed (weekly close) | locked (next-week lock)
deep_used: 0.0              # cumulative working-day deep hours done/locked (THE wall actual; budget source). Seals at weekly close.
deep_wall: {{config.cadence.deep_wall_weekly_h}}   # ref: cadence.md / config — NOT a re-baked value
deep_remaining:             # derived: deep_wall − deep_used (off-wall deep never touches this)
deep_offwall: 0.0           # cumulative OFF-WALL deep this week — non-working days + working-day blocks outside the open→close span; counted, never debits the wall. Seals at lock.
---

# <YYYY-Www>  (<span>)

## Days
<!-- one line per present day, rolled from the dailies by m-weekly-review.
     deep/rest/light are that day's actuals (light = residual). working day → its deep hits the wall
     (deep_used); off-wall day → mark OFF-WALL, its deep feeds deep_offwall. ✓ = day closed. e.g.
- <YYYY-MM-DD>  deep 4.5  rest 2.0  light 3.0  ✓
- <YYYY-MM-DD> (off-wall)  deep 1.5  OFF-WALL  ✓
-->

## Week transitions (summary)
<!-- rollup of the dailies' meaningful transitions — the week's gate/doing/done story -->
