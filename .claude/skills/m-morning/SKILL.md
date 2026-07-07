---
name: m-morning
description: Build today's plan from the Mentat PARA tree and push deep blocks to Google Calendar — or run `review` for an orientation-only picture (captures + state, no auto-picks, no calendar writes). Use when the user wants to plan their day, see today's plan, lay out deep blocks, or "where are we" / "what should I work on". Mentat ops tree only.
---

# m-morning — the morning cockpit run

Builds today's plan and locks it into Google Calendar. **The agent owns all the logic; markdown is
the source of truth; time lives in GCal** (`engine/time-system/dashboard-spec.md`).
This skill is the **orchestration playbook** — it *sequences* the engine specs, it does **not** restate
their rules (single source, no drift). Read the linked spec for each step's detail; if a spec and
this file disagree, the spec wins.

**Engine specs.** Every spec this skill names by bare filename below — `dashboard-spec.md`,
`scheduler.md`, `budget-engine.md`, `budget-model.md`, `matrix-classifier.md`, `deep-by-block.md`,
`cadence.md`, `log-writer.md`, `time-log.md` — lives in `engine/time-system/`.
Resolve them there.

**Guard:** Mentat ops tree only (`{{config.paths.repo_root}}`; the PARA tree + `conventions.md`
present). Otherwise stop.

**v1 scope:** terminal-only. The web renderer is **deferred** (`dashboard-spec.md`) — `today.md` *is*
the data artifact; a renderer plugs in later reading the same file.

All personal numbers (the `{{config.cadence.deep_wall_weekly_h}}h` wall,
`{{config.cadence.placement_window}}` placement window, `{{config.cadence.block_len}}` blocks, rest
target) come from `cadence.md` / `budget-model.md` — **read them, never inline them here** (keeps the
per-tenant seam clean; productization watch #2).

## Modes

- **`full` (default)** — the complete run, steps 0–9: gather → classify → budget → **suggest → place
  → write → select → confirm/lock the calendar**. Ends with a locked GCal plan.
- **`review`** (`m-morning review` / "review flag") — **orientation only, no auto-picks, no
  calendar writes.** The user wants to *see where things are*, not be handed a plan. Run **steps 0–3
  only** (gather, incl. the capture ledger → classify → budget), then **render the "where we are"
  picture** and **stop**:
  - Budget standing (deep used / `{{config.cadence.deep_wall_weekly_h}}h` wall, remaining, workdays
    left) and today's **calls/fixed geometry**.
  - **`## Captures — last 7 days`** digest (the recency surface — distilled essences, § Captures),
    surfaced **high**.
  - **State of the tree:** ready (`todo`) tasks, in-flight (`doing`), **backlog by project** (counts
    — the ungated pile awaiting the wall gate), and the **inbox** (anything still `⚠ UNPROCESSED` /
    `⏸ hold`).
  - **Explicitly skip steps 4–8** (suggest / place / write `today.md` / select / confirm). **Touch
    nothing** — no deep-block picks, no `today.md` plan write, **no GCal writes**. The daily-log open
    (step 1) still runs — review is a *today* activity, so it opens **today's** daily (giving blocks /
    transitions a home), never a future day's.
  - **"Scaffold" = steps 4–8 ONLY; it never means skip the step-1 day-open.** When the user says
    *"don't scaffold the day,"* *"I'll review,"* or *"don't autopick,"* that's review mode — hold the
    deep-block **plan**, but **still open today's daily + refresh the week** (a real day always gets
    its journal). Skipping the open is a bug, not deference. If the day is opened **late** (work
    already happened), open it retrospectively and **backfill the transitions** for what's done —
    stamp at the real reconcile moment with a note when the exact activity time wasn't captured
    (never invent a precise time).
  - The one allowed side effect is any **direct action the user requests in the same breath** (e.g.
    "lock this call") — that's their explicit instruction, not an auto-pick.

If the user names no mode, default to `full`. "review", "just review", "where are we", "don't
autopick", "don't scaffold (the day)", "I'll review" → `review` (which **still opens the day** — see
above).

---

## The run

### 0 — Captures landed first (precondition)
Before gathering inputs, the morning's captures must be **in `0-inbox/`** so the plan can see them.
If there are **unprocessed captures** in the inbox, surface that and offer to run **`m-process`**
first — a capture made overnight is invisible to today's plan until it's routed (respect the
capture→process→plan boundary: this skill *plans*, it doesn't route). If the inbox is already clear,
this is a no-op and the run continues. (Captures arrive any hour, so `m-process` is runnable
on-demand outside the morning too.)

### 1 — Gather inputs
- `get-current-time` → today's date, weekday, and `workdays_left` (`{{config.cadence.workdays}}` incl.
  today).
- **Spent-window check (don't plan a dead day).** If `now` is **past the working-window end** (or too
  little of it remains to fit **≥1 deep block**, `deep_len` from `cadence.md`), today is spent — a
  plan for it would be all-overflow. **Prompt** the user (don't decide for them): plan today anyway,
  or plan the **next working day** (skip non-working days per `cadence.md`)? If they pick the next
  day, run the rest of this skill with that date as "today" for **window and budgets** — **but do
  *not* open a daily log for a future day** (only the actual today's run opens today's daily;
  `log-writer.md` §1). Default to asking only when the window is actually spent — a normal morning run
  skips this silently.
- Scan the tree: every task file under `1-projects/*/tasks/` and `2-areas/*/tasks/`. Enumerate the
  non-done task table (`status` / `project` / `priority` / `due` / `tags` / `estimate` / `id`) **and**
  the inbox status tally + unprocessed/hold list. For any per-task field not in that survey (`now`,
  `scheduled`, `calendar_event_id`), `Read` the specific file.
- `list-events` for today (calendar `{{config.calendar.default_calendar}}`, account
  `{{config.calendar.mcp_account}}`, working window) → pre-existing events (geometry **and**
  classification).
- **Open today's daily log + refresh the week rollup** → `log-writer.md` §1, which **begins with the
  boundary catch-up (§1.0):** close every unclosed prior daily and — when a **new week** is opening —
  lock every unlocked prior week (via `m-weekly-review`) *before* opening today (**lock-then-open**;
  `today` is persistent + always checked out, so branch-exists ≠ day-fresh). Then refresh the current
  `_week.md` `deep_used` + `deep_offwall` (Σ finalized dailies, partitioned by `day_type`), then
  instantiate `log/<week>/<today>.md` with its
  **`day_type`** (`working` on `{{config.cadence.workdays}}` / `off-wall` otherwise) and fill its
  budget header (mirrors today.md). **Instantiate the daily *only when the run plans today*** (target
  date == `get-current-time` date) — a **day-ahead** run keys window/budgets to the future date but
  **opens no daily** for it (born on that day's own morning). Idempotent.
- **Off-wall day (non-working day).** m-morning runs **exactly as on a working day** — gather,
  classify, suggest, place GCal blocks, confirm — with two differences: the day opens `day_type:
  off-wall` with **no `deep_budget_day`** (non-working days aren't paced against the wall), and on
  close its block hours feed **`deep_offwall`** (counted), never `deep_used`. The wall still shows as
  *reference* so the user sees where the week stands. Off-wall days are optional: no auto-prompt to
  plan one — m-morning just honours it when the user runs it on a non-working day.
- `deep_week_used` = a **single read** of the current `_week.md` `deep_used` (the weekly log is the
  authority — **no tree scan**; `budget-engine.md`).
- **Build the capture ledger (recency surface).** From the inbox tally (above) — the **dated**
  `0-inbox/*.md` files — select captures whose `captured:` date (fallback: the leading `YYYY-MM-DD` in
  the filename) is **within the last 7 days** (rolling, today inclusive). `Read` each selected capture's
  body to write its gist.
  **Then add `0-inbox/quick.md` — the dated-file filter structurally can't see it** (its captures are
  inline `- HH:MM — text` lines: no `captured:` frontmatter, no `YYYY-MM-DD` filename, so the date-window
  selection drops them). `Read` quick.md and surface **every** inline line as a capture: a line still in
  quick.md is **unprocessed by construction** (processing splits it into a dated file and removes it), so
  list them all as `⚠ UNPROCESSED` **regardless of the 7-day window** (the window only governs which
  *processed dated* captures get re-surfaced — pending quick lines always show); `m-process` already
  enumerates quick.md separately for exactly this reason. For each **dated** capture, parse:
  - **gist — the distilled essence, written by the agent.** Read the capture body and write **one
    tight `{{config.identity.working_language}}` line (~8–14 words) that states what the thought
    _is_**, so the user can evaluate it at a glance. It is a *distillation*, **not** a verbatim quote:
    a raw first line is often rambling, mid-sentence, or in another language — all useless at a
    glance. **Always render in `{{config.identity.working_language}}`** regardless of the capture's
    language (translate-and-distil; the point is instant evaluability, not fidelity to the original
    words). Equally **not** the `# …` heading (a voice capture's heading is just a timestamp) and
    **not** a label derived from the destination (*where it went ≠ what was thought*). Faithful to the
    capture — **distil, don't invent scope** (a vague capture gets a vague-but-honest essence, not an
    embellished one).
  - `captured` date, `type`, `status`, and — for processed ones — the routing destination (a
    **secondary** tag: `→ <dest>`) after the arrow in the `status: processed   # processed <date> →
    <dest>` breadcrumb. **Accept both arrow forms** — `→` (unicode) **and** `->` (ASCII); both appear
    in the wild, so a `→`-only parser silently drops routes.

  **Collapse re-send dupes** (breadcrumb says `… duplicate …`) and **collapse large same-destination
  batches** to one line with an **exact** count (count the files — never eyeball; `dashboard-spec.md`
  § Captures). Routing buries the raw thought in a project file; this ledger keeps recent thinking
  visible. Read-only — informational, no schedule/budget impact.

### 2 — Classify  → `matrix-classifier.md`
Sort the eligible pool (`status ∈ {backlog, todo}`, not already in today's deep plan) into
**Now! → Q1 → Q2 → Q3 → Q4**, ordered `due → priority → estimate`. Populates the **Candidates**
section of `today.md`.

### 3 — Budget  → `budget-engine.md` (formulas: `budget-model.md`)
Compute `deep_budget_day` (pace, capped), `calendar_committed_deep` (only `[#deep]`-marked events
debit deep; **calls/prep don't** — neutral geometry), and the `rest` target. These land in `today.md`
frontmatter; `deep_remaining` / `rest_to_target` stay **derived on read**, never stored.

### 4 — Suggest  → `dashboard-spec.md`
Propose today's deep **blocks by project/area**, not by a per-task deep tag (the `deep-by-block`
model; `engine/time-system/deep-by-block.md`): rank projects/areas by their `todo` tasks' matrix
priority and pre-assign each block to a project/area up to `deep_budget_day` (window-blind). **First,
carry in any `doing` task under its own project/area** — it's in-flight committed work, so its project
keeps a block rather than falling off; its estimate counts toward `deep_remaining` and the scheduler
reconciles its existing `calendar_event_id` (keep/move, never duplicate). Each block's **agenda = that
project/area's `todo` tasks** (`due → priority → estimate`); any task worked in the block is deep by
the block. **Light work is a plain residual list** (`dashboard-spec.md` § Light work): `todo` tasks of
**non-blocked** projects, surfaced for visibility — **no pick, no calendar event** — done in residual
time. A Now! fire still in `backlog` → surface **unchecked** at the top for the user to gate.
**Habits:** any habit the tenant tracks (from `3-resources/habits.md`, if present) is an **unchecked
manual** pick (the agent never auto-commits a habit); a habit fed by a standing accumulator list in
`3-resources/` is **offered** with its item count when that list is non-empty — *"groceries (N items)
— want a reset on this today?"* — still the user's by-feel choice, not an auto-prefill. If the tenant
keeps no habits file, this beat degrades to nothing.

### 5 — Place (final fitter)  → `scheduler.md`
Lay the **deep–rest–deep–rest** rhythm into the window **around** pre-existing events (never move one;
**calls are fixed geometry** — schedule around them, never move/shrink). **Each deep block serves ONE
project/area** (batch-by-project is the rule): assign each block **prime-time-first** by the priority
of its tasks (≤2 project switches/day); the block's **agenda** = that project/area's checked deep
tasks, worked *inside* the block. **The block — not the task — is the schedulable + wall unit:** the
calendar event and the `open→closed` wall debit attach to the block (`scheduler.md`). **Overflow** →
uncheck + `log()` + budget redistributes; rest slots are **content-**late-bound (which habit fills the
slot binds late / by-feel — the slot itself is still placed on the calendar at confirm, §8). Computes
block times even in draft.

### 6 — Write `today.md` (`status: draft`)
Fully **overwrite** `today.md`: frontmatter budgets + the **four** schedulable body sections (Deep /
Rest / **Light work** / Candidates) **+ the `## Captures — last 7 days` digest** using the **line
grammar** in `dashboard-spec.md`. **Light work** = the residual list (`dashboard-spec.md` § Light
work): in-flight `doing` non-`deep` tasks surfaced for visibility + the `todo` tasks of non-blocked
projects. No deep/rest debit; no calendar event. This is the plan the user sees. **Captures digest**
(`dashboard-spec.md` § Captures): render the step-1 ledger newest-first, placed after `## Light work`
(with the informational `## Fixed geometry` band), before `## Candidates`. It is **informational
only** (no budget/schedule debit). In the chat "where we are" review, **surface it prominently near
the top** (right after the budget/calls orientation) — never bury it, that's the whole point: routing
must not make a week's thinking invisible.

### 7 — The user selects
Present the draft. The user checks/unchecks deep picks + habits. **The dashboard IS the gate:**
checking a **`backlog`** candidate to include it today **promotes it `backlog → todo`** (the one
manual gate, the `{{config.cadence.deep_wall_weekly_h}}h` wall). **No tag prompt** (the `deep-by-block`
model): just set `status: todo` and **journal the transition** (`backlog→todo  (gated)`) to today's
daily (`log-writer.md` §3). Deep vs light is **not** chosen here — a task is deep if it's worked in a
block, and blocks are placed **by project/area** (step 4). Unchecking a pre-filled block drops it.
**Light work (residual list):** surface the `todo` tasks of **non-blocked** projects as a plain list
for visibility — **no pick, no calendar event**; the user does them in residual time. In-flight
`doing` light tasks are surfaced for visibility. Re-run steps 3–6 if the block→project selection
changed (budgets + placement update).

### 8 — Confirm → lock the calendar  → `scheduler.md` (lock)
On the user's confirm: rewrite `today.md` `status: confirmed`, then reconcile GCal **idempotently**
(calendar `{{config.calendar.default_calendar}}`, account `{{config.calendar.mcp_account}}`):
- **one event per deep block** (the project/area, **not** per task) → **create/update** a GCal event
  spanning the block's slot. Title = the **project/area** (deep) or habit/`[rest]`; **description
  starts `[#deep]` / `[#rest]`** + the **project/area slug** (the round-trip stamp). Tasks worked
  *inside* the block do **not** get their own deep events — the block is the calendar unit
  (`scheduler.md`).
- **one event per rest block too** → create/update a `[#rest]` GCal event spanning each planned rest
  slot, exactly like a deep block (title = the habit name or `[rest]`; description starts `[#rest]`).
  **Rest is placed at confirm, not left paper-only** — "content-late-bound" (step 5) means the *habit*
  that fills the slot binds late, NOT that the event is deferred; an empty `[rest]` placeholder slot
  still gets its event.
- **idempotency:** match a deep-block event by its self-describing description (`[#deep]` + slug)
  within today's window — **edit, never duplicate**. Record the block's `ev:` on its line in
  `today.md` / the daily Plan freeze. (Deep **tasks** no longer carry `scheduled`/`calendar_event_id`
  — they aren't individually scheduled.)
- **light work gets no GCal event:** it's a plain residual list, not placed on the calendar.
  `scheduled`/`calendar_event_id` write-back applies only to **prep tasks** now (the deep block is
  the calendar unit; deep tasks aren't individually scheduled).
- **delete** deep-block events dropped from today's plan. Only `confirmed` writes GCal — a `draft`
  re-run never touches the calendar.
- **freeze the plan into the daily log** → `log-writer.md` §2: copy the confirmed deep blocks
  (project/area + agenda) + rest into the daily's `## Plan (as confirmed)` (latest confirm wins).
  Placement is recorded by the plan freeze — no separate transition line.

### 9 — Run the day
Work **block by block** — at each block boundary run **`m-next`** (the per-block opener: close
the block you're leaving, open the next, journal both, pull its context, stand by). The mechanics
below are what `m-next` sequences; this step is the description of record and the backstop if
m-next is skipped. Open a deep block when you start it (`<slug>  (scheduled)→open`, real start —
`log-writer.md` §3) and **close it when you leave** (`<slug>  open→closed   deep +Xh`, `Xh` = block
elapsed = **the wall debit**). **Over-block guard** (§8): if a block is still `open` at its scheduled
end (the rest-start boundary), the agent **prompts** — freeze + schedule a continuation to another
slot, or re-arrange the day if the work is `Now` — then writes the close line. *Inside* a block, work
that project/area's tasks: `status: doing` → `done`. **On `done`, run reconcile-on-done** —
`log-writer.md` §7 (contract: `conventions.md` § Time system): stamp `completed`, journal the
`doing→done` transition as **`exec +Xh` (calibration only — NO wall delta; the block owns the wall)**,
clear `scheduled`, clear any engine-owned GCal event (ownership-safe; never delete a foreign event),
and void any stale `today.md`/daily plan reference. This is **one shared routine**, not a step-9-only
flow — every done path invokes it, and the read-time backstop reconciles a `done` task done
off-cockpit (e.g. over a non-working day) the next time the agent sees it, so a working-day opening
never surfaces already-done work. Day-close finalizes the daily's actuals (block deltas → `deep_done`;
residual → `light_done`; `log-writer.md` §5).

---

## Idempotency
`m-morning` fully overwrites `today.md` each run, and reconciles GCal by `calendar_event_id` —
re-running edits the same events, never duplicates. The **daily log** is append-only and equally
re-run-safe: the budget header reconciles, the plan re-freezes (latest confirm), and transitions
dedup on `HH:MM + id + from→to` (`log-writer.md` §4) — never double-logged. Safe to run repeatedly;
the latest `confirmed` run is the truth.

## Not scheduled here
Calls + prep and light work run **outside** the block cadence (`cadence.md`) — m-morning reads
calls as geometry, never creates them. Whether calls count toward the deep budget is
`{{config.toggles.calls_count_toward_deep}}`; the after-call slot default is
`{{config.toggles.after_call_slot}}`.
