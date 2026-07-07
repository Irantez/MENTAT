# Mentat ops — conventions (tenant template)

Local PARA, plain markdown, operated by the agent. Files are the source of truth. Time lives in
Google Calendar. **Default to zero-cost tooling**; paid tools only by deliberate, recorded trade-off.

> **Tenant values are config-driven.** Every value specific to this user is read from
> `mentat.config.yml` via `{{config.<path>}}` placeholders — never hardcoded here. This is the
> personal↔engine seam: the engine (this doc + the skills) is shared/slow; the config + tree are
> per-user/fast. Working language of this tree: `{{config.identity.working_language}}`.

> **Alpha-user guardrails.** When operating for an alpha user, the agent follows `guardrails.md`
> (this dir): treat the user as new-to-PARA + a git rookie, never invent, and **never change the engine**
> on their request — core-change requests route to `m-report`. User knobs (`mentat.config.yml`) are
> editable; engine files (skills, this doc, specs, `.claude/settings.json`) are not.

## Tree
- `0-inbox/` — raw capture, unsorted. Processed regularly into tasks/notes.
- `1-projects/` — active, finite work. One folder per engagement. Closed → `4-archive/`.
- `2-areas/` — ongoing responsibilities, no end date.
- `3-resources/` — reference: this doc, SOPs, templates.
- `4-archive/` — finished projects + legacy.

Decision rule: has an end state and you're driving it → Project. Maintained indefinitely → Area.
Just reference → Resource. Done/dormant → Archive.

## Tasks
One file per task: `1-projects/<slug>/tasks/<id>.md` (area tasks under `2-areas/<slug>/tasks/`).

```yaml
---
id: t-260601-homepage     # stable, unique, never edited
title: Draft homepage copy
status: backlog           # backlog | todo | doing | blocked | done
project: acme-web         # folder slug it belongs to
estimate: 2h              # rough hours (duration); floor 15 min
priority: high            # high | normal | low  (high = important; no "medium")
due:                      # YYYY-MM-DD or empty (urgency)
now:                      # true = manual "Now!" override regardless of due
tags:                     # open list, e.g. [deep]
scheduled:                # date the agent placed it in a block (set by m-morning)
calendar_event_id:        # GCal id of a block THIS engine created/owns (deletable on done)
completed:                # YYYY-MM-DD set on status→done
created: 2026-06-01
---
Free notes, links, sub-steps below.
- [ ] sub-step
```

Field meaning:
- `priority` = importance. `high` = important; `normal`/`low` = not. No "medium".
- `due` = urgency. A date = urgent-by-then; empty = not time-bound.
- `now` = manual fires-tier override; floats a task to the **Now!** tier even when `due` isn't today.
- `estimate` = rough hours (floor 0.25h). Drives forward planning; the **wall debits real elapsed**
  block time, not the estimate. The agent calibrates estimates against logged actuals (they run high).
- `tags` = open, extensible classification (lowercase-kebab). **Deep is conferred by the block, not a
  tag** (`time-system/deep-by-block.md`): a task is deep because it's worked inside a deep block
  (blocks are attributed to a project/area), and the **block**, not the task, debits the wall. The `deep`
  tag survives only as an **outcome label** the agent applies to off-block work classified deep at done —
  never a gate-time placement filter.
- `completed` = date marked `done`; current-state done-date the day-close reads.

## The gate (status)
- `backlog` — exists but inert; NOT eligible for scheduling.
- `todo` — approved by you, eligible for the morning plan.
- `doing` / `blocked` / `done` — in flight / stuck / complete.

Promoting `backlog → todo` is the one manual gate — where you enforce the weekly wall
(`{{config.cadence.deep_wall_weekly_h}}h`).

**The gate is just `backlog → todo`** — **no** deep/light prompt (`time-system/deep-by-block.md`).
Deep is conferred by the block, so "what's deep" is no longer a gate-time prediction: the agent places
blocks **by project/area** and a `todo` task is deep when its project is blocked today. Tags
(`delegated`, `deep` as an outcome label) are applied **ad hoc, anytime** — by you, or by the agent when
it sees the need — never as a forced prompt at the gate.

**Status changes are journaled.** Every meaningful status change appends a transition line to the
day's time log (`2-areas/time-system/log/<week>/<date>.md`): `HH:MM  <id>  <from>→<to>  <note/±budget>`.

## Projects
`1-projects/<slug>/_project.md`:
```yaml
---
slug: acme-web
status: active            # active | paused | done
client: Acme
contact: jane@acme.com
deadline:
scope: One-line scope.
created: 2026-06-01
---
```

## Capture → process → decompose
1. Capture: anything into `0-inbox/` as a line or quick note. No friction. (`m-capture`)
2. Process: route each inbox item to its real home — a backlog task, a project/area note, a resource,
   a brief for `m-decompose`, or parked — marking each processed. Routes only: never gates,
   decomposes, or invents scope. (`m-process`)
3. Decompose: a brief → ≤2h task files in `status: backlog`. Spike file for unknowns; a clarifying
   note (not invented tasks) for vague briefs. You then gate `backlog → todo`. (`m-decompose`)

## Language — captures verbatim, working tree in `{{config.identity.working_language}}`
Captures are **lossless and verbatim**: a capture stays in the language it was made in. The PARA
working tree operates in `{{config.identity.working_language}}` — so when `m-process` routes a
capture in another language, it renders the resulting **artifact** in the working language while the
**original capture is preserved untouched**. Translate at the routing boundary, never at capture.

## Time system (Google Calendar)
Planning rules (full version in `time-system/cadence.md`):
- The working day = `m-morning` open → `m-sleep` close — **any clock time** (no fixed wall-clock
  window). The weekly wall applies on `{{config.cadence.workdays}}`. `{{config.cadence.placement_window}}`
  is only the **soft default placement window** for auto-laying blocks — not a wall boundary.
- `{{config.cadence.deep_blocks_per_day}}` deep blocks/day, `{{config.cadence.block_len}}` each +
  `{{config.cadence.reset_len}}` reset between. **Each block is attributed to one project/area**; the
  block (open→close) is the **wall unit**.
- Weekly deep-work budget = `{{config.cadence.deep_wall_weekly_h}}h` (hard wall) — **debited by block
  elapsed, not task completion**. Light work runs outside blocks and is a residual. **Calls are fixed
  geometry**: never moved/shortened except by you with stated reasoning.
- Whether calls count toward the deep budget: `{{config.toggles.calls_count_toward_deep}}`.
  After-call slot default: `{{config.toggles.after_call_slot}}`.
- Weekly review `{{config.cadence.review_slot}}`; close `{{config.cadence.close_slot}}`.
- Batch by project, ≤2 switches/day.

`m-morning` eligibility: `status: todo` with an `estimate`. Order by `due` then `priority`. When
placed, the agent sets `scheduled` and creates/updates a GCal event on
`{{config.calendar.default_calendar}}` (account `{{config.calendar.mcp_account}}`), writing back
`calendar_event_id` — idempotent.

**Reconcile-on-done.** The instant a task becomes `done`, the agent reconciles its scheduling records
at the transition: stamp `completed`; blank `scheduled`; delete the GCal event in `calendar_event_id`
**iff the engine created it** (description starts `[#deep]`/`[#rest]` and/or carries this task's `id`),
else blank without deleting; void stale plan references; journal the transition.

## Calendar event naming
Call/meeting events carry a **client tag** in square brackets: `[<Client>] <what>`. Untagged events
aren't prep-worthy.

## Secrets
Per-tenant creds live **outside** this repo at `$\{{config.secrets.dir_env_var}}` (env var, default
`MENTAT_SECRETS_DIR`), never committed. See `tree/3-resources/secrets-strategy.md`.

## IDs & hygiene
- `id` is permanent; never reuse or edit it. Title/notes change freely.
- Completed tasks stay in place (`status: done`) for history; archive the whole project folder to
  `4-archive/` when the engagement closes.
- All plain markdown — greppable, diffable, no lock-in.

## Version control — the `today` / `main` flow
Two branches, one writer of `main`:

- **`today`** is the single, **persistent** working/integration branch — **everything lands here**: ordinary
  commits, captures/drains, day-log writes, and every PR-gated branch (which **merges into `today`**, never
  into `main`). It is reusable and long-lived — never per-day, never deleted. If it doesn't exist, create it
  off `main` (`git switch -c today main`). **Default to committing to `today`; never commit to `main`
  directly.**
- **`main`** is a **frozen, snapshot-per-day source of truth**, advanced by **exactly one mechanism**:
  `m-sleep` merges `today` → `main` (`--no-ff`, one seal per day) as its final step. Nothing else ever
  writes `main`. Because `main` only ever *follows* `today`, that merge is always conflict-free, and
  `git log --first-parent main` is the daily-snapshot ledger.

This isolates fast-changing daily churn (`today`) from the slow, stable record (`main`) — a clean fast↔slow
seam — and keeps `main` conflict-proof no matter how many automated loops integrate onto `today`. Because
`today` persists, a PR opened one day and merged days later never orphans.

**Commit/push stance.** Commit or push **only when explicitly asked** in that message — never on the agent's
own initiative just because work is done. Leave finished work as an uncommitted change on `today` and say so.
Write commit messages as repeated `-m` flags, never via command substitution (`$(…)`/backticks).

**Carve-out — PR-gated skills.** Skills designed around a review gate self-manage their own git: auto-branch
off `today`, commit on that branch (via a worktree sub-agent), push, and open a PR **targeting `today`** —
without asking. Only the operator merges, and the merge lands on `today` (never `main`).

## Navigation (`nav/`)
`nav/INDEX.md` is the agent's **repo geography map** — where-to-find-what + how-to-use-what, parallel to the
tree. It exists because the agent otherwise wastes time blind-hunting for things it's designed to know. It is
**distinct from** the per-user memory (facts about the operator) and this conventions file (the rules
contract): `nav/` is pure geography — pointers to real, verified files, each with a how-to / gotcha.

- **Before** blind-searching for where something lives or how a spec/helper is used, **read `nav/INDEX.md`**
  (and the relevant topic sub-file) first.
- **Grow it:** whenever the agent hunts for something whose location was non-obvious, or learns a gotcha (an
  empty/misleading file, a non-obvious owner), it records a `what → path → how/gotcha` entry. The index
  compounds; a miss today is a hit tomorrow. Verify every path before writing it; geography only (rules →
  this file, operator facts → memory).
- **Auto-loaded:** a `SessionStart` hook in `.claude/settings.json` pipes `nav/INDEX.md` into context every
  session (`startup|resume|clear`), so the map is **pushed** to the agent rather than depending on it
  remembering to look. Portable via `$CLAUDE_PROJECT_DIR` — no hardcoded path.

## Agent skills (the shipping set)
> **Command naming — `m-` prefix.** Every skill / slash-command is named `m-<verb>` (`m-morning`, `m-next`, `m-report`…). "Mentat" stays the **product/concept** name (and the `bin/mentat-*` tools keep their full name); only the **invokable skill prefix** is `m-`. Renamed from `mentat-<verb>` on 2026-07-07; new skills follow `m-`.

> **New skills are created only through the `skill-creator` skill — never hand-authored from scratch.**
> skill-creator enforces the SKILL.md anatomy (progressive disclosure, a triggering-optimized description,
> a lean body) and the eval / description-optimization loop; bypassing it yields skills that under-trigger
> and drift from the house structure. Editing an existing skill directly is fine; *creating* a new one
> routes through skill-creator.

The substrate ships **nine** skills — the capture→process→decompose flow, the daily/weekly time loop,
a project-orientation loader, and the alpha feedback channel:
- `m-capture` — drop a thought into `0-inbox/`, no friction.
- `m-process` — route each inbox item to its real home; routes only (never gates/decomposes/invents).
- `m-decompose` — turn a brief into ≤2h `backlog` task files; spike for unknowns, clarifying note for vague briefs.
- `m-morning` — build today's plan (budget + matrix + block placement) and lock the calendar.
- `m-next` — open the next deep block: close the one you're leaving, journal the new open, pull its context.
- `m-sleep` — interactive evening day-close: review, capture off-schedule work, seal the daily, scaffold the next day.
- `m-weekly-review` — roll the dailies into `_week.md`; weekly close + next-week lock against the wall.
- `m-open` — pull all context on one project/area into a consolidated picture, then stand by (loads, never works/gates).
- `m-report` — send prose feedback about Mentat back to the maintainer (the alpha feedback input surface).

(Discovery, call-prep/debrief, summary, client-onboarding, and other front-ends are later phases, not
in this substrate.)
