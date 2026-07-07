# Time log — the status & budget journal (journal model) — tenant template

A **journal**-model log: an append-only record of **status changes** and **budget actuals**, used as a
source of truth for the *temporal* dimension and as a tool to play budget logic against. This file is
the **format contract**; writers (`log-writer.md`) and readers (`m-weekly-review`) reference it.

> **Tenant values are config-driven.** The wall and other targets come from `mentat.config.yml` via
> `{{config.<path>}}` (see `../conventions.md`) — the log records **actuals** against
> them and **never copies** the targets in (re-baking a per-tenant param would hit productization
> watch #2).

## Source-of-truth division (the rule that keeps it honest)
No dual truth — ownership is split, not duplicated:
- **Task frontmatter owns current state** — "what is this task *now*" (`status`, etc.). Grep a task,
  see its status. Unchanged.
- **The time log owns the temporal dimension** — "what changed *when*, and how much was *spent*."
  Append-only; it never contradicts current state, it records the path to it.
- **`cadence.md` / `budget-model.md` (← `mentat.config.yml`) own the targets** — the
  `{{config.cadence.deep_wall_weekly_h}}h` wall, the pace formula, block sizes. The log records
  **actuals** against them ("used 23.5h / `{{config.cadence.deep_wall_weekly_h}}h`"); it **never
  copies** the targets in. Config = targets, log = actuals, task = current state.

## Structure — week dir = N daily + 1 weekly
```
tree/2-areas/time-system/log/<YYYY-Www>/        ISO week, e.g. 2026-W24
  2026-06-08.md   daily — that day's budget + actuals + status transitions
  2026-06-09.md
  …               one per working day ({{config.cadence.workdays}})
  _week.md        weekly — wall rollup, cumulative used/remaining, week summary
```
Granularity: **daily log holds the daily budget, weekly log holds the weekly budget.** The weekly is
the authority for the week's cumulative; the dailies are its slices.

**Literal skeletons live at `log/_templates/`** (`daily.template.md`, `week.template.md`) — the
templates *are* the format; this file *describes* it (one source, no drift). Writers copy a template;
they don't reconstruct the shape from prose. `_week.md` per week is instantiated from the week
template.

## Daily log format — `<YYYY-MM-DD>.md`
The dated, committed record for one day. `today.md` (`dashboard-spec.md`) is the **live working copy**
of *today's* daily log; on day-close it lands here. Frontmatter mirrors the `today.md` budget block
(daily budget + actuals) and carries the day's two edges — **`opened:`** (the `m-morning` open
stamp) and **`closed:`** (the `m-sleep` stamp). A daily also carries **`day_type:`** —
**`working`** (`{{config.cadence.workdays}}`: deep blocks debit the wall) or **`off-wall`** (other
days, or any day run off-schedule: deep blocks are *counted, never walled* — see § Off-wall days
below). Actuals at close: **`deep_done`** = Σ the day's block `open→closed` deltas; **`rest_done`** =
rest taken; **`light_done`** = `(closed − opened) − deep_done − rest_done` (the residual — light is
*derived*, never separately ledgered). Body =:
```markdown
## Plan (as confirmed)
- the day's deep blocks (each attributed to ONE project/area) + rest, frozen at confirm

## Transitions            ← append-only, status-vocabulary-agnostic
HH:MM  <id>  <from>→<to>   <note / budget delta>
09:00  acme-web    (scheduled)→open   block start; scope: homepage   # deep block opens
09:12  t-x  backlog→todo   (gated)
09:30  t-x  todo→doing     (start)
11:05  t-x  doing→done     exec 1.58h; completed 2026-06-10   # task elapsed — calibration only, NO wall debit
11:15  acme-web    open→closed        deep +2.25h; drafted homepage copy   # block elapsed = wall debit
```
**The deep block debits the wall — not the task.** A deep block is attributed to **one project/area**
(folder slug); its `deep +Xh` delta lives on the **`open→closed`** line and equals **block elapsed
(close − open)**, exact minutes→hours, **no floor**. *Within* a block the user may decompose / refine
/ build / execute across one or more of that project/area's tasks — the block measures **the user's
engaged deep time**, which is what the `{{config.cadence.deep_wall_weekly_h}}h` wall protects. Task
`todo→doing→done` lines are still journalled inside the block window, but their done−doing elapsed logs
as **`exec Xh` — execution time for estimate calibration only; it carries NO wall delta**. The
**estimate** drives forward planning, not the logged actual. Full rule: `log-writer.md` §3.

**Transition line grammar:** `HH:MM  <id>  <from>→<to>  <free note / ±budget>`. It records *any*
status pair — so the deep-block pair (`(scheduled)→open` / `open→closed`, with the project/area slug
in the `<id>` slot) and new states (`parked`, a `light` kind, etc.) need **no schema change**.

**Off-schedule work uses a pseudo-id** (no `t-…`) with the pair `(off-schedule)→logged` — e.g.
`irl-meetings`, `inbox-admin` (light, no wall delta). System-refinement work (harness / spec / the
time system / `conventions.md` / PARA mechanics) is **no longer a separate `deep-admin` category** —
it is just **a deep block on the relevant area** (e.g. `time-system`), opened/closed like any block.
On a `working` day **within the open→close span** its block elapsed **debits the wall**; on an
`off-wall` day, or for a block run **outside that span** (before the morning open / after the
`m-sleep` seal), the same `deep +Xh` close line is real and journalled identically but is tagged
**`(off-wall)`** and feeds **`deep_offwall`** (counted) — **not** `deep_used` (the wall). Full rule:
`log-writer.md` §8.

## Off-wall days & off-window blocks (counted, not walled)
The `{{config.cadence.deep_wall_weekly_h}}h` wall is the **`{{config.cadence.workdays}}`** scoping
constraint. Two kinds of deep work happen *outside* it and must be **counted without debiting** the
wall:
- **Off-wall days** — any day outside `{{config.cadence.workdays}}`, or any day the user opts to run
  off-schedule. The daily is `day_type: off-wall`; it carries **no `deep_budget_day`** (no wall pace),
  and every block delta feeds **`deep_offwall`**. `m-morning`/`m-sleep` open and close it
  exactly as a working day (same plan / GCal / journal) — only the rollup destination differs.
- **Off-window blocks** — a block on a `working` day but run **outside the day's open→close span**:
  before `m-morning` opens, or after `m-sleep` seals the day. The boundary is **the user's
  own open/close stamps, not a fixed clock** — a planned evening block inside an un-closed day is
  in-window and debits the wall; only work after the seal (or before the open) is off-window.
  `m-sleep` is the seal: to make an evening block count, close later. The day stays `working`;
  only the *block's* `open→closed` line is tagged `(off-wall)` and its delta feeds `deep_offwall`, not
  `deep_used`.

`deep_offwall` is a **counter, not a budget** — surfaced for awareness (so a working-day open is never
surprised by off-wall work, and the hours aren't silently lost) but it **never reduces
`deep_remaining`**. Off-wall **days** are automatic by day-of-week (outside
`{{config.cadence.workdays}}` → off-wall); off-window **blocks** are set by the user's `m-sleep`
seal — **no clock flag** either way.

**Order is append-only, never reordered.** Canonical order is restored by **sort-on-read** (`HH:MM` →
`id` → `<from>→<to>`), so file position isn't authoritative — concurrent branch + main appends merge
cleanly under `merge=union` (`.gitattributes`). Worktree-safe; details in `log-writer.md` §6.

## Weekly log format — `_week.md`
```markdown
# 2026-W24  (Mon 2026-06-08 … Fri 2026-06-12)
deep_used: 11.0          # cumulative working-day deep hours done/locked (the actual; ONLY this hits the wall)
deep_wall: {{config.cadence.deep_wall_weekly_h}}   # ← reference to cadence.md / config, not a re-baked value
deep_remaining: 17.0     # derived: deep_wall − deep_used (off-wall deep never touches this)
deep_offwall: 1.5        # cumulative OFF-WALL deep — off-wall days + weekday blocks outside the open→close span; counted, NOT walled
## Days
- 2026-06-08  deep 4.5  rest 2.0  light 3.0  ✓     # deep/rest/light = that day's actuals (light = residual)
- 2026-06-09  deep 4.5  rest 1.5  light 2.5
- 2026-06-13 (off-wall)  deep 1.5  OFF-WALL  ✓     # off-wall day → its deep feeds deep_offwall, not deep_used
…
## Week transitions (summary / rollup of the dailies)
```
`m-weekly-review` owns this file. **The wall (`deep_used`) seals at the weekly close (working
days complete); `deep_offwall` stays mutable through any off-wall days and seals at lock** — off-wall
dailies land in the same ISO-week dir, *after* the close seal but *before* the lock, which recomputes
the whole week (partitioning by `day_type`) before setting `status: locked`.

## Who writes it
*(The how/when procedure — open-day, append, idempotency, day-close — is `log-writer.md`. This is the
summary of responsibilities.)*
- **`m-morning`** — opens the day (writes the daily budget header), appends transitions for
  placements/confirm. Idempotent: re-running reconciles the day's file, never double-appends (match on
  `HH:MM + id + transition`).
- **Any status change** — appends one transition line to the current day's log.
- **`m-weekly-review`** — rolls the dailies into `_week.md`; closes/locks the week.

## `deep_week_used` reads the log
`budget-engine.md`'s `deep_week_used` is a **read of `_week.md`'s cumulative** (`deep_used`), not a
scan of `completed:`/`scheduled:` across the tree. `completed:` **stays** as a task-local done-date
attribute (current-state), but is **not** the budget source.

## Fluid Systems / Mentat
- Clean fast/slow seam: targets (slow, config) ↔ actuals (fast, log) ↔ current state (task). A
  different tenant swaps `mentat.config.yml`; the log format and rollup logic don't move.
- Per-tenant data, plain dated markdown, greppable, no lock-in — productizes cleanly.
- "Play with logic / log as a tool" (an analytics intent) is **deferred** — earn it in once the
  journal exists and a real question wants it (directional + validated, not blind). First earned-in
  use: **estimate calibration** — compare each task's `estimate` against its logged `doing→done`
  elapsed to debias future estimates (the agent tends high). Read-side, by-hand, no analytics
  machinery yet; floor estimates at 15 min, never the actuals.

## Open questions (non-blocking)
1. Partial weeks / holidays — the N-daily assumption is `{{config.cadence.workdays}}`; holidays =
   missing/short days. Handle at rollup (count present days), defer formalizing.
2. Transition granularity — log every micro status flip, or the meaningful ones (gate, doing, done)?
   Start with the meaningful ones.
3. Analytics surface — deferred (see above).
