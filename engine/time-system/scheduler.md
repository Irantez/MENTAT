# Scheduler — fit the rhythm, lock the calendar — tenant template

The **final fitter + the lock**. Takes the budget-bounded, window-blind selection and lays it as a
fixed **deep–rest–deep–rest** rhythm into today's working window, fitting around pre-existing events,
then writes the confirmed plan to Google Calendar. Pure agent-side logic per `dashboard-spec.md`.

> **Tenant values are config-driven.** Block/reset geometry, the placement window, workdays, the
> after-call rule, and the calendar account come from `mentat.config.yml` via `{{config.<path>}}` (see
> `../conventions.md`) — never hardcoded here.

Depends on: `budget-engine.md` (the `deep_budget_day` ceiling it fits under — read, never recomputed).
Consumes the priority-ordered deep set + checked rest picks from `today.md`.

## Seam (Fluid Systems)
- **Selection owns WHAT** (the set, bounded by `deep_budget_day`, window-blind).
- **This owns HOW** (the timeline) and is the **final fitter**: it places only as many picks as
  **physically fit** around pre-existing events; overflow drops back to unselected and its budget
  redistributes (`budget-model.md`).
- **Budget-engine owns the scalar** — the scheduler **reads** `deep_budget_day`, never recomputes a
  budget (the "one engine, one place" guardrail). It reads the calendar only for **geometry** (event
  start/end), the engine reads it for **hours** — one `list-events` pull, two projections.

## Config — per-tenant, adjustable (NOT baked)
Named knobs; current values come from `mentat.config.yml` via `cadence.md`. Keep them referenced by
name, never inlined into skill prose.

| knob | value (from config / `cadence.md`) | note |
|---|---|---|
| `deep_len` | `{{config.cadence.block_len}}` | the deep half of the **deep-rest ratio** |
| `rest_len` | `{{config.cadence.reset_len}}` | the rest half of the ratio (the cadence "reset") |
| `max_deep_blocks` | `{{config.cadence.deep_blocks_per_day}}` / day | |
| `work_window` | `{{config.cadence.workdays}}` `{{config.cadence.placement_window}}` | soft **placement** default — where blocks auto-lay; **NOT** the wall boundary (the working day = `m-morning` open → `m-sleep`, any clock time). Elastic per day-type is a later refinement; v1 uses the fixed window |
| `after_call_rule` | slot after a call → `{{config.toggles.after_call_slot}}` | adjustable knob |
| `block_order_policy` | priority-first, batch-by-project tiebreak (≤2 switches/day) | |

## Inputs
- From `today.md`: the checked deep set (in selection order Now!→Q1→Q2→Q3→Q4), the checked rest
  picks, and `deep_budget_day`.
- Pre-existing GCal events today (GCal MCP `list-events`, within `work_window`) **excluding
  engine-locked blocks** (those carry a `calendar_event_id` written back to a task — they're the plan
  being recomputed, not obstacles). A **call** = an event with **other participants** (attendees beyond
  the user) — used here for **geometry only** (the `after_call_rule`). Calls do **not** touch the budget
  (outreach, not deep — `cadence.md`; `budget-engine.md` § Event classification).
- **⏱ Read times by absolute instant.** Geometry comes from the explicit offset GCal returns in each
  event's `start.dateTime`/`end.dateTime` — **never re-derive the offset from the event's named
  `timeZone`** (a stored offset can disagree with the name across a DST boundary: trusting the name
  shifts the gap and the fitter would overlap or misplace a block). Parse the offset-bearing `dateTime`
  as-is; carve gaps on those instants. No offset present (named zone + naive time only) → **flag it,
  don't guess.** Same rule as `budget-engine.md` — one calendar read, two projections, one
  time-interpretation contract.

## Algorithm — lay the rhythm (no margins / no bin-packing)

**1 — Block count from budget:** `n_deep = min(max_deep_blocks, floor(deep_budget_day ÷ deep_len))`.
This is how many deep blocks the budget *allows*; the fitter may place fewer if the window is too
full.

**2 — Carve free gaps:** sort pre-existing events by start; the `work_window` minus those events =
ordered free gaps `[start, end)`. **Never move a pre-existing event.**

**3 — Walk the rhythm into the gaps.** Cursor = window open; `next = deep` (the day starts deep):
- Cursor hits a pre-existing event → advance cursor to its end. If that event was a **call**, set
  `next = rest` (the `after_call_rule`).
- Else place a slot of `next` length (`deep_len`/`rest_len`) at the cursor **iff it fits whole**
  before the next event / window end:
  - fits → place it, advance cursor by its length, flip `next` (deep↔rest); count deep blocks.
  - a **deep** slot doesn't fit the remaining gap → **skip to the next gap** (don't shrink the block;
    no bin-packing); keep `next` as-is.
- Stop at `n_deep` deep blocks placed or window exhausted.

Yields an ordered list of placed **deep** and **rest** slots, each a time range.

## Fill the placed slots (final-fitter assignment)
**Deep slots — priority order, the final trim:**
- **In-flight first.** A `doing` task whose project is being blocked (carried in pre-checked by
  `m-morning` step 4) is already running — its **project/area gets the prime block**, placed ahead
  of everything, reconciling that block's existing event by description (`[#deep]` + slug; **never
  duplicate**). It is not re-gated and not overflowed away; its block keeps its slot.
- Fill in selection order (Now!→Q1→…→Q4). **Block 1 = prime time = top of that order** — a Now!
  fire if any, else Q1. Later/evening blocks continue down the order.
- **`block_order_policy`:** priority dominates; as a **tiebreak only**, reorder adjacent picks to keep
  same-project deep blocks contiguous (target ≤2 project switches/day). Never reorder past the
  prime-time/Now! rule.
- **Overflow:** picks selected with no slot to land in → **uncheck** in `today.md` (back to
  unselected); their estimate stays in `deep_week_remaining` and **redistributes** to later days
  (`budget-model.md`). **`log()` what dropped** — never silently truncate a call-heavy day.
- **One project/area per block; tasks are its agenda.** A `{{config.cadence.block_len}}` block serves a
  **single project/area**; its checked deep tasks are the **agenda worked inside it** (several small
  tasks summing within the block window is normal, not overflow). They are **not** partitioned into
  sub-events — the block is **one** calendar event (the lock, below). `block_order_policy`'s
  batch-by-project rule is what makes each block single-project (not just a tiebreak).

**Rest slots — *content* late-bound, slot placed at confirm:**
- **"Late-bound" refers to the slot's *content* (which habit fills it), NOT the calendar event.** A
  planned rest slot is placed on the calendar at confirm exactly like a deep block — it yields a
  `[#rest]` event (the lock, below) whether or not a habit is chosen. **Never leave a planned rest slot
  off the calendar** as "paper-only / bind later" — that's a misread that silently drops rest blocks. An
  unfilled slot still gets an event, titled with the empty `[rest]` placeholder; the habit can be
  chosen/edited in later (that's the late binding).
- Fill from a rest feed if the tenant has one (e.g. a fitness schedule, a cook/menu subsystem), or a
  checked manual habit. **Any such feed is optional → non-blocking**; until one exists, a rest slot
  holds a checked manual habit or an empty **`[rest]`** placeholder block.
- A multi-part rest activity may span **several** rest slots — tolerate multi-slot fills; that's
  expected, not overflow.

## The lock — only on `status: confirmed`
Placement (everything above) runs every `m-morning` so the renderer can show block times in
**draft**; the calendar write happens **only when the user confirms** (`dashboard-spec.md`: only on
confirm does the agent write GCal).

On confirm, reconcile GCal to the plan (**idempotent**). **The event unit is the deep block — the
project/area, not the task**: one GCal event **per block**, spanning the block's slot. A rest slot
yields one event for its habit/`[rest]`. Tasks worked inside a block get **no** calendar event of their
own.
- Each event:
  - **Title:** deep = the **project/area** (no `[<Client>]` tag — that's for calls, per
    `../conventions.md`); rest = the habit name or `[rest]`.
  - **Description:** stamp **`[#deep]`** / **`[#rest]`** at the start (the forward-link from
    `budget-engine.md` — makes the calendar self-describing so re-runs classify uniformly) and the
    **project/area slug** for round-trip.
  - **Times:** deep = the block's slot range; rest = the slot's range.
  - **Account / calendar:** `{{config.calendar.mcp_account}}` /
    `{{config.calendar.default_calendar}}`.
- **Round-trip:** record the block's event id as `ev:` on its line in `today.md` / the daily Plan freeze.
  Deep **tasks** carry **no** `scheduled`/`calendar_event_id` (they aren't individually scheduled).
  **Prep tasks** are now the only task-owned events (write back their `scheduled` +
  `calendar_event_id` as before). *(Light work gets no event — `deep-by-block.md`.)*
- **Idempotency:** match a deep-block event by its self-describing description (`[#deep]` + the
  project/area slug) within today's window — **edit, never duplicate**. `m-morning` overwrites
  `today.md`; the scheduler reconciles: update kept blocks, create new ones, **delete** block events
  dropped from today's plan (overflow/unselected).
- **Block close ≠ delete.** A block's event **stays** on the calendar as the record of that block;
  closing the block (`open→closed`, `log-writer.md` §8) only writes the wall delta. **On a deep task
  `done`:** there is no per-task event to delete (tasks aren't scheduled) — reconcile-on-done just
  clears any stale fields + plan refs (`../conventions.md`). The **light pick / prep**
  events keep the ownership-safe delete: engine-owned (description starts `[#deep]`/`[#rest]` and/or
  carries the task `id`) → delete + blank; foreign (`linked_call_event_id`) → never deleted.

## Edge cases
- **Call-heavy day:** fewer than `n_deep` blocks fit → place what fits, overflow the rest, `log()` it.
  (Calls don't debit the deep *budget* — outreach, per `cadence.md`; the budget stays a pure pace
  number and the geometry alone absorbs the day, overflow redistributing to later days.)
- **Pre-existing event over prime time:** block 1 lands in the first *available* deep slot (after the
  event, and after a rest if it was a call). The Now!/top pick still takes that first slot.
- **Rest-only day** (no deep picks): lay rest blocks alone.
- **Draft, not confirmed:** compute + show placement; write **no** calendar.

## Open / provisional
- `after_call_rule` (→ `{{config.toggles.after_call_slot}}`) lives as a knob so changing it is a config
  edit, not a logic rewrite.
- Elastic day-types (a window that flexes for, say, a fitness block) are a later refinement; v1 uses the
  fixed window. Fold in when the tenant locks such a schedule.
- Special call-window automation is deferred; until then calls stay **pure neutral geometry** and any
  to-be-automated tasks take **normal deep slots** — no special-casing here.

## Where this runs
Executed by `m-morning`. This file is the spec.
