---
name: m-sleep
description: Interactive evening day-close for Mentat ops — review the day, capture off-schedule work, close the daily log, then scaffold the next working day. Use when the user wants to wrap up, close out, or "put the day to bed" — the evening bookend to m-morning. Mentat ops tree only.
---

# m-sleep — the evening bookend

The deliberate, **interactive** day-close — the evening counterpart to `m-morning`. Where
m-morning's open-step finalizes the prior daily **silently/mechanically** (`log-writer.md`
§1.1), m-sleep makes the close a **reviewed moment**: what got done, what time it cost, and —
the one genuinely new beat — **what happened off the plan** that would otherwise vanish. It then
scaffolds the next working day.

Like its siblings, this skill **sequences** the time-system specs; it does **not** restate them
(single source, no drift). Mechanics live in `engine/time-system/log-writer.md` (day-close §5,
reconcile-on-done §7, **block close + off-schedule §8**, `_week.md` refresh §1.2) and `time-log.md`
(formats); if a spec and this file disagree, the spec wins.

**Guard:** Mentat ops tree only (`{{config.paths.repo_root}}`; the PARA tree + `conventions.md`
present). Otherwise stop.

All targets (the `{{config.cadence.deep_wall_weekly_h}}h` wall,
`{{config.cadence.placement_window}}` placement window, budgets) come from `cadence.md` /
`budget-model.md` — **referenced, never re-baked** (productization watch-list #2).

**Relationship to existing work:** light time is no longer a tracked bucket — it's the **residual**
(`day-span − deep − rest`, `log-writer.md` §5), so there is no light ledger to build (don't build
what you can subtract). m-sleep still captures off-schedule **project facts** to `0-inbox/`; it
does **not** ledger light time.

---

## The run

### 1 — Review the day (read-only)
`get-current-time` → today's date + ISO week → the daily `log/<week>/<date>.md`. From its
`## Transitions` + today.md's plan, present back to the user:
- **Blocks today** — each `open→closed` block with its project/area + elapsed (= the wall debit);
  flag any block still `open` (the over-block guard, §8 — close it in step 3).
- **Tasks done today** — each `doing→done` with its `exec` elapsed, **every line carrying its
  project** (a bare id/title is illegible; this holds in chat too). Calibration only — not the wall.
- **Deep used today** (Σ block deltas) vs `deep_budget_day`, and week-to-date vs the
  `{{config.cadence.deep_wall_weekly_h}}h` wall.
- **Still open** — `doing` tasks or `open` blocks not closed, planned picks not done → roll or drop?
- **Standing-list reconcile (reconcile-on-consume)** — if the day included a `[#rest]` block that
  drew down a standing accumulator list in `3-resources/` (e.g. a shopping/errands list — if the
  tenant keeps one), **ask: "did you finish it? can I clear the list?"** Full clear → empty that
  list's open section; partial → strike only finished items, carry the rest. **The user's call, never
  inferred** (mirror of reconcile-on-done). The next `m-morning` open is the backstop if
  m-sleep is skipped. *(Skip this beat cleanly if the tenant keeps no such list — it degrades to
  nothing.)*
No writes yet; this is the read-back the user reacts to (any list clear, on their OK, lands in step
3).

### 2 — Capture off-schedule work  → `log-writer.md` §8
**Prompt the user:** anything today that happened off the plan? Two kinds, handled differently:
- **Off-schedule deep work** — a live agent session refining an area (harness / spec / the time
  system / conventions / PARA): log it as **a deep block on that area** — `(scheduled)→open` …
  `open→closed deep +Xh` (real elapsed). No separate `deep-admin` category; a block is deep by
  definition. **The user's call** whether a session counts as a block (the agent never self-credits
  silently; it may *ask*).
- **Off-schedule light work** — IRL meetings, calls, admin, errands: **not time-logged.** Light is
  the residual (step 3), so the day-span already counts it. What m-sleep captures from it is
  **project facts** (a decision, a lead, a commitment) → `0-inbox/` via capture (lossless), for
  `m-process` to route next run. m-sleep **captures, never routes/gates/invents**
  (capture→process boundary); correct an existing artifact in place **only** when it's a direct fix
  (e.g. resolving a flag a task already carries).
Skip cleanly if the user says nothing happened off-plan.

### 3 — Close the day  → `log-writer.md` §5 (+ §7 for any late `done`)
First **close any still-open block** (§8: a `(scheduled)→open` with no `open→closed` → write the
close line, `deep +Xh` = close − open). Then run **day-close** on today's daily: confirm `opened:`,
stamp `closed: <date HH:MM>`; compute actuals from the journal — `deep_done` = Σ the day's **block**
deltas (incl. any step-2 area block), `rest_done`, and **`light_done` = (closed − opened) −
deep_done − rest_done** (the residual, floor 0); refresh `_week.md` `deep_used` **+ `deep_offwall`** =
Σ finalized dailies **partitioned by `day_type`** (§1.2). **On an `off-wall` day** (a non-working day,
or any `(off-wall)`-tagged block) the day's deep feeds `deep_offwall`, never `deep_used` — it's
counted, not walled. Task `exec` deltas are calibration only, never summed. Any task the user flips to
`done` runs the shared **reconcile-on-done** routine (§7) — clear `scheduled`, ownership-safe calendar
delete, void stale plan refs; the done line carries **no wall delta**. Idempotent (re-close
recomputes, never double-counts).

### 4 — Scaffold the next day  → `m-morning`
**Invoke `m-morning`** for the **next day**, passing the intent "plan the next day" so it skips
its spent-window prompt (m-sleep already made that call). By default the next day is the **next
working day** (skip non-working days per `cadence.md` / `{{config.cadence.workdays}}`) — but **if the
user says they intend to work an upcoming non-working day**, scaffold that instead: m-morning
opens it `off-wall` (no wall budget; hours → `deep_offwall`). m-sleep **calls** m-morning
— it never reimplements planning (respect the boundary). The prior daily is already `closed:`, so
m-morning's open-step finalize no-ops (idempotent).

**Off-wall close (non-working day).** m-sleep runs on an off-wall day exactly as on a working
day (steps 1–3 seal the off-wall daily). Step 4: offer to scaffold the **next** day — another
off-wall day if the user intends to keep working, else stop (the next working-day open +
`m-weekly-review` lock pick it up).

**Close-day branch:** the *week* seal is `m-weekly-review`'s job, not this skill. On the
**close day** (`{{config.cadence.close_slot}}`), m-sleep does steps 1–3 for the daily, then
hands to **`m-weekly-review`** (close) — which seals the **wall** (`deep_used`, working days).
Any off-wall work then lands in the same week dir and is folded into **`deep_offwall`** at **lock**
(`{{config.cadence.review_slot}}`). If the user intends to work a non-working day, step 4 may still
scaffold it (off-wall) after the week-close.

## Idempotency
Steps 1–2 are read-or-append only; day-close (§5) recomputes actuals and dedups transitions (§4), so
re-running never double-closes or double-counts. The m-morning call is itself idempotent
(overwrites today.md, reconciles GCal by `calendar_event_id`).

## Fluid Systems / Mentat
- **Close at the bookend, not inside the open.** Pulling day-close out of m-morning's silent
  open-step into its own reviewed moment isolates a slow/deliberate beat (reflection + capture) from
  the fast morning plan — optimal coupling, not minimal. m-morning's mechanical finalize stays
  the **backstop** for days m-sleep is skipped — no single point of failure.
- **Off-schedule capture = capture, not process.** It feeds `0-inbox/`, never routes — the
  capture→process→plan boundary holds, so the slow router (`m-process`) stays the one place
  scope is decided.
- Plain dated markdown, greppable, no lock-in; targets referenced from `cadence.md` (productization
  watch #2).
