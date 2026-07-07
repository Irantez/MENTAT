# Cadence (time system) — tenant template

Tenant values come from `mentat.config.yml` via `{{config.*}}` (see `../conventions.md`).
Nothing here is hardcoded to one user.

The working day = **`m-morning` open → `m-sleep` close** — *any clock time*, **no fixed wall-clock
window**. The weekly wall applies on **`{{config.cadence.workdays}}`** (working days).
**`{{config.cadence.placement_window}}`** survives only as `m-morning`'s **soft default placement
window** (where it auto-lays blocks onto the calendar) — fully overridable, **not** a wall boundary.

Deep blocks: **`{{config.cadence.deep_blocks_per_day}}`/day, `{{config.cadence.block_len}}` each,
`{{config.cadence.reset_len}}` reset between.** **Each block is attributed to one project/area** (not a
single task); inside it the user decomposes / refines / builds / executes across that project/area's
tasks. The block (open→close) is the wall unit — see `log-writer.md` §3.

Weekly focus budget: **`{{config.cadence.deep_wall_weekly_h}}h` deep work (hard wall)** — debited by
**block elapsed**, never by task completion. **Deep is conferred by the block, not a task tag** (no
gate-time deep/light prompt; `deep-by-block.md` model). Light work runs
**outside** the block cadence and is a **residual, not a tracked bucket:**
`light = (close − open) − deep − rest` per day (`log-writer.md` §5). Off-block work is classified
deep-or-light **at done** (`log-writer.md` §7).

**Non-working days are off-wall (optional, counted, not walled).** The wall is
`{{config.cadence.workdays}}` only. A day outside the workdays opens `day_type: off-wall`:
`m-morning` / `m-sleep` run on it just like a working day, but it carries **no wall budget** and
its deep hours feed **`deep_offwall`** (a cumulative counter), never the wall. Same for a block run
**outside the day's open→close span** on a working day (before the morning open / after the
`m-sleep` seal) — tag its close `(off-wall)`. The hours are **recorded and surfaced** without
expanding or debiting the weekly wall. Detail: `time-log.md` § Off-wall days.

Fixed habits:
- Weekly review & lock: **`{{config.cadence.review_slot}}`**.
- Weekly close + energy review: **`{{config.cadence.close_slot}}`**.
- Reset (`{{config.cadence.reset_len}}`) — content chosen daily: walk / stretch / read / tidy / errands.

Planning rules:
- Prime-time first block = the top of the priority order (a Now! fire if any, else important+urgent).
- Batch by project, **≤2 switches/day** (one project/area per deep block reinforces this).
- Calls + prep counted as **light** (they sit in the residual) unless
  `{{config.toggles.calls_count_toward_deep}}` is set.
- **Calls are fixed geometry:** immovable and not shortened; deep blocks schedule *around* them. Only
  the user changes a call, and only with stated reasoning — the engine never moves one.
