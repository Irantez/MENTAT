# Budget model (time system) — tenant template

The pace formulas `m-morning`'s budget step uses. Tenant constants come from `mentat.config.yml`
(`{{config.*}}`) — never re-baked here (productization watch #2).

## Inputs (from config)
- `deep_wall_weekly_h` = `{{config.cadence.deep_wall_weekly_h}}` — the weekly deep wall (hard).
- `deep_blocks_per_day` = `{{config.cadence.deep_blocks_per_day}}`, `block_len` =
  `{{config.cadence.block_len}}` — block geometry (forward-planning ceiling).
- rest target/floor — per-tenant (default below until set in config).

## Daily deep pace
`deep_budget_day = min( deep_blocks_per_day × block_len ,  (deep_wall_weekly_h − deep_week_used) ÷ workdays_left )  −  calendar_committed_deep`

- `deep_week_used` = cumulative wall hours this week (read of `_week.md`, working days only).
- `workdays_left` = remaining `{{config.cadence.workdays}}` this week, including today.
- `calendar_committed_deep` = hours of pre-existing `[#deep]` events today.
- On an **off-wall** day `deep_budget_day` is empty (no wall pace).

## Wall accounting
The wall is debited by **block** `open→closed` elapsed (`log-writer.md` §3) — never a per-task tally.
`deep_used` (working days) seals at the weekly close; `deep_offwall` seals at the next-week lock.

> Stub status: mirrors the (currently minimal) engine `budget-model.md`. Flesh out the rest-target
> formula + edge cases when the engine spec is written; keep every constant a `{{config.*}}` ref.
