# Budget engine — calendar-aware dual-budget computation — tenant template

The **runtime procedure** the agent runs (inside `m-morning`) to turn `budget-model.md`'s formulas
into live numbers, given the day's calendar and the current selection. `budget-model.md` is the *what*
(formulas + values); this is the *how* (the steps the agent executes against real data, and where the
outputs land in `today.md`).

> **Tenant values are config-driven.** The wall, block geometry, workdays, rest target, and calendar
> account come from `mentat.config.yml` via `{{config.<path>}}` (see `../conventions.md`)
> — never hardcoded here. This engine holds **no** values of its own; every number traces to
> `budget-model.md` / `cadence.md` / config.

Pure agent-side logic per `dashboard-spec.md`. Reads the task tree + GCal + the habit catalog; writes
the two budgets into `today.md`.

## Where it sits in the seam (Fluid Systems)
- **Engine owns the scalar budget** — *how many* deep/rest hours today (a pace function of the week,
  plus one calendar-aware debit). It is **window-blind**: it does not place blocks or read event
  *geometry*.
- **Scheduler (`scheduler.md`) owns the geometry** — *where* blocks physically fit around pre-existing
  events, and is the **final fitter** (may place fewer blocks than the budget allows; overflow
  redistributes). It **reads** `deep_budget_day` from here, never recomputes it.
- One read of the calendar, two projections: the engine takes the *hours* (→ `calendar_committed_deep`);
  the scheduler takes the *times* (→ where to fit). Keeping that split is the "one engine, one place"
  guardrail from `dashboard-spec.md`.

## Inputs
| input | source |
|---|---|
| `deep_week_wall` = `{{config.cadence.deep_wall_weekly_h}}`, deep block = `{{config.cadence.block_len}}`, daily cap = `{{config.cadence.deep_blocks_per_day}}` × `{{config.cadence.block_len}}`, resets baked from `{{config.cadence.reset_len}}`, rest target | `cadence.md` / `budget-model.md` (← config) |
| `deep_week_used` | **Single read** of the current week's `_week.md` `deep_used` (cumulative deep hours done/locked **earlier this week**) — the weekly log is the authority (`time-log.md`); **no tree scan**. `_week.md` is kept current by two recompute-safe writers: `m-weekly-review` at close/lock, and `m-morning` on open (Σ this week's finalized dailies' `deep_done`) so a **mid-week** read is live. Deep-vs-light is already resolved in the dailies' transitions (the `deep +Xh` deltas), so there's **no engine-side `kind` filter / over-count**. |
| `workdays_left` | remaining `{{config.cadence.workdays}}` this week **including today** |
| today's GCal events | GCal MCP `list-events` for today, working window only |
| current selection | checked deep tasks + checked habits in `today.md` |
| habit costs | the habit catalog (`3-resources/habits.md`, if the tenant keeps one) |

Week boundary = the first workday (the `{{config.cadence.review_slot}}` review locks it), per
`cadence.md`.

## Procedure

**1 — Deep budget (pace, capped), per `budget-model.md`:**
```
deep_week_remaining = deep_week_wall − deep_week_used
pace                = deep_week_remaining ÷ workdays_left          # incl. today
daily_cap           = deep_blocks_per_day × block_len
deep_budget_day     = min(daily_cap, pace) − calendar_committed_deep    # hour ceiling
```
`deep_budget_day` is an **hour ceiling**, not a block count — the scheduler fits whole
`{{config.cadence.block_len}}` blocks **under** it. A sub-block remainder is **not lost**: it stays in
`deep_week_remaining` and redistributes to later days (the engine recomputes it next run; never bank it
in `today.md`).

**2 — `calendar_committed_deep` (the one calendar-aware debit):** sum the deep-work hours of
**pre-existing** events on today's calendar that classify as deep (see *Event classification* below).
**Exclude blocks this engine/scheduler locked today** (those carry a `calendar_event_id` written back
to a task) — on a re-run they *are* the selection being recomputed, not a fresh commitment, so
counting them would double-debit. `m-morning` fully overwrites `today.md` each run; this keeps the
debit idempotent.

**3 — Rest budget (floor/target), per `budget-model.md`:**
```
rest_selected_habits = Σ(selected habit cost) ÷ 60       # minutes → hours, from the catalog
rest_selected        = baked_resets + rest_selected_habits   # baked_resets from the day's reset slots
rest_to_target       = max(0, rest_target − rest_selected)   # 0 = floor met (✓); not a cap
```
Rest is a **target, not a cap** — over is fine. The day's resets count automatically; checked habits
are the flex that closes the gap. (`rest_target` is a per-tenant value — default in `budget-model.md`
until promoted to config.)

**4 — Derived remaining (never stored stale — computed on read/render):**
```
deep_remaining = deep_budget_day − Σ(selected deep estimates)
rest_remaining = rest_target     − rest_selected             # may go negative (over target, fine)
```

## Per-item delta = the cost token (no separate artifact)
The "per-checkbox cost" the cockpit shows is **not** a new store — it's the `· <estimate|cost>`
token the line grammar already carries (`dashboard-spec.md`). The engine's job is to **guarantee
every selectable line carries an accurate cost**, so toggling any box has a known, local effect:
- a deep candidate's cost = its `estimate` (debits `deep_remaining`),
- a habit's cost = its catalog `cost` in minutes (debits `rest_to_target`).

The renderer (and the agent) then computes live remaining as `budget − Σ(checked costs)` straight from
the lines — the cost *is* the delta. This keeps the agent the single writer and avoids a redundant
delta artifact (contract-over-extra-state, per the spec's Fluid Systems guardrails).

## Output → `today.md`
Frontmatter (per `dashboard-spec.md` mapping):
```yaml
deep_budget_day:          # computed (step 1)
deep_week_wall:           # {{config.cadence.deep_wall_weekly_h}} (ref, not re-baked)
deep_week_used:           # single read of `_week.md` `deep_used` (input; no tree scan)
rest_budget_day:          # rest target/floor (budget-model.md)
calendar_committed_deep:  # computed (step 2)
```
`deep_remaining` / `rest_to_target` are **derived on read**, not written to frontmatter (they go
stale the instant a box toggles). Body lines: ensure each deep candidate + habit carries its cost
token (step "Per-item delta").

**⏱ Time read (absolute-instant rule).** When reading any event's start/end, take the explicit offset
GCal returns in `start.dateTime`/`end.dateTime` (the **absolute instant**) — **never re-derive the
offset from the event's named `timeZone`.** A stored zone offset can disagree with the name (an event
booked in one offset while the zone's *current* offset differs — e.g. across a DST boundary — so
re-applying the named-zone offset to the wall-clock time would shift the event by an hour). Parse the
offset-bearing `dateTime` as-is. Duration (the hours this engine debits) is `end − start` on those same
instants — offset-agnostic, but read both ends the same way. If an event ever lacks an offset (named
zone + naive time only), **flag it, don't guess an offset.**

## Event classification
Which pre-existing calendar events debit which budget. Read the **start of each event's description
(body)**; apply in this precedence:

1. **Description starts with `[#deep]` → deep** — a deliberate deep-work commitment the user booked;
   debits `calendar_committed_deep`.
2. **Description starts with `[#rest]` → rest** — feeds `rest_selected`, not the deep debit.
3. **Otherwise → neutral geometry** — occupies a time slot the scheduler fits around, but debits
   **neither** budget. **Calls + prep land here:** per `cadence.md` they're the outreach bucket,
   **not deep hours**, so they do **not** debit the deep budget — they only consume the window. A
   call-heavy day is absorbed by the scheduler's final-fitter geometry (fewer blocks fit → overflow
   redistributes), keeping the deep budget a pure pace number. (Light work no longer gets a calendar
   event — `deep-by-block.md`: it's a plain residual list, `dashboard-spec.md` § Light work — so nothing
   light lands in this neutral-geometry bucket.)

Markers live in the **description**, not the title — the title stays free (and the `[<Client>]`
*title* tag keeps its separate call-prep meaning from `../conventions.md`; the two don't
collide).

**Task-level deep — by block, not a tag** (`deep-by-block.md`). The above classifies *calendar events*;
for *tasks*, deep is conferred by the **block**: a `todo` task is deep when its project/area is blocked
today (block agenda), not by any tag. Tasks of non-blocked projects are light (residual). The wall is
debited by **block** `open→closed` elapsed (`log-writer.md` §3) — `deep_used` sums block deltas, never a
per-task tally — which resolves the old "all done/locked tasks count" over-count.

**⚑ Mentat-adjustable knob:** whether **calls/prep count toward the deep budget** is the
`{{config.toggles.calls_count_toward_deep}}` toggle. Keep it a per-tenant config toggle, **not baked**.

Forward link: when the scheduler creates its own GCal blocks it should write `[#deep]`/`[#rest]`
into their descriptions, so the calendar is self-describing and a re-run classifies them uniformly
(they're still excluded from *this* debit as engine-locked — step 2 — but the marker keeps the rule
total).

## Fluid Systems / Mentat notes
- The engine stays a function of `(tree, week-position, today's calendar, selection)` — it reads the
  classifier's pool but **not** its quadrants, and never touches block geometry. Slow (budget math)
  isolated from fast (the day, the placement).
- All tunable values live in `cadence.md` / `budget-model.md` (← `mentat.config.yml`), not here — so the
  **wall, daily cap, rest target** stay one-place-adjustable. The engine references them by name; it
  bakes none.

## Where this runs
The procedure is executed by `m-morning` when it writes `today.md`. This file is the spec.
