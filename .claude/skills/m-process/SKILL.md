---
name: m-process
description: Process the Mentat PARA 0-inbox — route each captured item to its real home (task, project/area note, resource, decompose, or parked), marking it processed. Use when the user wants to clear, sort, triage, or "process" their inbox/captures, or asks "what's in my inbox". Routes only — never gates, decomposes, or invents scope. Mentat ops tree only.
---

# m-process

Work the inbox. This is the **middle step** of the capture → process → decompose flow
(`engine/conventions.md`): capture is lossless and inert, **process decides _what each item is_
and routes it to its real home**, decompose then fans the routed briefs into tasks. The inbox is a
**buffer, not a home** — things flow *through* it. Processing **routes**; it does not decompose,
gate, or invent.

Read `engine/conventions.md` first — it is the contract for the tree, the task/project
frontmatter, the status gate, and the decision rule. Match it exactly; don't restate from memory.

## Guard
Run only in a Mentat ops tree (`{{config.paths.repo_root}}`). Confirm `0-inbox/` exists before
writing; if it doesn't, stop and say so (you're probably in the wrong directory).

## The cardinal boundaries (what processing is NOT)
- **Never gate `backlog → todo`.** Processing may *create* a task born `backlog`; promoting it is the
  user's manual call (the weekly deep-work wall, `{{config.cadence.deep_wall_weekly_h}}h`).
- **Never decompose a multi-task brief here.** One clear ≤2h outcome → write the backlog task
  directly. Anything larger → **route it to `m-decompose`** (don't fan it out yourself).
- **Never invent scope.** Vague item → a short **clarifying note** in the target folder listing the
  open questions; an unknown → leave it for a `m-decompose` **spike**, don't guess an answer.
- **Never auto-run other skills.** A brief that wants decomposing → *flag* `m-decompose`. Surface
  the next step; let the user pull the trigger.
- **Never invent structure silently.** A new Project or Area is a deliberate **decision-rule** call
  (`conventions.md`) — surface it, explain *why* project vs area, and get the user's OK before
  creating.

## Procedure

### 1 — Survey (read everything before routing)
- **Enumerate the inbox.** List every `0-inbox/*.md` with its `status`, then `Read` **every**
  unprocessed item in full (the dated notes and `quick.md` lines). Skip any already `status:
  processed`. **Also skip any item on hold** (see § Hold convention): an `.md` with `status: hold`. A
  held item is **listed in the report as held, with its reason — never routed** until the user
  explicitly asks.
- **Map the tree** so routes land in *real* homes: list existing `1-projects/`, `2-areas/`, and
  `3-resources/`. A capture often already has a home (a project was created since it was captured) —
  that's a clean `processed`, no new work.

### 2 — Classify + propose routes (one table, then stop for approval)
For each unprocessed item, decide what it is and where it goes. The route menu:

| If the item is… | Route |
|---|---|
| **superseded** — a project/area already exists for it | mark `processed` (pointer to the home) |
| **one clear ≤2h task-seed** | write a backlog task in the right `tasks/` (faithful 1:1, no padding) → mark `processed` |
| **a multi-task brief / project-seed** | **route to `m-decompose`** (flag, don't fan out) → mark `processed` when decomposed |
| **a note / reference** | move/copy into the relevant project folder or `3-resources/` → mark `processed` |
| **a new Project/Area seed** | apply the decision rule, **surface to the user**, create on approval |
| **parked / someday-maybe** (alive but not now — not important *and* not urgent) | add an entry to `3-resources/someday-maybe.md` (pointer back to the capture) → mark `processed` |
| **on hold** — the user said leave it (`status: hold`) | **skip + report** — surface it as held with its reason; never route until the user asks (§ Hold convention) |

Present the routing as a **grouped table** and **stop** — get the user's green light before
executing, especially on new structure and parked-vs-commit calls. Don't touch anything destructive
first. (Marking the obviously-superseded items `processed` up front is fine — it's clearly correct.)

### 3 — Execute the approved routes
- **Mark processed:** flip the inbox note's `status: inbox` → `status: processed   # processed
  <date> → <route pointer>`. Preserve the file (history); never delete a capture.
- **Backlog tasks:** task frontmatter from `conventions.md` verbatim, born `status: backlog`,
  `scheduled`/`calendar_event_id` empty, id `t-<YYMMDD>-<slug>` (`date "+%y%m%d"`). Body links back
  to the source capture.
- **New structure (on approval):** Project → `1-projects/<slug>/_project.md` + `tasks/`; Area →
  `2-areas/<slug>/<area>.md` + `tasks/` (Areas use a plain descriptor file, **no** `_area.md`).
- **Notes/resources:** land them where they belong; leave a pointer in the inbox note's processed
  comment.
- **Language (non-working-language captures):** the capture file stays **verbatim** in its original
  language — never edit or translate it in place (lossless). But render the **routed artifact** (task
  title/body, note, project doc) in **`{{config.identity.working_language}}`**, the PARA working-tree
  language (`conventions.md` § Language), with the processed pointer linking back to the untouched
  original. **Translate at this routing boundary, not at capture.** The inbox is legitimately
  multilingual; the tree is not.

### 4 — Light time: nothing to emit (residual model)
Processing is **light/admin work** — it must **not** debit the deep wall (`cadence.md`: light runs
outside the block cadence). Light is the **residual** (`log-writer.md` §5: day-span − deep − rest),
so there is **no light ledger and nothing to emit** — the day's span already counts processing time.
No time write here. (Don't build what you can subtract.)

### 5 — Confirm
Report: what was routed and where (grouped), what new structure was created (and the *why* in PARA
terms — project vs area), what was left untouched and the reason (parked, awaiting a decision), and
the explicit **next steps** (which items now want `m-decompose`, and that backlog tasks await
the user's `todo` gate). (No processing-time entry — light is the residual, step 4.)

## Teach as you go
If the user is new to PARA, briefly name the convention you're applying — why an item is superseded vs
a task vs a brief, why something is a Project vs an Area — so the method becomes second nature.
Surface the rule, not just the result.

## Out of scope
No `todo` gating, no decomposition, no scheduling, no calendar writes, no auto-running other skills,
no inventing scope or structure, no deleting captures. Route only.

## Parked-ideas convention
Parked-but-alive ideas don't all go one place — route by *why* they're parked:
- **Someday/maybe** (not important *and* not urgent, no commit signal) → `3-resources/someday-maybe.md`
  — a reviewable shelf, revived into a Project/Area when an idea earns a real "now."
- **Big topic to revisit deliberately** → leave for a dedicated session; don't force-route.
- **Wants doing now** → not parked — process into a task and let the user gate/schedule it.
Captures are never deleted; the inbox note is marked `processed` with a pointer to where it landed.

## Hold convention (do-not-process until asked)
Sometimes the user wants a capture left **untouched** — not parked, not routed, just held until they
say so (e.g. something they're still deciding on). Mark it, don't route it:
- **Frontmatter files (`.md`):** set `status: hold` with a one-line reason in a trailing comment —
  `status: hold        # do-not-process until asked (set <date>). <reason>`.
A held item is **skipped every run** and **reported as held with its reason**, the same way
`processed` items are skipped — but it is **resurrectable**: when the user asks, clear the hold
(`status: hold → inbox`) and route it normally. Honor holds; never override one on your own. (An
existing-style status edit, not a new schema field — prefer existing mechanism over new state.)
