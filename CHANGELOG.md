# Mentat — Changelog

All notable changes to the Mentat **engine/package** (the shared slow layer: skills, specs,
conventions, tree template). The per-tenant **fast layer** (a tenant's tree / `mentat.config.yml` /
secrets) is **not** versioned — this tracks only what gets rolled out to tenants. Format loosely
[Keep a Changelog]; versioning [SemVer] with the harness-specific bump rules below.

## Bump rules (harness semantics)
- **PATCH** `0.1.x` — fixes / refinements to existing skills or specs; no new capability, no tenant
  migration.
- **MINOR** `0.x.0` — a new subsystem / capability (a skill, guardrails, monitoring, a front-end), or a
  pre-1.0 behaviour / contract change.
- **MAJOR** `1.0.0` — **reserved for the productization trigger** and any breaking tenant-contract
  change that needs migration. Stays `0.x` until Mike triggers productizing Mentat (`CLAUDE.md`).

The deployed-instance version is stamped at install (`.mentat-version`); the upgrade gap =
engine `VERSION` − instance version (what the improve-in-flight loop pushes).

---

## 0.2.1 — 2026-07-07 (m- command prefix + engine docs out of tree/)
PATCH — structural refinements, no new capability, no tenant deployed yet.

### Changed
- **Skill commands renamed `mentat-<verb>` → `m-<verb>`** — all 9 skills (`m-capture`, `m-process`,
  `m-decompose`, `m-morning`, `m-next`, `m-sleep`, `m-weekly-review`, `m-open`, `m-report`) and every
  reference. "Mentat" stays the product/concept name; the `bin/mentat-*` tools keep their full name —
  only the invokable skill prefix shortened (typing QoL). Naming rule added to `conventions.md`.
- **Engine docs moved out of the user-writable `tree/` into a clone-root `engine/` zone**
  (`t-260625-engine-docs-out-of-tree`) — `conventions.md`, `guardrails.md`, and the nine time-system
  **specs** now live at `engine/` (`engine/conventions.md`, `engine/guardrails.md`,
  `engine/time-system/*.md`); `tree/` is now **pure user content**. The time-**log data**
  (`tree/2-areas/time-system/log/`) stays in the tree — only the specs moved. Removes the accidental-wipe
  surface (a user tidying their `3-resources/` could no longer clobber the rulebooks) and sets up the
  eventual engine/tree repo split. All path references rewritten (skills, `nav/INDEX.md`, spec cross-refs,
  `README.md` § Structure, `verify.sh`); the three-zone path-reference rule documented in `README.md`.
  **Resolves the 0.1.1 Known/deferred item.** Still tracked separately: the hard read-only *lock*
  (`t-260625-guardrail-enforcement`) and the repo split (`t-260624-split-engine-tree-repos`).

## 0.2.0 — 2026-06-30 (email layer)
MINOR — a new subsystem: the engine's **email layer**, ported forward from the Lúcidareia harness and
genericized (tenant identity/paths stripped, env var renamed, identity config-driven). New engine code
lives in `bin/` at the clone root.

### Added
- **`bin/mentat-send`** — Gmail send primitive (scope `gmail.compose`) with a STANDING
  human-verification gate: a draft is staged into the operator's real Gmail Drafts for native
  preview/edit, then the *same* draft is sent on approval (no preview↔send drift). Outbox items are
  `tree/0-inbox/outbox/<id>.md` frontmatter files (`pending → staged → approved → sent`).
- **`bin/mentat-triage`** — inbound triage (scope `gmail.metadata`, **body-incapable by scope** —
  Google refuses bodies/`q` search). Ranks the inbox by metadata signals only (known contact from
  `tree/3-resources/people/`, Gmail IMPORTANT/UNREAD/category). Ships **enabled** (safe).
- **`bin/mentat-read`** — gated body-read tier (scope `gmail.readonly`) with the 4-tier
  deny/allow/consent/confirm policy (`tree/3-resources/email-read-policy.md`). **Default-OFF.**
- **`bin/mentat-act`** — act tier (scope `gmail.modify`): archive / mark-read / label / trash, all
  reversible (no permanent delete). **Default-OFF.**
- **Signature registry** (`tree/3-resources/email-signatures/`) — one HTML template renders every
  entry; adding a signature is a data edit. Ships the **mechanism** (`README.md`) + a generic
  `_template.md` only (tenant signatures/logos are NOT shipped). Picked per outbox item
  (`signature: <key>`), default `email.default_signature`, `none` for unsigned.
- **`requirements.txt`** (google-api-python-client, google-auth-oauthlib, PyYAML) + an idempotent
  **venv bootstrap** in `install.sh` (creates `.venv`, pip-installs deps); `.venv/` gitignored.

### Privacy model
- **Metadata vs body split.** Triage cannot read bodies (enforced by Google via the metadata scope);
  reading a body is a separate, gated verb because content leaves the machine to the model.
- **Read/act default-off behind `toggles.email_read_enabled` (false).** Reading message bodies sends
  content to the model; NDA-covered mail needs a commercial + **zero-data-retention (ZDR)** arrangement
  first. `mentat-read` + `mentat-act` refuse with a clear message pointing at the toggle + the ZDR
  requirement until enabled. Send + triage are unaffected.

### Config (contract additions)
- **`email.from`** — the send-from address (no hardcoded identity; empty → clear runtime error).
- **`email.default_signature`** — default signature key.
- **`toggles.email_read_enabled: false`** — the read/act opt-in (ZDR gate).

### Changed
- **`verify.sh`** — the operator-isms scan (§7) now also scans **`$ROOT/bin`** (previously only
  `tree/` + `.claude/skills`), so engine code is held to the same no-leakage gate; the ported scripts
  are clean.
- **Env var** `LUCIDAREIA_SECRETS_DIR` → **`MENTAT_SECRETS_DIR`** throughout the email layer (matches
  install.sh / secrets strategy), error messages included.

## 0.1.2 — 2026-06-30 (skill/spec refinements synced from the harness)
PATCH — refinements to existing skills + time-system specs synced forward from the Lúcidareia harness
(first content sync since the v0.1.1 fork). No new capability, no tenant migration. Ported as semantic
deltas into the genericized engine copies (tenant history stripped), not file-copies.

### Changed
- **m-decompose** — now **auto-marks a `0-inbox/` source `processed`** on decompose (new step 6:
  status + pointer only; the capture body stays verbatim), closing the loop `m-process` already
  expects. Out-of-scope updated to match.
- **Day-open boundary catch-up** (`log-writer.md` §1.0 + `m-morning` step 1) — before opening today,
  walk forward from the last-activity date: **close every unclosed prior daily, then lock every unlocked
  prior week before opening a new one** (lock-then-open). Makes the open self-healing across any gap — the
  persistent, always-checked-out `today` branch can't prove day-freshness on its own.
- **Capture ledger surfaces `0-inbox/quick.md`** (`m-morning` step 1 + `dashboard-spec.md` § Captures)
  — quick.md's inline `- HH:MM — text` lines are skipped by both the inbox scan and the dated-file
  date-filter; now surfaced as `⚠ UNPROCESSED` **regardless of the 7-day window** (unprocessed by
  construction), fixing a late-capture blind spot.
- **Rest blocks placed at confirm** (`scheduler.md` + `m-morning` steps 5 & 8) — "late-bound" refers
  to a rest slot's *content* (which habit fills it), **not** the calendar event; every planned rest slot
  gets a `[#rest]` event at confirm (an empty `[rest]` placeholder if unfilled), exactly like a deep block.

## 0.1.1 — 2026-06-25 (alpha-user guardrails + structure docs)
Refinements after extracting the engine to its own repo.

### Added
- **Alpha-user guardrails** (`tree/3-resources/guardrails.md`) — behavioral guardrails for running Mentat
  *for* an alpha user: treat them as new-to-PARA + a git/GitHub rookie, never invent (verify alignment on
  anything novel), and **never change the engine on their request** — core-change requests route to
  `m-report`. Boundary: user knobs (`mentat.config.yml`) editable; engine (skills, `conventions.md`,
  specs, `.claude/settings.json`) protected. Wired into `conventions.md` + `nav/INDEX.md`.

### Changed
- **`README.md` § Structure** — documented the **two roots** (clone root = engine + config; `tree/` = the
  PARA workspace = `config.paths.repo_root`) as the "where is what" convention; full annotated layout.
- **`nav/INDEX.md`** — tree pointers made **clone-root-relative** (`tree/` prefix), matching the path
  convention; added a two-roots note + a guardrails entry.

### Fixed
- **`.claude/settings.json`** — removed a mislabeled `$schema` (the JSON-Schema *meta-schema* URL, wrong on
  an instance/config file; Claude Code ignored it, so no behaviour change).

### Repo
- **Engine extracted to its own repo** (`git@github.com:mhlv/mentat.git`) via `git subtree split` (history
  preserved), out of the Lúcidareia ops repo. The planning half (brief / tasks / tester plan) stays in
  Lúcidareia `1-projects/mentat-alpha/`.

### Known / deferred
- Engine docs (`guardrails.md`, `conventions.md`, the time-system specs) still live **inside the
  user-writable `tree/`**, so they're exposed to accidental edits. Relocating them to an engine zone (out of
  `tree/`) is tracked by `t-260625-engine-docs-out-of-tree`; the hard read-only lock is
  `t-260625-guardrail-enforcement` (both in the planning half).

## 0.1.0 — 2026-06-25 (first deployable alpha substrate)
The minimal deployable Mentat substrate: a tenant-parameterized harness a fresh alpha tester can run
(PARA + time-system + calendar scheduler). Built 2026-06-23.

### Added
- **Per-tenant config contract** `mentat.config.yml` — the single fast-layer seam (identity / paths /
  calendar / cadence / toggles); engine reads tenant values only from here.
- **Tenant-parameterized PARA tree** skeleton + `conventions.md` (`{{config.*}}` placeholders).
- **Tenant time-system** — parameterized `cadence.md` + `budget-model.md` + the five morning-cockpit
  engine specs (`dashboard-spec` / `scheduler` / `budget-engine` / `matrix-classifier` /
  `deep-by-block`) + `log-writer` / `time-log` + empty `log/` + daily/week templates.
- **Secrets strategy** generalized to `$MENTAT_SECRETS_DIR` + empty `secrets.template/` + `.gitignore`.
- **Per-tenant calendar-creds wiring** contract (`calendar-creds.md`).
- **Versioning system** — this `VERSION` + `CHANGELOG`; instance-version stamp at install.
- **`today` / `main` git flow** (`conventions.md` § Version control) — `today` is the persistent
  working/integration branch (all work + PR merges land here); `main` is a frozen per-day snapshot advanced
  **only** by `m-sleep`'s `--no-ff` merge. Clean fast↔slow seam, conflict-proof `main`. Commit/push only
  when asked; messages as repeated `-m` flags (no command substitution).
- **Navigation system (`nav/`)** — agent-facing repo geography map (`nav/INDEX.md`) + growth rule
  (`conventions.md` § Navigation), **auto-loaded** into context every session by a `SessionStart` hook in
  `.claude/settings.json` (`startup|resume|clear`, portable via `$CLAUDE_PROJECT_DIR`). The map is pushed to
  the agent, not dependent on it remembering to consult it.
- **Skill-creation rule** — new skills are created **only** via the `skill-creator` skill, never
  hand-authored (`conventions.md` § Agent skills). Editing an existing skill directly is fine.

### Changed (engine model)
- **Deep is conferred by the block, not a gate-time tag** — no deep/light prompt at the gate; off-block
  work classified at done; light = residual list. (Reworked conventions, log-writer, the dashboard/
  scheduler engine specs, and `m-morning`.)

### Install
- Install routine over SSH (`install.sh`) + `.mentat-version` stamp + structural smoke check (`verify.sh`).

_Sealed 2026-06-25 as the deployable substrate (then extracted to its own repo — see 0.1.1). Full
fresh-host acceptance (a filled config on a clean tenant host) is still to be exercised on the first real
deploy._
