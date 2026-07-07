# Log writer — the append procedure (how/when the agent fills the time log) — tenant template

The **runtime procedure** the agent runs to fill the journal-model time log. `time-log.md` is the
**format contract** (what the files look like); this is the **how/when** (the steps the agent executes
to write them). Pure agent-side, plain markdown, append-only.

> **Tenant values are config-driven.** The wall, window, workdays, and calendar account are read from
> `mentat.config.yml` via `{{config.<path>}}` (see `../conventions.md`) — never
> hardcoded here. The log records **actuals** against those targets; it never copies the targets in.

Primary caller: **`m-morning`**. General rule: **any status change journals a transition** (§3).
`m-weekly-review` rolls the dailies into `_week.md` — that's the reader/owner side, not this
spec.

## today.md ↔ the daily log (the division this operationalizes)
- **`today.md`** = the **live, mutable cockpit** for today — fully overwritten each `m-morning`
  run (draft → confirmed). Forward-looking: budgets, selection, checkboxes, block plan.
- **the daily log** `log/<ISO-week>/<YYYY-MM-DD>.md` = the **permanent, append-only record** — created
  when the day opens, written *as events happen*, never wholesale-overwritten.
- "today.md lands in the daily on close" (`time-log.md`) operationalized: the daily's **Plan** freezes
  from today.md **at confirm**; its **Transitions** are written **live** through the day; its
  **actuals + `closed:`** stamp **at day-close**. No dual truth — today.md is editable/ephemeral, the
  daily is permanent/journal.

## Resolving the day's file
`get-current-time` → `<YYYY-MM-DD>` + ISO week `<YYYY-Www>`. Path =
`tree/2-areas/time-system/log/<week>/<date>.md`.
- **Week dir missing** → a **new week** is opening: run the **boundary catch-up (§1.0)** *first* — ensure
  the prior week(s) are `locked` before creating this one — then create the dir and instantiate `_week.md`
  from `_templates/week.template.md` (the weekly lock normally pre-creates it — the writer is robust if it
  hasn't).
- **Daily missing** → **open the day** (§1, which begins with the §1.0 catch-up).

## 1 — Open the day  (`m-morning` step 1, first run of the day)

**§1.0 — Boundary catch-up: walk the gap before opening today (the precondition).** `today` is the
**persistent, always-checked-out** working branch (the git model) — so "the branch exists / is checked
out" proves **nothing** about day-freshness. A run can land days after the last activity (a weekend, a
skipped day, a break away). **Before opening today, find the last-activity date** (the latest existing
daily `log/<week>/<date>.md`, and its close state) and **walk forward, closing every gap up to today, in
this order:**
1. **Close prior unclosed days.** Run *day-close* (§5) on **every** existing daily before today that
   lacks `closed:` — not just the single most-recent one (a multi-day gap can leave several open).
   **Never fabricate a daily for a day that was never opened** (weekends/skipped days have no journal —
   note, don't fake; `time-log.md`). Only existing-but-unclosed dailies get closed.
2. **Lock prior unlocked weeks before opening a new one.** If opening today means opening a **new week**
   (today's ISO week has no `_week.md` yet), every prior week up to it must be `locked` **first**. For
   each prior week whose `_week.md` is still `open`/`closed`, invoke **`m-weekly-review`** (the
   weekly lock) to lock it — **lock-then-open, never open-then-lock** (a new `_week.md` instantiated while
   the prior week is still unlocked is the exact ordering bug this guard prevents). The dailies are closed
   (step 1) before the lock rolls them up.
3. **Then open today** (the today-only instantiate below). Order matters: **close dailies → lock weeks →
   open new week → open today's daily.**

This makes the open **self-healing across any gap** — the always-on `today` branch can never mask an
unclosed day or an unlocked week, no matter how many days passed since the last run.

**Today-only guard.** A daily log is the record of a day that is *actually happening* — so it is
**opened only when the run's target day == the actual current date** (`get-current-time`). When
`m-morning` is **planning a day ahead** (the spent-window "plan the next working day" branch, or
any future target), **skip the instantiate (steps 3–5)**: that day's daily is born on *its own*
morning run, with *its own* real actuals. Budgets / window / `today.md` / GCal still key to the target
date — only the **journal** waits. Steps 1–2 below still run regardless (they reconcile the *real*
past + the running cumulative, which a day-ahead run shouldn't skip). *(Why: pre-creating a future
daily would seed a journal with no real elapsed and risk a premature day-close finalizing an empty
day.)*

1. **Finalize any prior open daily/week** → handled by the **§1.0 boundary catch-up** above: every
   unclosed prior daily is day-closed and every unlocked prior week is locked before this instantiate
   runs. This makes close/lock automatic — no separate skill invocation the user has to remember.
2. **Refresh the week's running cumulative, partitioned by `day_type`:** set the current `_week.md`
   `deep_used` = Σ this week's **finalized `working` dailies'** `deep_done` (`deep_remaining`
   derived), and `deep_offwall` = Σ this week's **finalized `off-wall` dailies'** `deep_done` **plus**
   any `(off-wall)`-tagged block deltas inside `working` dailies. Recompute, idempotent — this keeps
   `_week.md` the **live authority** for `deep_week_used` *mid-week* (the wall only — `budget-engine.md`
   reads `deep_used`, never `deep_offwall`, before computing today's pace). `m-weekly-review` owns
   `_week.md`'s lifecycle (close / lock / `## Days` / transitions digest); this is just the derived
   running numbers — same Σ-of-dailies recompute, so the two writers never drift.
3. Instantiate today's daily from `_templates/daily.template.md`: set `date`, `week`, **`day_type`**
   (`working` if `get-current-time` weekday is in `{{config.cadence.workdays}}`, else `off-wall`) and
   stamp **`opened: <YYYY-MM-DD HH:MM>`** (`get-current-time`) — the day's left edge, the denominator
   for residual light (§5). **(Today-only — skipped on a day-ahead run, per the guard above.)** The
   day can be opened by **`m-morning`** *or* on-demand by **any agent session that does work on an
   unopened day** (e.g. an off-wall session) — same instantiate, idempotent; `m-morning` isn't
   required for an off-wall day to get a journal home.
4. Fill the **budget header** by **mirroring** today.md's budget block (`deep_budget_day`, `deep_wall`
   ref, `deep_week_used`, `rest_budget_day` ref, `calendar_committed_deep`) — the same numbers
   `budget-engine` wrote to today.md, **mirrored not recomputed**. (`deep_week_used` traces back to the
   `_week.md` number refreshed in step 2 — one authority, no second source.) **On an `off-wall` day
   leave `deep_budget_day` empty** — non-working days aren't paced against the wall; `deep_wall` /
   `deep_week_used` still mirror in as *reference* (so the day shows where the wall stands), but the
   day adds **nothing** to `deep_used`.
5. **Idempotent:** if the daily already exists, *reconcile* the header (overwrite the budget block to
   match today.md's latest) — never duplicate the file or the header.

## 2 — Freeze the plan  (`m-morning` step 8, on confirm)
On the user's confirm, copy today.md's confirmed deep/rest block plan into the daily's
`## Plan (as confirmed)`. Latest confirm wins (overwrite that one section — "as confirmed" = the most
recent lock). The plan block + each block's hours **is** the placement/commitment record — no separate
"placement" transition line is needed.

## 3 — Append a transition  (live, whenever a status changes)
Grammar (from `time-log.md`): `HH:MM  <id>  <from>→<to>   <free note / ±budget>`.
- `HH:MM` = local time from `get-current-time` at the moment of the change.
- Append one line under `## Transitions`. **Append-only, never reorder** — canonical order is restored
  by sort-on-read (§6), not by file position.
- **Status-vocabulary-agnostic:** records *any* `<from>→<to>` pair — new states (`parked`, a `light`
  kind, …) need **no** schema change.

**The wall unit is the deep block, attributed to one project/area** (folder slug in the `<id>` slot).
A block opens, work happens across that project/area's tasks, the block closes — the **close line**
carries the wall delta.

**Which transitions get logged:**

| moment | transition | note / ±budget |
|---|---|---|
| open a deep block (step 9) | `<slug>  (scheduled)→open` | `block start; scope: <…>` — **no** delta; stamps the block-start clock |
| gate — the user approves a `backlog` candidate (step 7) | `t-…  backlog→todo` | `(gated)` — no deep/light tag set here (deep is block-conferred) |
| start a task inside the block | `t-…  todo→doing` | `(start)` — no delta; stamps the task-start clock |
| finish a task | `t-…  doing→done` | `exec +<elapsed>h; completed <date>` — elapsed = done − doing, exact, no floor; **calibration only, NO wall delta** |
| close a deep block (manual; or over-block guard §8) | `<slug>  open→closed` | `deep +<elapsed>h; <what was done>` — **elapsed = close − open = the wall debit** (on a `working` day, within open→close) |
| close a deep block on an **off-wall** day or outside the day's open→close span | `<slug>  open→closed` | `deep +<elapsed>h (off-wall); <what was done>` — same real elapsed, tagged `(off-wall)`; feeds **`deep_offwall`**, **no wall debit** |
| blocked / parked / other | `<from>→<to>` | free note |

**The deep block debits the wall — not the task.** The block is the wall unit: a deep block is
attributed to **one project/area**, and its `deep +Xh` delta is written on the **`open→closed`** line,
valued at **block elapsed = close − open** (exact minutes→hours, **no floor**). Inside a block the
user may decompose / refine / build / execute across that project/area's tasks; the block measures
their engaged deep time regardless. An **open** block (not yet closed) debits **nothing** until it
closes — the wall reflects real spend, not committed plan. **Cross-day:** a block spanning midnight
(rare) lands its elapsed on the close day's log; flag if it distorts a day, defer formalizing.

**Task `doing→done` lines = calibration, never the wall.** Task transitions are journalled inside the
block window, but done−doing elapsed logs as **`exec +Xh`** (execution time) carrying **no** wall
delta — it exists only to debias estimates against reality later. The **estimate** still drives
forward planning (today.md's `deep_remaining` preview + the scheduler's block-fitting); it is not the
logged actual; the 15-min floor is an **estimation** rule only.

**Deep is conferred by the block, not a gate tag** (`deep-by-block.md`). A task is
deep because it's **worked inside a deep block** (blocks are attributed to a project/area — §3 /
`cadence.md`); the gate sets **no** deep/light tag. The `deep` tag survives only as an **outcome
label** the agent applies to off-block work classified deep at done (§7). Work **not** done in a block
is the **residual light** (§5). Calls/prep are **fixed light geometry** (`cadence.md`): never deep,
scheduled *around* blocks, never moved/shortened except by the user with stated reasoning. (Whether
calls count toward the deep budget is `{{config.toggles.calls_count_toward_deep}}`.)

## 4 — Idempotent append (re-run safety)
Dedup key = **`HH:MM` + `id` + `<from>→<to>`**. Before appending, scan `## Transitions`; if a line
with the same key exists, **skip**. So re-running `m-morning` (which overwrites today.md freely)
never double-logs. The same key dedups any exact duplicate a union merge keeps (§6). Append is the
only mutation to an existing daily besides the header reconcile (§1.4) and the plan re-freeze (§2).

## 5 — Day-close (finalize the daily)
Triggered by `m-sleep`, by the next `m-morning` open-step (finalizes the prior open daily),
**or** `m-weekly-review` close.
1. **Close any open block first.** If a `(scheduled)→open` line has no matching `open→closed`, run the
   block-close (§3): prompt the user for what was done + confirm the close time, then write the line.
   The over-block guard (§8) normally catches this earlier.
2. Stamp `closed: <YYYY-MM-DD HH:MM>`; confirm `opened:` is set (the day's left edge).
3. Compute **actuals from the journal** (not a separate store):
   - `deep_done` = Σ the day's **`open→closed`** block deltas (`deep +Xh`). On a **`working`** day this
     is *the* wall figure (rolls into `deep_used`); on an **`off-wall`** day it rolls into
     `deep_offwall` instead — same Σ, different destination, set by `day_type`. (A `working` day's
     individual `(off-wall)`-tagged blocks also route to `deep_offwall`, not the wall.)
   - `rest_done` = Σ rest taken.
   - `light_done` = **`(closed − opened) − deep_done − rest_done`** — the **residual**; light is
     *derived*, never separately ledgered (calls and all other non-deep/non-rest day-time fall here).
     Floor at 0 if a short/odd day goes negative; flag if that recurs.
   - Task `exec +Xh` deltas are **not** summed into any actual (calibration only, §3).
   These feed the `_week.md` rollup (`m-weekly-review`).
4. `## Plan` + `## Transitions` are already in place — close just seals the actuals.

## 6 — Concurrency & merges (worktree-safe)
Worktree/branch agents may change task statuses and append transitions to the **same** daily the main
tree is also writing → two branches append to `## Transitions`, a classic merge conflict. Resolution =
**union-merge + sort-on-read**:
- **`merge=union` on the dated dailies** (`.gitattributes`: `log/**/20*.md merge=union`). On merge git
  keeps **both** sides' appended lines instead of raising a conflict. Scoped to dated dailies only —
  **never `_week.md`** (a recomputed rollup; union would corrupt its frontmatter) and never the
  templates.
- **Append-only, never reorder.** `## Transitions` is only ever appended to — lines are **never**
  rewritten or re-sorted *in place*. (Reordering in place would fight union merge — it'd re-keep the
  old lines on the other side too.) The raw file may sit mildly out-of-order after a merge; that's
  fine.
- **Canonical order = sort on read.** Any reader/rollup sorts by **`HH:MM`, then `id`, then
  `<from>→<to>`** — file position is **not** authoritative. Two same-minute lines from different
  branches get a deterministic, source-agnostic order.
- **Dedup on read** (full key `HH:MM + id + from→to`, §4) drops any exact duplicate union kept.
- **Branch writers append transitions only** — they must **not** rewrite a daily's frontmatter /
  `## Plan` or touch `_week.md` (those are main-tree `m-morning` / `m-weekly-review`). This
  keeps the only mergeable region the append-only tail, where union is safe.

## 7 — Reconcile-on-done (the `→done` transition is self-healing)
Contract: `conventions.md` § Time system (**Reconcile-on-done**). The moment a task becomes `done`,
its scheduling records contradict its state — the agent reconciles them **at the transition**, from
**any** path (morning run, mid-week, a manual flip the agent observes), via one shared routine.

On a `→done` transition, in order:
1. Stamp `completed: <today>` (current-state done-date).
2. Append the `doing→done` transition (§3): `exec +<elapsed>h; completed <date>` — elapsed = done
   `HH:MM` − the matching `todo→doing` `HH:MM` (exact, no floor). **This is execution time for
   calibration only — it carries NO wall delta** (the wall is debited by deep blocks' `open→closed`
   lines, §3, not by task completion). Idempotent via the §4 dedup key. *(Wall credit for the work
   lives on the block that contained it; off-span / off-wall blocks carry no wall delta, but their
   elapsed is **counted in `deep_offwall`**, not lost.)*
3. **Clear the schedule:** blank `scheduled` — a done task is scheduled for nothing.
4. **Clear the calendar, ownership-safe:** if `calendar_event_id` is **engine-owned** (event
   description starts `[#deep]`/`[#rest]` and/or carries this `id`) **and** the event still exists,
   `delete-event` (calendar `{{config.calendar.default_calendar}}`, account
   `{{config.calendar.mcp_account}}`); then blank `calendar_event_id`. If foreign or already
   cancelled/gone, **blank without deleting**.
5. **Void stale plan references:** any `today.md` / daily `## Plan (as confirmed)` freeze still listing
   the task as a live pick is reconciled so it no longer reads as to-do.

**Off-block deep/light — the at-done ask** (`deep-by-block.md`). If the task was worked **inside an
open deep block** (a block spanning its `doing→done`), it is deep **by the block** — **no ask**, and
**no task-level wall debit** (the block's `open→closed` line already debits the wall; don't
double-count). If it was worked **outside any open block** (or off-window), the agent asks the user
**"was this deep work?"** here, at the done transition — **not** at start:
- **Deep →** record it as a **block** for the task's project/area (reusing §8's "off-schedule deep work
  is a block"): write `<slug> (scheduled)→open` + `<slug> open→closed  deep +<elapsed>h` for the
  `doing→done` span, **retroactively** rather than opened live. Tag the close `(off-wall)` if
  off-window / off-wall (→ `deep_offwall`, not the wall). Apply the `deep` outcome label to the task.
- **Light →** residual, no entry (§5: span − deep − rest already absorbs it).

**Backstop (read-time, same routine).** A manual hand-edit to `done` with no agent session in the loop
skips steps 3–5 until the agent next sees the task. So whenever any run **reads** a `done` task still
carrying contradicting records (`scheduled`, a live `calendar_event_id`, a plan freeze), the agent
runs steps 3–5 then. This guarantees a working-day opening never surfaces work completed off-cockpit —
the gap is closed by the next read, not by a date-specific sweep.

## 8 — Block close + off-schedule (`m-sleep`)
Triggered by **`m-sleep`** (the interactive day-close). Two jobs: close the day's blocks, and
capture anything that happened off the plan.

**Close open blocks.** Any `(scheduled)→open` line with no matching `open→closed` → write the close
line (§3 grammar): `HH:MM  <slug>  open→closed   deep +Xh; <what was done>`, `Xh` = close − open.
Normally the user closes blocks **live** (the moment they leave a block); this is the backstop for any
they didn't. `deep_done` at day-close (§5) sums these block deltas — one journal, one Σ, no separate
store. **`m-sleep` seals the working day** — there is no fixed clock window; a deep block any time
between the `m-morning` open and this seal debits the wall (on a `working` day). Deep work
**after** the seal (or before the open) is off-wall (`deep_offwall`, never the wall) — to make a late
block count, close later.

**Off-schedule deep work is a block, not a category.** Focused refinement of the *system itself* —
harness logic, skill/spec design, the time system, `conventions.md`, PARA mechanics — done live in an
agent session is just **a deep block on the relevant area** (e.g. `time-system`): open it
(`(scheduled)→open`, real session start) and close it (`open→closed`, real elapsed) like any block.
There is **no separate `deep-admin` category** and no per-instance deep/light prompt for it — a block
is deep by definition. **If that session runs on an `off-wall` day or outside the day's open→close
span (before the morning open / after the `m-sleep` seal), tag its close `(off-wall)`** so its
elapsed feeds `deep_offwall`, not the wall (§3 / time-log.md § Off-wall days) — the block is just as
real, it simply doesn't debit the `{{config.cadence.deep_wall_weekly_h}}h` wall. It stays **the user's
call** whether a session counts as a block (the agent never self-credits silently); the agent may
*recognise* a session was substantially area-refinement and ask.

**Off-schedule light work is NOT time-logged.** Light is the **residual** (§5: span − deep − rest), so
IRL meetings, calls, errands, ad-hoc admin need **no** time entry — the day's span already absorbs
them. (IRL meetings remain light by `cadence.md`; if the user repeatedly treats a kind of IRL day as
deep, that's a *block* they open for it, and a recurring pattern flags a `cadence.md` amendment —
monitor, don't enforce.) What m-sleep *does* capture from off-schedule activity is **project
facts** — a decision, a lead, a commitment → **capture to `0-inbox/`** (lossless) for `m-process`
to route. m-sleep **captures, never processes/routes/invents** (the capture→process boundary
holds); correct an existing artifact in place **only** when the item is a direct fix to one.

### Over-block guard (manual-close-missed)
A deep block is closed **manually** by the user, before rest starts. If a block is still `open` at its
**scheduled end** (the rest-start boundary on the confirmed plan), the agent **prompts** — it does not
auto-close. The prompt offers: **freeze the current work state** + **schedule a continuation** to
another calendar slot. If the work is **`Now`** (`due ≤ today` / `now: true`), that may justify
**re-arranging the rest of the day's schedule** instead. Once the user agrees the freeze/schedule, the
agent writes the `open→closed` line (elapsed to the agreed close time) and reconciles the calendar
(create/update the continuation event; §7 ownership rules).

## Fluid Systems / Mentat
- **Reconcile-on-done = fix at the write, not the read.** The inconsistency is *created* by the
  `→done` transition, so it's healed there — one trigger for every done path, no per-reader sweep to
  forget. The read-time backstop is the same routine reached a second way, not a parallel mechanism
  (no drift).
- Append-only + **derive actuals from the journal** → one writer, no parallel tally to drift. today.md
  (fast/mutable) cleanly isolated from the daily (slow/permanent).
- **Block = wall unit; light = residual.** The wall measures the user's *engaged deep time* (the
  block), not the execution slice it used to. Light is *derived* (span − deep − rest), so there is
  **no light ledger to build or drift** — don't build what you can subtract. Task `exec` elapsed is
  kept journal-side for estimate calibration, cleanly separated from the wall.
- **No targets baked:** the header carries `deep_wall` / `rest_budget_day` as **refs** to `cadence.md`
  / config, never re-baked values (productization watch-list #2).
- Plain dated markdown, greppable, no lock-in — productizes cleanly.
