# nav/ — repo geography (agent-facing map)

**What this is:** a navigation index for the agent operating this Mentat instance. It answers **WHERE
things live and HOW to use them**, so the agent finds the right file instantly instead of blind-searching.

**What this is NOT:**
- **Per-user memory is facts about the operator** — decisions, preferences, behaviors. (Lives outside this
  tree, in the agent's memory store.)
- **`engine/conventions.md` is the rules contract** — what's allowed, the gate, the grammar.
- **nav/ is geography** — pointers to real files, each with a how-to and a gotcha. No rules, no facts; the map.

Every pointer here points at a **real, verified file**. Entry grammar: **what you need → exact path → how to
use / gotcha.** Split a section into `nav/<topic>.md` when it outgrows a few lines.

> **Two roots (path convention).** The agent's cwd is the **clone root** (git repo root); the **PARA
> workspace** is the `tree/` subdir (= `config.paths.repo_root`). Pointers here are **clone-root-relative**,
> so tree files carry the `tree/` prefix (e.g. `tree/1-projects/<slug>/_project.md`); files *inside* the
> tree cross-reference each other repo_root-relative (no prefix). **Engine docs** are protected and live at
> the clone root under `engine/` (`engine/conventions.md`, `engine/guardrails.md`, `engine/time-system/`) —
> outside the tree. See `README.md` § Structure.

> **Auto-loaded.** A `SessionStart` hook in `.claude/settings.json` pipes this file into context every
> session (`startup|resume|clear`) via `$CLAUDE_PROJECT_DIR` — the map is pushed to the agent, not dependent
> on remembering to open it. Keep it lean and current so that injection stays cheap and accurate.

---

## Time system
- **Cadence (weekly wall, blocks, working day)** → `engine/time-system/cadence.md`. Targets are
  config-driven (`mentat.config.yml` → `cadence.*`), never re-baked.
- **Deep-budget / pace formula** → `engine/time-system/budget-engine.md` (*how*) + `budget-model.md` (*what*).
- **Deep = block-conferred, not a tag** → `engine/time-system/deep-by-block.md`.
- **Log format contract** → `engine/time-system/time-log.md`; **writer procedure** → `log-writer.md`.
- **Live log** → `tree/2-areas/time-system/log/<YYYY-Www>/<date>.md` + `_week.md` (+ `_templates/`).
- **Dashboard / placement specs** → `tree/2-areas/time-system/{dashboard-spec,matrix-classifier,scheduler}.md`.

## Skills & flow
- **Skills** → `.claude/skills/<name>/SKILL.md` (clone root; the shipping set — see `conventions.md` § Agent skills).
- **The flow** → capture → process (routes only) → decompose (→ backlog) → gate (operator only, → todo) →
  plan → work → seal. Contract: `engine/conventions.md`.
- **GOTCHA:** new skills are created **only** via the `skill-creator` skill — never hand-authored
  (`conventions.md` § Agent skills). Editing an existing skill directly is fine.

## Tree & contracts
- **THE rules contract** → `engine/conventions.md` (read before tasks/projects/gate/tree).
- **Alpha-user guardrails** → `engine/guardrails.md` (behavioral guardrails: new-to-PARA + git-rookie
  + don't-invent; **no engine changes on user request** → route via `m-report`; user-knob vs engine boundary).
- **Tree** → `tree/{0-inbox,1-projects,2-areas,3-resources,4-archive}`; projects have `_project.md` + `tasks/`.
- **Config (per-tenant fast layer)** → `mentat.config.yml` (clone root); engine reads tenant values only via
  `{{config.<path>}}`.
- **Package structure / the two roots** → `README.md` § Structure (clone root = engine + config; `tree/` =
  the PARA workspace).

## Git
- **The `today` / `main` flow** → `engine/conventions.md` § Version control. `today` = persistent
  working/integration branch (all work + PR merges land here); `main` = frozen per-day snapshot advanced
  **only** by `m-sleep`'s `--no-ff` merge. **GOTCHA:** never commit to `main` directly; commit/push only
  when explicitly asked; write messages as repeated `-m` flags (no command substitution).

## Secrets & infra
- **Secrets** → outside both roots at `$<config.secrets.dir_env_var>` (default `MENTAT_SECRETS_DIR`).
  Contract: `tree/3-resources/secrets-strategy.md`. Calendar creds: `tree/3-resources/calendar-creds.md`.
- **Install / verify** → `install.sh` (fresh-host bootstrap over SSH) + `verify.sh` (structural smoke check),
  both at the clone root.

---

## Growing this index
Whenever the agent **blind-searches** for something whose location was non-obvious, or **learns a gotcha**
(an empty/misleading file, a non-obvious owner, a name that doesn't match its content), it records a
**what → path → how / gotcha** entry here — in the matching section, and in a topic sub-file if it warrants
depth. Rules: **verify before you write** (every path confirmed to exist); **geography only** (behaviour →
`conventions.md`, operator facts → memory); **cross-reference, don't copy**; keep entries terse, greppable,
and portable (no machine-specific absolute paths except an inherently machine-local env var).
