# Dashboard spec — architecture & the `today.md` contract — tenant template

Defines how the morning cockpit is built. The centerpiece is the **`today.md` contract** — the daily
artifact the agent produces and any renderer consumes. Everything else hangs off it.

> **Tenant values are config-driven.** The wall, daily cap, rest target, block geometry, and calendar
> account come from `mentat.config.yml` via `{{config.<path>}}` (see `../conventions.md`)
> — never hardcoded here. Example slugs below (`acme-web`, etc.) are illustrative, not tenant data.

## Decisions (the architecture)
- **The agent owns all the logic.** Aggregation, matrix classification, dual-budget math,
  scheduling/calendar lock, generating rich content (recipes, shopping lists) — all agent-side.
- **Markdown is the source of truth.** The day lives in **`today.md`** (the contract below). Time
  lives in Google Calendar. Default to zero paid tools.
- **The web layer is a deferred, thin renderer + input handles** over `today.md` — *no logic*. It
  earns its way in when a feature genuinely breaks the terminal (a rich modal is the first likely
  case), not before.
- **Web tech is deferred behind the contract.** When built, a likely stack is a local server that
  launches with `m-morning` and dies with a future shutdown step. Because it reads the same
  `today.md`, choosing/replacing the stack is low-stakes.

## Three layers (keep isolated)
- **Data (slow, source of truth):** the markdown task tree + `today.md` + Google Calendar.
- **Engine (the agent):** all logic. Reads the tree + calendar, writes `today.md`, performs the lock.
- **Presentation (deferred, swappable):** renders `today.md` for the eye and feeds *minor*
  adjustments back to the agent. Holds no logic.

## The daily loop (mapped)
| step | owner | artifact |
|---|---|---|
| 1 call `m-morning` | agent | — |
| 2 aggregate inbox + projects → today's plan | **agent** | writes `today.md` (status: draft) |
| 3 see the plan | renderer (or terminal today) | reads `today.md` |
| 4 checkbox rest picks | handle → agent | toggles in `today.md` |
| 5 rich content on click (recipe, list, brief) | renderer modal | reads an agent-generated resource (`↪` ref) |
| 6 confirm picks | handle → agent | `today.md` status: confirmed |
| 7 agent updates if changed from draft | **agent** | rewrites `today.md`, locks calendar |
| 8 work block by block | agent | open→close each deep block (the wall debit); tasks `doing`→`done` inside |

Until the web layer exists, steps 3/4/6 happen in the terminal directly — the loop runs day one with
no app.

## The `today.md` contract  ⟵ centerpiece
**Location:** `today.md` at the tree root (single live file, fully overwritten each run). An optional
dated archive under `2-areas/time-system/days/YYYY-MM-DD.md` is **deferred** (only if burndown history
needs it).

**Frontmatter** — budgets + state (numbers finalized by `budget-model.md` / `budget-engine.md`):
```yaml
---
date: 2026-06-08
generated: 2026-06-08 09:00
status: draft              # draft (agent suggestion) | confirmed (user locked)
deep_budget_day: 5.6       # computed: min(daily cap, week_remaining ÷ workdays_left) − committed. See budget-model.md
deep_week_wall:            # {{config.cadence.deep_wall_weekly_h}} — weekly hard wall (ref, not re-baked)
deep_week_used: 0          # deep hours already done/locked this week
rest_budget_day: 2.0       # rest TARGET/floor (aim to hit, not a cap). See budget-model.md
calendar_committed_deep: 0 # hours of existing GCal events counted against today's deep budget
---
```
Remaining is derived, never stored stale:
`deep_remaining = deep_budget_day − Σ(selected deep estimates) − calendar_committed_deep`
`rest_remaining = rest_budget_day − Σ(selected rest costs)`

**Body** — four schedulable sections + a captures digest, regular enough to parse, readable enough to scan:
```markdown
## Deep work — block plan   (each block = ONE project/area; tasks below = its agenda, worked inside)
- [x] acme-web — block 1 (09:00–11:15) · 2h15 · ev:abc123
  - [x] t-<id> — Draft homepage copy · 2h
  - [ ] t-<id> — Wire the contact form · 1h
- [ ] internal-tooling — block 2 (11:50–14:05) · 2h15 · ev:

## Rest — interval habits
- [x] h-soup  — Cook soup · 45m · ↪ 3-resources/recipes/soup.md
- [ ] h-walk  — Walk      · 30m

## Light work — outside the block cadence
- [ ] t-<id>  — Prep call — Acme · 1h · (doing) → before the 14:00 call   # in-flight, surfaced for visibility
- [ ] t-<id>  — Define the offer · some-project · 1h                       # todo in a non-blocked project — residual list, no event

## Captures — last 7 days
- ⚠ 2026-06-17 · Idea: a local-LLM incident-response helper · idea · UNPROCESSED
- ⏸ 2026-06-16 · A memory layer over the Drive a workflow lives in · note · on hold
- ✓ 2026-06-16 · Idea for a weekly build club: a car-crash assistant · idea · → some-project/idea-pool.md
- ✓ 2026-06-16 · Add grocery lists to feed the rest blocks · note · → 2-areas/<area>/<subsystem>.md
  …(15 same-source process memos collapsed → 1-projects/<slug>/users/<name>/summary.md)

## Candidates — by matrix quadrant (not selected)
### Now!
- [ ] t-<id> — Title · 1.5h     # due ≤ today OR now: true — fires, pulled out of their quadrant
### Urgent & important
- [ ] t-<id> — Title · 1.5h
### Important, not urgent
- [ ] t-<id> — Title · 2h
### Urgent, not important
### Neither
```

**Line grammar** (the parse contract): `- [x|/ ] <id> — <title> · <project> · <estimate|cost> · <extras…>`.
For **task** lines the **project slug** follows the title — the project is the context that makes a task
legible (a bare `<id> — <title>` is unplaceable). Habit lines (`h-…`) omit the project. Extras are
`·`-separated `key (val)` or `key:val` tokens (`block`, `ev:`, `↪ <path>`). A renderer reads these; it
never invents them.

**Deep-block line grammar (the block model).** In `## Deep work` the top-level line is the **block**,
not a task: `- [x] <project/area-slug> — block N (HH:MM–HH:MM) · <len> · ev:<id>` (the slug *is* the
project context, so no separate project token; the block carries the `ev:`). Its **agenda tasks** are
**nested** one level under it: `  - [x] <id> — <title> · <estimate>` (no project slug — the parent
block names it; no `ev:` — tasks aren't individually scheduled). The block is the calendar + wall unit;
the nested tasks are what gets worked inside it (`scheduler.md`). Candidates / Light-work lines keep the
standard task grammar above.

**Rich-content references (`↪`):** a pick may point to an agent-generated resource (recipe, shopping
list, brief). The agent writes the resource; the renderer displays it (e.g. modal on click). The
cockpit never generates content — it shows what the agent produced.

**Light work section** (`deep-by-block.md`). The home for **light work** — `todo` tasks of projects
**not** blocked today. Deep is conferred by the block, so anything outside a block is light (the
maintenance / supervision / outreach bucket, `cadence.md`). It's a **plain residual list, surfaced for
visibility — no pick, no calendar event.** Two kinds of row:

- **In-flight (committed):** a `doing` task in a non-blocked project (e.g. call prep) — surfaced for
  **visibility** because it's already running; it keeps whatever committed time it has (a prep task
  pointed at its call).
- **Residual `todo`:** `todo` tasks of non-blocked projects, listed so the user sees what to knock out
  in residual (non-deep, non-call) time. **No single-select pick** — there is no one-project/day radio.

**No calendar event.** Light work is **not** placed on the calendar — it's list-only. (Revisit if a
non-terminal renderer ships and the calendar stops being the only surface the user watches.)

**No deep/rest debit, no light tally** — light stays the **residual** (span − deep − rest,
`log-writer.md` §5). Candidates routing: a light `todo` shows here, **not** in the Candidates quadrants
(Candidates stays the *gate* surface — `backlog` awaiting promotion + `todo` overflow from non-blocked
projects). Line grammar is the standard task contract; a light line carries **no `ev:`** (light work
isn't scheduled).

**Captures section.** A **recency surface**, not a plan element. `m-process` routes each
quick-capture to its real home (task / project note / parked) and marks it `status: processed
# processed <date> → <dest>` — correct PARA, but the side effect is that the raw thought, and the fact
the user *had* it, disappears into a project file. This section keeps the last 7 days of captures
visible so the capture habit keeps its payoff.

- **Source & window:** built by `m-morning` step 1 from `0-inbox/*.md` (skip `calls/`), selecting
  captures whose `captured:` date (fallback: filename `YYYY-MM-DD`) is within the **rolling last 7 days**
  (today inclusive — decoupled from the budget week so a late-week capture is never re-buried at week
  start). **Plus `0-inbox/quick.md`'s inline lines** — the zero-friction capture pen, which both
  the inbox scan (excludes it) and the dated-file date-filter (no `captured:`/no dated filename → can't
  place it) structurally skip. A line still in quick.md is **unprocessed by construction** (processing
  splits it to a dated file and removes it), so surface **all** of them as `⚠ UNPROCESSED` **regardless
  of the 7-day window** — the window only decides which *processed dated* captures get re-surfaced;
  pending quick lines always show. (`m-process` already enumerates quick.md separately for the same
  reason.) Recomputed every run from `0-inbox` alone (the processed ledger is never deleted —
  `../conventions.md`) → no stored state, can't drift.
- **Order & grammar:** chronological **newest-first**; one line per capture:
  `<marker> <date> · <gist> · <type> · <routing>`. **`gist` is an agent-distilled essence** — one tight
  line in the working language (`{{config.identity.working_language}}`, ~8–14 words) stating what the
  thought *is*, glanceable. It is a *distillation*, not a verbatim quote (raw first lines ramble or are
  in another language — useless at a glance); always render the working language even when the capture's
  `lang:` differs (translate-and-distil). **Never** the `# …` heading (a voice capture's heading is just
  a timestamp), **never** a label derived from the destination. Faithful to the capture — distil, don't
  invent scope. The whole point is for the user to evaluate the thought at first glance, not learn which
  folder it landed in. `routing` is a **secondary** `→ <dest>` tag (the destination after the breadcrumb
  arrow, parsing **both** `→` and ASCII `->` — both occur in real captures). Markers: `⚠ … UNPROCESSED`
  (`status: inbox`, needs a route — full prominence), `⏸ … on hold` (`status: hold`), `✓ … → <dest>`
  (processed, shows where it landed). **Collapse** re-send dupes (breadcrumb `… duplicate …`) and large
  same-destination batches to one indented line carrying an **exact** count (count the files — never an
  eyeballed number).
- **Informational only:** like `## Fixed geometry`, it debits **no** budget and schedules nothing. It
  sits after `## Light work`, before `## Candidates`. In the terminal "where we are" review it is
  surfaced **high** (right after budget/calls), independent of artifact position — burying it is the
  failure mode this section exists to prevent.

## Lifecycle & idempotency
- `m-morning` **fully overwrites** `today.md` each run — regeneration is idempotent.
- `status: draft` = the agent's suggestion; `status: confirmed` = the user locked it. Only on confirm
  does the agent write GCal.
- **GCal is idempotent** (per conventions): each scheduled block carries `calendar_event_id`;
  re-running edits the same event, never duplicates; `done` clears the event.
- **Calendar-aware:** existing events are read and their deep-time subtracted via
  `calendar_committed_deep`, so remaining budget reflects what's already booked.

## Agent ↔ web boundary (deferred, principle now)
- Renderer reads `today.md` (and `↪` resources) — display only.
- "Minor adjustment handles" = checkbox toggles + confirm. These do **not** mutate state directly;
  they signal an intent that **the agent** applies to `today.md` (the agent stays the single writer).
- The handshake mechanism (intent file vs local endpoint) is chosen when the web layer is built — it
  does not affect the contract above.

## Fluid Systems guardrails
- **One engine, one place:** budget math + scheduling live only in the agent. The renderer must not
  recompute them — it shows the agent's numbers.
- **Contract over stack:** `today.md` is the stable interface; the web stack stays replaceable
  precisely because no logic leaks into it.
- **UI earns its way in:** defer the server until a terminal-insufficient feature is actually being
  built — directional, validated, not blind.

## How the engine specs populate this contract
`matrix-classifier.md`, `budget-model.md`, `budget-engine.md`, `scheduler.md`, and the rest-habit
feed all stay **agent-side**, and their output is defined: they populate the `today.md` contract above.
A future web overview becomes the deferred renderer over `today.md`, triggered by the first
rich-display need; the stack is decided then. A `shutdown` step (tear down the server) is out of scope
until the server exists.

## Where this runs
Executed by `m-morning`. This file is the spec.
