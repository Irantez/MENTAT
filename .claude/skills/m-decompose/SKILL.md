---
name: m-decompose
description: Decompose a project brief into ≤2h backlog task files in the Mentat PARA tree. Use whenever the user hands over a brief, a multi-step initiative, a project seed, or a chunky inbox note and wants it broken into small, schedulable tasks. Stops at the gate — never promotes tasks to todo. Mentat ops tree only.
---

# m-decompose

Fan a brief into small, schedulable task files. This is the third step of the capture → process →
decompose flow (`engine/conventions.md`): capture is lossless, decompose is where a brief
becomes **`≤2h` task files born as `status: backlog`**. You stop at the gate — promoting
`backlog → todo` is the user's manual call (where the weekly deep-work wall,
`{{config.cadence.deep_wall_weekly_h}}h`, is enforced), so never create a task as `todo` here.

Read `engine/conventions.md` first — it is the contract for task/project frontmatter, the status
gate, and the tree. Match it exactly; don't restate it from memory.

## Guard
Run only in a Mentat ops tree (`{{config.paths.repo_root}}`). Confirm the PARA tree exists before
writing; if it doesn't, stop and say so (you're probably in the wrong directory).

## Input
The brief is the skill arguments — usually a path to a `0-inbox/` note, a path to a
`_project.md`/brief, or pasted text. If arguments are empty, ask the user which brief to decompose,
then proceed. Read the brief in full before decomposing.

## Before decomposing — plan mode + enrich gate (always)
Whenever this skill is invoked, **before doing any decomposition**:
1. Read the brief in full so the offer is informed.
2. **Enter plan mode** (`EnterPlanMode`).
3. **Ask the user whether to enrich context first** — i.e. pull in more before fanning into tasks:
   research, clarifying questions, expanding a thin inbox seed, pulling related notes, etc. Offer
   concrete enrichment options when the brief is thin. If the user declines (decompose as-is),
   proceed. If they accept, gather the context, then fold it into the decomposition.
4. Only after the user has chosen (and any enrichment is done) do you continue to the Procedure below
   — present the decomposition plan via `ExitPlanMode` before writing task files.

This gate exists because a brief is often thinner than it looks; fanning a thin brief into tasks
bakes in guesses. Asking first keeps the decomposition honest.

## Procedure
1. **Read the brief and the conventions.** Understand the desired end state.
2. **Pick the target folder.** Apply the decision rule (`conventions.md`): finite work you're driving
   → a project under `1-projects/<slug>/`; an ongoing responsibility → the relevant `2-areas/<slug>/`.
   If it's a new project and no folder exists, create a minimal `1-projects/<slug>/_project.md`
   (status: active). Tasks always live in that folder's `tasks/`.
3. **Decompose into `≤2h` tasks.** Each task = one outcome, ≤2h `estimate`. Split anything larger.
   Capture real ordering as a `Depends on: <id>, <id>` line in the body (no separate dependency field
   exists). Don't pad with busywork; don't merge two outcomes to save files.
4. **Handle gaps honestly — never invent.**
   - *Unknowns inside an otherwise-clear brief* → a **spike** task ("Investigate X; timebox 1h") that
     produces a decision, not a guessed answer.
   - *A vague brief* → write a short **clarifying note** in the project folder listing the open
     questions, and decompose only the parts that are actually defined. Don't fabricate scope.
   - *A single unresolved input* (a name, a date, a number) → put the decision inside the task it
     blocks (e.g. "Decide X here — don't invent"), don't guess it.
5. **Write the task files.** One file per task: `<target>/tasks/<id>.md`. Use the task frontmatter
   from `conventions.md` verbatim. All born `status: backlog`. Body: brief context, a link back to
   the source brief, `- [ ]` sub-steps, and any `Depends on:` line.
6. **Close the inbox source (auto).** If the brief came from a `0-inbox/` note, mark it `processed`
   automatically — flip its frontmatter `status: inbox` → `status: processed   # processed <date> →
   <target>/tasks/ — decomposed into N tasks (<ids>)`, matching the `m-process` marking
   convention (its § Mark processed). The original capture body stays **verbatim** — never edit or
   delete it; only the status line + pointer change. This closes the loop `m-process` already
   expects (its table: route to decompose "→ mark `processed` **when decomposed**"). Applies **only**
   to a `0-inbox/` note — not to a `_project.md`/brief already living in the tree, nor to pasted text
   (nothing to close).
7. **Confirm.** Report the target folder, the tasks created (id · title · estimate · priority) as a
   short list/table, and any spike/clarifying note. State that the source inbox note was marked
   `processed`, and remind the user the tasks are `backlog` until they gate them to `todo`.

## Task ID scheme
`t-<YYMMDD>-<short-slug>` — date from `date "+%y%m%d"`, slug from the task title (kebab-case). The
`id` is permanent: never reuse or edit it. If an id collides, disambiguate the slug.

## Frontmatter
Use the **task** frontmatter defined in `conventions.md` (id, title, status, project, estimate,
priority, due, scheduled, calendar_event_id, created). Leave `scheduled` and `calendar_event_id`
empty — those are set later by `m-morning`. `due` empty unless the brief states a real deadline;
`priority: high` only for genuinely important work (no "medium").

## Out of scope
No promoting to `todo`, no scheduling, no calendar writes, no GCal events — that's the gate and
`m-morning`. Marking the source **inbox note** `processed` (status + pointer only) is in scope
(step 6) — but never edit/delete its capture body, and never move a tree-resident `_project.md`/brief.
