---
name: m-weekly-review
description: Weekly close and lock for Mentat ops — roll the dailies into _week.md and report deep-work hours against the weekly wall. Use on the close day to seal the week, on the lock day to open the new one, or any day for a read-only standing report. Mentat ops tree only.
---

# m-weekly-review — weekly close + lock

Owns **`_week.md`**, the weekly rollup of the `{{config.cadence.deep_wall_weekly_h}}h` deep-work wall.
Two moments per `cadence.md`: **close** (`{{config.cadence.close_slot}}` — seal the week, report
usage + energy review) and **lock** (`{{config.cadence.review_slot}}` — open + lock the new week). It
**rolls up the dailies** — it holds no tally of its own. Like `m-morning`, this skill
*sequences*; it does **not** restate the `_week.md` format (that's `time-log.md § Weekly log format`)
or the day-close procedure (that's `log-writer.md` §5). If a spec and this file disagree, the spec
wins.

**Guard:** Mentat ops tree only (`{{config.paths.repo_root}}`; the PARA tree + `conventions.md`
present). Otherwise stop.

All targets (the **`{{config.cadence.deep_wall_weekly_h}}h` wall**, placement window) come from
`cadence.md` — **referenced, never re-baked** (`deep_wall: {{config.cadence.deep_wall_weekly_h}} #
ref: cadence.md`; productization watch #2).

---

## Which mode
`get-current-time` → weekday. The **close day** (`{{config.cadence.close_slot}}`) → run **Close**. The
**lock day** (`{{config.cadence.review_slot}}`) → run **Lock** (which closes the prior week first if
needed). Any other day → report current standing **read-only** (recompute the rollup **+ the
captures-this-week rollup, step 5**, print both, change no `status`) unless the user explicitly asks
to force a close/lock.

## Close — seal the week
1. Resolve the current week `<YYYY-Www>` + its `log/<week>/` dir. For each working day
   (`{{config.cadence.workdays}}`), run **day-close** on any daily still missing `closed:`
   (`log-writer.md` §5) — so every actual is final before the rollup reads it.
2. **Roll up the dailies → `_week.md`** (recompute, don't accumulate), **partitioned by `day_type`**:
   - `## Days` — one line per **present** day: `<date>  deep <deep_done>  rest <rest_done>  light <light_done>  ✓`
     (`light_done` = the day's residual). An **`off-wall`** day is marked `OFF-WALL` — its deep feeds
     `deep_offwall`, not the wall. Days with no daily (holiday / none worked) are **noted, not faked**
     (`time-log.md` open-q #1).
   - `deep_used` = Σ `deep_done` across the week's **`working`** dailies (the wall actual) — **plus
     nothing from off-wall**. Individual `(off-wall)`-tagged blocks inside a working day are
     subtracted out of its wall contribution and added to `deep_offwall`.
   - `deep_offwall` = Σ **`off-wall`** dailies' `deep_done` + any `(off-wall)`-tagged block deltas.
   - `deep_remaining` = `deep_wall − deep_used` (derived; `deep_wall` ref `cadence.md`; off-wall never
     touches it).
   - `## Week transitions` — a light digest of the week's meaningful transitions (gates, dones) from
     the dailies' `## Transitions`.
3. Set `status: closed`. **This seals the wall (`deep_used`, working days).** `deep_offwall` may still
   grow over the off-wall days (which land in this same dir) and is **finalized at lock**.
4. **Report** (the weekly close, `cadence.md`): `deep_used / {{config.cadence.deep_wall_weekly_h}}h`,
   remaining, the day-by-day line. Surface the number and prompt the user's energy review. **Light**
   (the residual) is now rolled per day (`light_done`) and may be summed for the week —
   informational, never gates; only **deep** hits the wall.
5. **Captures-this-week rollup** (completes the recency picture the daily cockpit shows;
   `dashboard-spec.md` § Captures). Scan `0-inbox/*.md` for captures whose `captured:` date falls
   within this week's **working-day span** (the weekly window — not the daily rolling 7 days).
   **Report** a `## Captures this week` block: **exact** counts by status (processed / parked / hold /
   unprocessed) and by destination class (tasks, project seeds, decomposed, parked — read from the
   `→ <dest>` breadcrumb), plus highlights (new project seeds, parked items, anything still
   `⚠ UNPROCESSED`). **Report-only, recomputed from `0-inbox` each run** — write **nothing** to
   `_week.md` (the `time-log.md` weekly-log contract is deep-hours only; this rollup is derived, never
   a stored tally → can't drift). Count the files for every figure — never eyeball.

## Lock — open + lock the new week
1. **Close the prior week first** if it isn't already (run Close on it retroactively). Then
   **recompute the rollup over the *whole* prior-week dir** so any **off-wall dailies** (which land
   *after* the close seal) are finalized into **`deep_offwall`** and the `## Days` list — `deep_used`
   (the wall) is unchanged, already sealed on the working days. Then set the prior week `status:
   locked` — both numbers final, no more edits. (Close any still-open off-wall daily via §5 first.)
2. Resolve the **new** week `<YYYY-Www>`; create `log/<new-week>/` and instantiate `_week.md` from
   `_templates/week.template.md`: `week`, `span`, `status: open`, `deep_used: 0.0`, `deep_remaining` =
   `deep_wall` (ref). (`log-writer.md` open-day will create this defensively too if `m-morning`
   runs first — both converge on the same file.)
3. The new week starts fresh against the `{{config.cadence.deep_wall_weekly_h}}h` wall;
   `m-morning` reads its `_week.md` `deep_used` as `deep_week_used`.

## Idempotency
Re-running **recomputes** `_week.md` from the dailies — the dailies are the source, so it's
deterministic and never double-counts. `deep_used` is always `Σ` the dailies, never an accumulator;
close/lock only set `status`.

## Fluid Systems / Mentat
- The dailies are the source; `_week.md` is a **derived rollup** — recomputable, no independent tally
  to drift (the clean fast↔slow seam from `time-log.md`).
- The wall is **referenced** from `cadence.md` / config, never baked — a different tenant swaps
  `mentat.config.yml` and this rollup logic doesn't move (productization watch #2).
- Plain dated markdown, greppable, no lock-in.
