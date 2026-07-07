---
title: Calendar creds — per-tenant scheduler wiring (tenant template)
type: reference / contract
status: active
---

# Calendar creds — per-tenant scheduler wiring

How the scheduler (`m-morning` / `m-next` / `m-sleep`) reaches **this tenant's own** Google
Calendar — never a hardcoded account. Everything resolves from `mentat.config.yml` + the secrets dir,
so a fresh tenant only re-auths once.

## Resolution chain (config → MCP → calendar)
1. **Account** — the calendar MCP account nickname is `{{config.calendar.mcp_account}}`. Every MCP call
   (`get-current-time`, `list-events`, `create-event`, …) targets that account.
2. **Calendar** — operate on `{{config.calendar.default_calendar}}` (default `primary`). The tenant's
   own primary calendar; no shared/foreign calendar id is ever baked in.
3. **Creds** — `{{config.calendar.creds_ref}}` is a **pointer**, not inline OAuth. The Google Calendar
   MCP manages its **own** token store (`~/.config/google-calendar…/tokens.json`) — see
   `secrets-strategy.md` § Calendar creds; the instance never copies the token into the repo. `creds_ref`
   records where that store / account lives so provisioning is explicit.

## What the scheduler must NOT do
- No hardcoded email / account / calendar id anywhere in skill bodies — only `{{config.calendar.*}}`.
- Never write to a calendar other than the tenant's `{{config.calendar.default_calendar}}`.
- Engine-owned events (block `[#deep]`/`[#rest]`, prep tasks) only — same ownership rules as the live
  reconcile-on-done flow.

## Fresh-tenant setup (one-time)
1. Fill `calendar.mcp_account` in `mentat.config.yml`.
2. **Authenticate the calendar MCP** for the tenant's Google account on their machine (the OAuth flow
   runs on the box; the token lands in the MCP's own store — nothing in the repo).
3. Smoke test: `m-morning` runs end-to-end — reads the tenant's events, places a deep block, writes
   back `ev:` — proving the per-tenant calendar wiring holds.

## Applied in the skills (folded to #6)
The actual edits to the `mentat-*` skill bodies — replacing every calendar reference with
`{{config.calendar.*}}` resolution — land in `t-260623-package-install-ssh` (#6), where the skills are
copied into the package and parameterized via `skill-creator`. **This file is the contract those edits
implement.**
