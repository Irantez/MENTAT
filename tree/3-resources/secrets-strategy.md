---
title: Secrets strategy — Mentat tenant (per-machine)
type: reference / contract
status: active
---

# Secrets strategy (tenant template)

How a Mentat instance stores and loads secrets, on every machine it runs on. **The repo never holds
secrets.** Env var name is `{{config.secrets.dir_env_var}}` (default `MENTAT_SECRETS_DIR`).

## The model
- **One external dir per machine, addressed only by `$MENTAT_SECRETS_DIR`.** No code hardcodes a path;
  every consumer reads the env var. The location is a per-user knob, not a baked path.
- **Default location:** `~/.config/mentat/secrets/` (dir perms **700**, every file **600**).
- **Never in the repo working tree** → zero commit risk; the seam between *the user's secrets* (fast,
  per-machine) and *the engine* (slow, shared) stays clean.

## Layout (two shapes, one dir)
```
$MENTAT_SECRETS_DIR/
  env                 # KEY=value env-style secrets (600), e.g. CLAUDE_CODE_OAUTH_TOKEN (headless)
  <provider>.json     # file-based creds (e.g. an OAuth client/token), exact name the consumer expects
  clients/            # per-client credentials the user holds to act on a client's account (see below)
```
- **File-based creds** sit at the dir root with the exact names the consumer expects.
- **Env-style secrets** live in `env`, loaded:
  - shell: `set -a; . "$MENTAT_SECRETS_DIR/env"; set +a`
  - systemd (headless host): `EnvironmentFile=%h/.config/mentat/secrets/env`

## Calendar creds
The Google Calendar MCP manages **its own** token store (`~/.config/google-calendar…/tokens.json`) —
left untouched here. `mentat.config.yml` `calendar.creds_ref` points at it / the account; the scheduler
resolves the per-tenant calendar that way (see `calendar-creds.md`).

## Shell loading (Mac)
`~/.zshenv` sets `MENTAT_SECRETS_DIR`; `~/.zshrc` sources the env file once:
`[ -f "$MENTAT_SECRETS_DIR/env" ] && { set -a; . "$MENTAT_SECRETS_DIR/env"; set +a; }`.
Rule: **no secret value lives in `.zshrc`/`.zshenv`** — only the `export MENTAT_SECRETS_DIR=…` pointer
and the source line.

## Per-client scope — `clients/<slug>/`
A credential a client gives the user to act on **their** account (e.g. a CRM long-lived token) is a
different trust domain from the instance's infra secrets, and often grants third-party PII access. It
never goes in the shared `env`; it gets its own subtree:
```
$MENTAT_SECRETS_DIR/
  clients/
    <slug>/            # dir perms 700
      env              # 600 — KEY=value; the dir IS the scope
      meta.md          # 600 — what/owner/sensitivity/rotation; mark third-party-PII access
```
- **Loaded explicitly by the consumer that needs it**, not auto-sourced into every shell.
- **Offboard = `rm -rf clients/<slug>`** — one reversible move.

## Cross-machine = per-machine provisioning (no sync tool, no lock-in)
**No secrets manager, no encrypted-sync** (zero-cost, no lock-in, no first-time-setup friction). Each
machine gets its secrets provisioned once, by hand:
1. `mkdir -p ~/.config/mentat/secrets && chmod 700 ~/.config/mentat ~/.config/mentat/secrets`
2. Put the secrets there (chmod 600 each): **re-auth on that box** where possible (preferred), **or**
   copy over a trusted channel (`scp`), then `chmod 600`.
3. `export MENTAT_SECRETS_DIR="$HOME/.config/mentat/secrets"` in `~/.zshenv`; systemd services use
   `EnvironmentFile=` directly.
4. Verify: a headless smoke test for the token; the calendar MCP auth check.

## First-time setup — the temporary in-repo step
A brand-new user MAY drop installer-requested files into a temporary **`./secrets/`** in the repo root
during setup (gitignored), then **move it out** to `$MENTAT_SECRETS_DIR` and set the var. In-repo is
the *setup convenience*, never the resting place — the installer automates the move-out so the user
never hand-edits paths.

> Note: secrets live outside the repo at `$MENTAT_SECRETS_DIR` (per-machine). The instance ships an
> **empty** `secrets.template/` (shape only, no secrets); the installer copies it to
> `$MENTAT_SECRETS_DIR` and the user provisions creds per-machine.
