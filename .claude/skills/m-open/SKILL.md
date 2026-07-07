---
name: m-open
description: Pull ALL context on one project (or area) and present a consolidated picture, then stand by. Use whenever the user names a project and wants to "open", "load", "pull up", "get up to speed on", "brief me on", or "where are we on" that project — before diving into work on it. Loads and orients; never starts work, gates, or decomposes. Mentat ops tree only.
---

# m-open — load a project's full context

Given a project (or area) slug or name, pull **everything** the Mentat tree knows about it into one
clear, consolidated picture so the user can re-enter that work with full state in front of them — then
**stand by**. This is the deliberate "get me up to speed on X" move: it reads widely and presents
tightly, but it **does not start work, gate tasks, decompose, or touch the calendar**. It's a launch
pad, not the autopilot — the same stance as `m-next`, but scoped to *a project* rather than *the
current block*.

Why a dedicated skill? Re-entering a project cold means hunting across its `_project.md`, every task
file, scattered notes/briefs, and recent log activity — easy to miss the one task that's `blocked` or
the note that changed the plan. m-open does that sweep once, faithfully, so re-entry is instant
and complete.

**Guard:** Mentat ops tree only (`{{config.paths.repo_root}}`; the PARA tree + `conventions.md`
present). Otherwise stop.

## Input
The project/area is the skill arguments — a slug (`acme-web`) or a name ("the Acme website"). If
arguments are empty, ask which project to open, then proceed.

**Resolve the target folder** under `1-projects/<slug>/` or `2-areas/<slug>/`:
- Exact slug match → use it.
- Name/fuzzy match → match against folder slugs and `_project.md` `slug`/`client`/`scope`. If **one**
  clear match, use it (state which you picked). If **several plausible**, list them and ask. If
  **none**, say so and list the available projects/areas — don't invent a folder.

## Procedure

### 1 — Read everything in the folder
Read the whole folder, not a sample:
- **`_project.md`** (project) or the area's descriptor note (area) — scope, `status`, client/contact,
  deadline, any project-level notes.
- **Every file in `tasks/`** — full frontmatter (`status`, `priority`, `due`, `estimate`, `tags`,
  `scheduled`, `now`, `completed`) **and** body (sub-steps, `Depends on:` lines, flags, blockers).
- **Any other files in the folder** — briefs, clarifying notes, idea pools, sub-folders. Read them;
  they often hold the *why* the task files assume.

### 2 — Pull recent related signal
Orient against *current* state, not stale assumptions:
- **Recent log transitions** for this project/area — scan the recent dailies'
  (`2-areas/time-system/log/<week>/<date>.md`) `## Transitions` for lines whose `<id>` is this
  project/area slug (block open/close) or one of its task ids (gates, doing, done). Surface the last
  few — what was last worked, when, and the latest block close. (Read-only; never write here.)
- **Linked resources** — any `3-resources/` file or external link this project's files reference.
  Pull the relevant ones in.
- **Inbox mentions** — a quick check of `0-inbox/` for any still-unprocessed capture that names this
  project (so a pending thought about it isn't invisible). Surface it; **don't** route it (that's
  `m-process`).

### 3 — Reconcile-on-done backstop (read-time)
While reading tasks, apply the shared read-time backstop (`log-writer.md` §7): if a task reads `done`
but still carries `scheduled` / a live `calendar_event_id` / a stale plan reference, run the reconcile
routine now so the picture doesn't surface a done task as live work. This is the **one** state change
m-open may make — it's a self-healing correction of stale records, not new work. Everything else
is read-only.

### 4 — Present the consolidated picture
Give a **tight, scannable** brief (not a file dump):
- **Header** — project/area name + slug, `status`, deadline, one-line scope.
- **Where it stands** — what's in flight (`doing`), what's `blocked` and **why**, what's ready
  (`todo`), what's still ungated (`backlog`, by count), what's `done` recently.
- **The task picture** — a short table of the live tasks: `status · priority · due · estimate · id ·
  title`. Every line carries enough to act on; lead with the highest-priority open task. Note any
  `Depends on:` ordering.
- **Recent activity** — the last few log transitions (last worked / last block close) and any new
  inbox mention.
- **Open threads** — blockers, unresolved decisions (spike tasks, clarifying notes), anything waiting
  on someone.
- **Suggested entry point** — the one task the user would most naturally open with (by `due →
  priority → estimate`), offered as a suggestion, not a start.

### 5 — Stand by
End by **standing by**: the context is loaded; the user directs what happens next. **Do not** start a
task (`todo → doing` is the user's call), gate a `backlog` task to `todo` (that's the
`m-morning` dashboard gate, the `{{config.cadence.deep_wall_weekly_h}}h` wall), decompose a
brief (`m-decompose`), or write to the calendar. Close on a short *"that's the full picture —
what do you want to do?"* and wait.

## Out of scope
No starting tasks, no gating `backlog → todo`, no decomposing, no scheduling or calendar writes, no
inventing scope or structure. The only write is the read-time reconcile-on-done backstop (step 3),
which corrects already-stale records. m-open loads and orients; the user leads.
