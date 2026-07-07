# Deep is conferred by the block, not a gate-time task tag — tenant template

The model the time system runs on: **deep work is conferred by the block, not by a tag set at the
gate.** This supersedes any gate-time deep/light checkbox.

> **Tenant values are config-driven.** The wall, workdays, and window come from `mentat.config.yml`
> via `{{config.<path>}}` (see `../conventions.md`) — never hardcoded here.

## The model
1. **Gate = just `backlog → todo`.** No deep/light prompt. (The agent may still apply a tag ad hoc —
   see #3.)
2. **Deep is conferred by the block, not the task.** Blocks are attributed to a **project/area**
   (`cadence.md`). You work *that project's* tasks inside its block; any task worked in a deep block is
   deep **by design**. There is **no per-task `deep` placement filter** — `m-morning` places blocks
   by project/area and pulls that project's `todo` tasks as the agenda. "What's block-worthy" is no
   longer a task attribute; it's which project you choose to block.
3. **Tags are ad hoc, anytime.** `delegated` (and `deep` as an *outcome* label, see #4) are applied when
   they carry meaning — by the user, or by the agent when it sees the need (e.g. the agent auto-applies
   `delegated` when work goes to an external party). **Never a forced gate prompt.**
4. **Off-block / off-window work → classified at done.** When a task is worked **outside any open
   block** and flips to `done`, the agent asks **"was this deep work?"** as part of the existing
   **reconcile-on-done** routine (`log-writer.md` §7 / `../conventions.md` §
   reconcile-on-done) — not at start.
   - **Deep →** record it as a **retroactive block line** for its `doing→done` elapsed, tagged
     `(off-wall)` if off-window/off-wall (feeds `deep_offwall`) or debiting the wall if in an
     un-closed working-day span. Apply `deep` to the task as the outcome label.
   - **Light →** residual, untracked.
   - **In-block work needs no question** — the block already confers deep and already debits the wall
     by its `open→closed` elapsed. Do **not** also debit the task (no double-count).

## Why (rationale)
- **Measure reality, not prediction.** The system already debits the wall by *real elapsed block time*,
  not estimates, and calibrates estimates from actuals. Classifying deep by *where the work happened*
  (observed) rather than a gate-time guess (predicted) is the same principle applied to the deep axis.
- **Less friction.** No mandatory checkbox at every gate; no start-time prompt for off-block work.
- **Leans on existing mechanisms:** the block is already the wall unit and already project/area-scoped;
  reconcile-on-done already fires on every `→done` and journals `exec +Xh`. We remove a tag and a
  prompt; we don't add new state.
- **Keeps the invariant clean:** "the block is the only thing that debits the wall." Off-block deep
  work is recorded as a (retroactive, off-wall) **block line**, not a reintroduced per-task wall debit
  (the per-task debit was deliberately retired — `../conventions.md`).

## The `deep` tag under this model
It survives, but its role is narrow: **not a gate-time placement filter.** It's (a) the *outcome
label* the agent applies to off-block work classified deep at done, and (b) a greppable marker. It is
**not** required for a task to enter a block — block membership comes from the block's project/area.

## How the engine consumes this model
The model is the contract the rest of the time system reads:
- `cadence.md` — light = work *not done in a block*; placement is by project/area.
- `../conventions.md` — § gate (no prompt) + § tags (deep as outcome label) +
  § time-system eligibility (deep is block-conferred).
- `log-writer.md` §7 — reconcile-on-done carries the off-block at-done deep/light question +
  retroactive-block-line recording.
- `budget-engine.md` — task-level deep is by block; the wall is debited by block deltas only.
- `matrix-classifier.md` — the deep set is the blocked project's `todo` agenda, not a tagged subset.
- `m-morning` — block placement is by project/area; no gate tag prompt.
