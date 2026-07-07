# Matrix classifier — urgency × importance — tenant template

The rule the agent applies (inside `m-morning`) to sort upcoming work into the four Eisenhower
quadrants for the cockpit's **Candidates** view. Pure agent-side logic, per `dashboard-spec.md` — output
lands in the `today.md` contract.

> **Tenant values are config-driven.** The wall, workdays, and week slots come from `mentat.config.yml`
> via `{{config.<path>}}` (see `../conventions.md`) — never hardcoded here.

## Axes (fixed by conventions)
- **Urgency** = `due`. **Importance** = `priority` (`high` = important; `normal`/`low` = not).
  No "medium" — deliberate, per `../conventions.md`.

## Urgency threshold
**Urgent = `due` is within 7 days (rolling): `due − today ≤ 7`.**
- Overdue (`due < today`) → urgent (the difference is ≤ 7, including negatives).
- No `due` → **not urgent**.
- Chosen to match the weekly planning unit (the `{{config.cadence.deep_wall_weekly_h}}h` wall, the
  `{{config.cadence.review_slot}}` review, the `{{config.cadence.close_slot}}` close): a task landing
  inside the current week is the thing under time pressure. The tighter ≤3d and the budget-aware options
  were considered and rejected — see below.

## The four quadrants
| | Important (`priority: high`) | Not important (`normal`/`low`) |
|---|---|---|
| **Urgent** (`due ≤ 7d`) | **Q1 — Urgent & important** | **Q3 — Urgent, not important** |
| **Not urgent** (no `due`, or `> 7d`) | **Q2 — Important, not urgent** | **Q4 — Neither** |

Prime time (block 1) goes to the top of the priority order — a **Now!** item if any, else Q1 (see
*Now! tier* and *Selection order* below). Q2 is **no longer reserved** for prime time; the scheduler
places it in later/evening committed blocks (the automation now protects Q2, so the prime slot frees
up for the genuine fires).

**Parked/deferred work needs no special state.** Deferred tasks (e.g. a parked cluster awaiting an
external dependency) stay plain `backlog` and **may** appear in Candidates — that's fine, even useful
for visibility; surfacing them isn't a bug. They need **no `parked` status or flag**: the
**prime-time rule alone** is the sufficient guard. Prime-time only ever goes to the top of the priority
order (Now!/Q1), and a deferred task — `normal`/`low` priority, no `due` → **Q4** — sits at the bottom,
so it never auto-claims block 1; nor is it ever auto-pre-checked (only `todo` tasks of a blocked
project are — `m-morning` step 4). The only thing that schedules one is the user deliberately
gating it. So no eligibility vocabulary was added — the existing priority order does the job.

## Now! tier (above the quadrants)
**Now! = `due ≤ today` (today or overdue) OR a manual `now: true` flag.** The fires tier, floating
above all four quadrants. Two inputs:
- **Derived:** any item with `due ≤ today` is automatically Now! — no field to set.
- **Manual:** the user sets `now: true` to promote a newly-urgent task to Now! *without* faking its
  `due` (keeps `due` an honest deadline). User-managed; carried until cleared or done.

Now! is a derived priority/display tier, **not** a `status` value — `status` stays workflow-state
(the gate); a task can be `doing` and Now! at once. Because the `now` flag lives in the task tree,
the classifier stays a pure function of `(tree, today)`. Order among Now! items: `due → priority →
estimate` (most overdue first; an undated `now: true` sorts after dated fires).

## Selection / priority order
**Now! → Q1 → Q2 → Q3 → Q4**, within each `due → priority → estimate`. Block 1 (prime time) takes
the top of this order; later/evening blocks continue down it. The same order drives the scan
(Candidates view) and the suggested pre-check. Urgency-over-importance holds only at the Now! tier (an
overdue `normal` task outranks an important-but-not-overdue one); below it, importance leads (Q1
before Q3).

## Eligible pool
Classify tasks with `status` ∈ {`backlog`, `todo`} that are **not already selected** into today's
deep-work block plan. Excludes `blocked`/`done`. Backlog is included on purpose: the
**dashboard is the gate** (`_project.md`) — the matrix is what you scan to make the `backlog → todo`
call, so backlog candidates must be visible.

**`todo` routes by block-assignment, not a tag** (`deep-by-block.md`). Deep blocks are placed **by
project/area** (`m-morning` step 4). A `status: todo` task is **deep** when its project/area is
blocked today (it's block agenda), else it's **light** — surfaced in `today.md` **`## Light work`** as
a **plain residual list** of non-blocked-project `todo` tasks (no pick, no calendar event;
`dashboard-spec.md`), and **dropped from the Candidates quadrants**. Candidates stays the **gate
surface**: `backlog` tasks awaiting promotion (gated with no tag prompt), plus any `todo` whose project
didn't get a block (overflow), surfaced for the user to reconsider. Net: a `todo` shows once (block
agenda or light list); a `backlog` task shows in its quadrant for gating; the two don't double-list.

**`doing` is excluded from *candidates* but never dropped.** An in-flight `doing` task is
already-committed work, not something to re-gate — so it doesn't belong in the candidate matrix.
It's carried into the block of **its project/area** (pre-placed **first** — it's already running), per
`m-morning` step 4 / `scheduler.md`; its estimate counts toward `deep_remaining`. A `doing` task
whose project isn't blocked today falls into the light residual list. The bug this fixes: excluding
`doing` everywhere made in-flight work silently fall off the plan.

## Ordering within a quadrant
By `due` (soonest first; empties last), then `priority` (high → low), then `estimate` (shorter
first). Same order key as `m-morning` scheduling, so the eye and the scheduler agree.

## Output (into `today.md`)
Populate the **Candidates — by matrix quadrant (not selected)** section: a `### Now!` group (fires
pulled out of their quadrant) followed by four `###` subsections in Q1→Q4 order, using the spec line
grammar:

```markdown
## Candidates — by matrix quadrant (not selected)
### Now!
- [ ] t-<id> — Title · 1.5h     (due ≤ today, or now: true — pulled out of its quadrant)
### Urgent & important
- [ ] t-<id> — Title · 2h
### Important, not urgent
- [ ] t-<id> — Title · 2h
### Urgent, not important
### Neither
```

Empty groups (Now! included) keep their heading (stable parse target). Line grammar:
`- [ ] <id> — <title> · <estimate>` — no `due`/`priority` tokens needed; the quadrant already
encodes them. A renderer reads quadrant + line; it never reclassifies.

## Fluid Systems note
The week-based rule makes the classifier a **pure function of (task tree, today's date)** — it does
not read the budget engine or calendar. That keeps the classify layer isolated from the
fast-changing budget layer; the rejected budget-aware option would have coupled them. If urgency
ever needs to become budget-aware, that's a deliberate, instrumented change — not the default.

## Where this runs
The rule is executed by `m-morning` when it writes `today.md`. This file is the spec.
