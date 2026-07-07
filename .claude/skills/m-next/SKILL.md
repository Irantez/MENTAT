---
name: m-next
description: Open your next deep block — close the one you're leaving, journal the new block open, pull its project/area context, then stand by to work it on the user's lead. The per-block beat between m-morning and m-sleep. Use whenever the user starts a new work block, says "what's next", "open my next block", or sits down to focus. Mentat ops tree only.
---

# m-next — open the next block

The **per-block opener** — the runtime beat that sits *between* `m-morning` (plan the day's
blocks) and `m-sleep` (seal the day). `m-morning` lays the deep–rest–deep rhythm into the
calendar; `m-sleep` finalizes the actuals; **m-next is what you run each time you sit down
to a block.** It operationalizes `m-morning` **step 9** ("run the day, block by block") and
`log-writer.md` **§3** (open a block) as a deliberate, invokable action: close the block you're
leaving, open the next one, journal both, load the block's project/area context, and **stand by** —
ready to work it on the user's lead.

Like its siblings, this skill **sequences** the time-system specs; it does **not** restate them
(single source, no drift). Block-open / block-close / over-block mechanics live in
`engine/time-system/log-writer.md` (open + transitions §3, block-close + over-block guard §8,
reconcile-on-done §7); block geometry (`{{config.cadence.block_len}}` deep,
`{{config.cadence.reset_len}}` reset, one project/area per block) in `cadence.md`; the live cockpit is
`today.md`. **If a spec and this file disagree, the spec wins.**

**Guard:** Mentat ops tree only (`{{config.paths.repo_root}}`; the PARA tree + `conventions.md`
present). Otherwise stop.

All targets (the `{{config.cadence.deep_wall_weekly_h}}h` wall, block length, reset interval,
placement window) come from `cadence.md` / `budget-model.md` — **referenced, never re-baked**
(productization watch-list #2).

## Modes

- **`open` (default)** — the full beat: close the open block (if any) → identify + open the next →
  pull context → stand by. Writes the journal + updates `today.md`. The calendar geometry was set by
  `m-morning`; m-next opens against it.
- **`peek`** (`m-next peek` / "what's next", "don't open it yet") — **read-only look-ahead.**
  Show the next block (project/area + slot + agenda) and a light context brief **without** closing
  the current block, journaling, or touching `today.md`/GCal. For loading up before you actually
  start. No state change at all.

If the user names no mode, default to `open`.

---

## The run

### 0 — Resolve state (precondition)
- `get-current-time` → now (the real open/close stamp; `log-writer.md` §3) + today's date + ISO week
  → resolve today's daily `log/<week>/<date>.md` and `today.md`.
- `list-events` for today (calendar `{{config.calendar.default_calendar}}`, account
  `{{config.calendar.mcp_account}}`) → the calendar geometry: the `[#deep]`/`[#rest]` block events
  (`m-morning` created them) and any fixed calls. `today.md`'s `## Deep work — block plan` is
  the **plan of record**; GCal anchors the slots + each block's `ev:`.
- **Preconditions (don't fabricate a plan):**
  - **No `confirmed` `today.md` / no block plan** → there's nothing to open. Say so and point to
    **`m-morning`** (plan the day first). Don't invent a block here.
  - **All deep blocks already `[x]` closed** → the day's blocks are spent. Surface that and point to
    **`m-sleep`** (seal the day) — don't open another block past the plan unless the user
    explicitly wants one (then it's an off-plan block they're choosing; treat its slot honestly —
    after the `m-sleep` seal it's `(off-wall)`, `log-writer.md` §8).

### 1 — Close the block you're leaving (if any)  → `log-writer.md` §8
"Open my **next** block" implies the current one is done. If a block is still `open` (a
`(scheduled)→open` line in the daily with no matching `open→closed`; `[/]` in `today.md`):
- **Prompt the user** for what was done in it + confirm the close time (default = now). Never
  auto-close and never self-credit — the user closes the block.
- Write the close line (§3 grammar): `HH:MM  <slug>  open→closed   deep +Xh; <what was done>`,
  `Xh = close − open` (exact, no floor) = **the wall debit**. **Off the day's open→close span**
  (before the `m-morning` open / after the `m-sleep` seal) or an off-wall day → tag it
  `(off-wall)` (feeds `deep_offwall`, not the wall; §3/§8).
- Mark that block `[x]` in `today.md`'s plan.
- This is also the **over-block guard** path (§8): if the leaving block ran past its scheduled end,
  the close line just carries the real elapsed — note it, don't re-plan around it unless the user
  asks.

If no block is open, skip cleanly.

### 2 — Identify the next block
The **next unstarted deep block** by slot time in `today.md`'s `## Deep work — block plan` (the
schedulable + wall unit; one project/area each — `cadence.md`).
- **Reset first?** If a `{{config.cadence.reset_len}}` reset sits before that deep block, surface it
  as geometry — *"reset before block 2"* — so the user takes it. m-next's
  open/context/stand-by is for the **deep block**; a reset needs none of that. (Run m-next when
  you sit down to the deep block.)
- **Unshaped block (e.g. "block 3 — TBD, shaped during block 1").** If the next block has no
  project/area assigned yet, **shape it lightly with the user**: name the project/area for the block
  and its agenda (its checked deep `todo` tasks for that project, `due → priority → estimate`). This
  is a *light* assignment of an already-planned slot — **not** a re-plan. Defer any real re-budgeting
  / re-fitting (slots moved, blocks added/dropped) to **`m-morning`**; m-next places
  nothing new into the day. Don't gate, don't decompose, don't invent scope.

### 3 — Open it  → `log-writer.md` §3
- **Journal the open** at the real `get-current-time` now: `HH:MM  <slug>  (scheduled)→open   block
  start; scope: <the block's agenda>` (`ev:<id>`). No wall delta — the open stamps the block-start
  clock; the wall is debited on close (§1 / §3). Dedup-safe (§4: `HH:MM + id + from→to`).
- **Mark `today.md`** — set that block's line `[/]` + an `OPEN (going now)` marker (the live cockpit
  mirrors the journal; the daily's `## Plan (as confirmed)` line for the block follows the same
  `[/]`).
- **Reconcile the GCal event** (don't duplicate): match the block's event by its self-describing
  description (`[#deep]` + project/area slug) within today's window, or its recorded `ev:`. If the
  user is starting **materially off the planned slot** (more than the reset interval early/late),
  **offer** to nudge the event to the real start so the calendar reflects reality — these blocks are
  engine-owned, so they're movable; **offer, never auto.** **Never move a call** (fixed geometry —
  `cadence.md`). Default: leave the event, the journal carries the real start.

### 4 — Pull the block's context
Load the project/area so the user can start immediately. Read, then present a **tight** brief (not a
dump):
- The block's **project/area** — its `_project.md` (scope, status, deadline) for a `1-projects/`
  block, or the area's note for a `2-areas/` block.
- The block's **agenda tasks** — each checked deep task's file (title, body, sub-steps, estimate,
  links, any flags/blockers). Surface what's `doing` (carried in from a prior block — pick up where
  it was left), what's `blocked` and why, and the top-priority task to open with.
- **Recent project signal** — the latest note / relevant resource for that project, so the block
  starts with current state, not stale assumptions.
- **Read-time reconcile-on-done backstop** (`log-writer.md` §7): if an agenda task reads `done` while
  still carrying `scheduled` / a live `calendar_event_id` / a stale plan ref (e.g. closed
  off-cockpit), run the **same** reconcile routine now — don't surface a done task as live work.
  Idempotent.
- Every task line carries its **project** — a bare id/title is illegible.

### 5 — Stand by
Present the open block + agenda + context brief, then **stand by**: ready to work the block on the
user's lead. **Do not auto-start tasks** — `todo → doing` is the user's pick (the moment they
actually start one, journal `todo→doing  (start)`, §3). m-next is the launch pad, not the
autopilot: it opens the block and loads the context; the user directs what gets worked. End on a
short *"ready — what do you want to open with?"*, then wait.

---

## Idempotency
Re-running m-next on the same already-open block **re-presents** the context and **stands by
again** — it does **not** re-journal (the open line dedups on `HH:MM + id + from→to`, §4) or
double-mark `today.md`. The block-close (§1) likewise dedups its `open→closed` line. `peek` never
writes. Safe to run repeatedly; the journal's open/close lines are the truth.

## Not in scope
- **Planning / budgeting / placement** — m-next opens a block `m-morning` already planned;
  it never lays new blocks, re-budgets the day, or moves the rhythm. Heavy re-plan → `m-morning`.
- **Gating, decomposing, inventing scope** — it loads what exists; it doesn't promote
  `backlog → todo` (that's the morning gate) or fabricate agenda.
- **Closing the day** — sealing actuals (`deep_done` / residual light / `closed:`) is `m-sleep`
  / the next morning's open-step (`log-writer.md` §5). m-next closes *one block* to open the
  next; it doesn't finalize the daily.
- **Starting tasks** — `todo → doing` stays the user's call (step 5).

## Fluid Systems / Mentat
- **The block boundary is its own beat.** Pulling block-open out of m-morning's step 9 into an
  invokable action isolates a fast, frequent runtime move (sit down → open → context → go) from the
  once-a-day plan and close — optimal coupling, not minimal. m-morning's step 9 stays the
  description of record (and the backstop if m-next is skipped); m-next is the same
  mechanics reached deliberately, so there's no second source to drift.
- **Open ≠ autopilot.** Stand-by keeps the human in the loop at the block boundary — the agent loads
  context and waits; the user chooses what to work. The engine never self-starts tasks or
  self-credits the wall (the user closes blocks; §8).
- **One journal, derive the rest.** m-next only ever appends open/close transitions and mirrors
  `today.md`; actuals stay derived from the journal at close (`log-writer.md` §5) — no parallel
  tally.
- Plain dated markdown, greppable, no lock-in; targets referenced from `cadence.md` (productization
  watch #2).
