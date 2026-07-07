# mentat-package — parallel instance template (Mentat alpha)

The **deployable substrate** a Mentat alpha-tester gets: a clean, tenant-parameterized PARA tree +
config. This is the *parallel test/product instance* — **separate from Mike's live Lúcidareia
harness**, which is untouched (it keeps `LUCIDAREIA_SECRETS_DIR` and its current setup). The product
instance reads everything tenant-specific from `mentat.config.yml` and uses `MENTAT_SECRETS_DIR`.

Built by the `mentat-alpha` project's substrate tasks (`para/1-projects/mentat-alpha/`, #1–#6, done):
config contract, tenant-parameterized tree + `conventions.md`, time-system, scheduler creds, secrets
strategy, and the SSH install routine. Config contract: `../para/1-projects/mentat-alpha/config-contract.md`.

## Structure — the two roots (where is what)
A deployed instance has **two roots**, and that split is the whole organizing convention:

1. **Clone root** (`<clone_dir>/` — the agent's working dir **and** the git repo root): the **engine +
   tenant config**. Versioned, shared/slow, shipped to every tenant.
2. **`tree/`** (= `config.paths.repo_root`): the **PARA workspace** the agent actually operates on — the
   tenant's fast layer. All PARA content lives here.

```
mentat-package/                  ← clone root = agent cwd = git repo root
  .claude/
    skills/                      # the 9 m-* skills (the engine; Claude Code loads these)
    settings.json                # SessionStart hook → auto-loads nav/INDEX.md into context
  engine/                        # engine docs — protected, NOT user-editable
    conventions.md               # the rules contract
    guardrails.md                # alpha-user operating guardrails
    time-system/                 # cadence, budget, log-writer, dashboard/scheduler specs
  nav/INDEX.md                   # repo geography map (agent-facing; auto-loaded each session)
  mentat.config.yml              # per-tenant fast-layer values (fill per tenant)
  VERSION  .mentat-version       # engine version / installed-instance stamp (upgrade gap = the diff)
  verify.sh  install.sh          # structural smoke check / fresh-host bootstrap over SSH
  secrets.template/              # EMPTY secrets shape (real creds live OUTSIDE, at $MENTAT_SECRETS_DIR)
  CHANGELOG.md
  tree/                          ← the PARA workspace = config.paths.repo_root (pure user content)
    0-inbox/  1-projects/  2-areas/  3-resources/  4-archive/
    2-areas/time-system/log/     # the tenant's actual time log (data; the specs live in engine/)
```

**Path-reference rule** — three zones. (1) Files **inside `tree/`** (user content) reference each other
**repo_root-relative** (e.g. `1-projects/<slug>/_project.md`), portable wherever the tree is mounted.
(2) **Engine docs** in `engine/` reference each other clone-root-relative (`engine/conventions.md`,
`engine/time-system/log-writer.md`) and point at tree data with the `tree/` prefix. (3) Files at the
**clone root** (`nav/`, skills) reference the tree with a `tree/` prefix and the engine docs with an
`engine/` prefix. Secrets sit in **none** of these — they live outside at `$MENTAT_SECRETS_DIR`.

## Templating convention
Engine docs reference tenant values with `{{config.<path>}}` placeholders, resolved at runtime by the
agent from `mentat.config.yml`. Examples: `{{config.identity.name}}`, `{{config.paths.repo_root}}`,
`{{config.cadence.deep_wall_weekly_h}}`, `{{config.secrets.dir_env_var}}`. **No tenant value is
hardcoded** in the tree/skills — that's the productization seam (watch #1/#2/#6) held clean.

## Instantiate (manual, for now — #6 automates over SSH)
1. Copy `mentat-package/` to the tenant host as their repo root.
2. Fill `mentat.config.yml`.
3. Provision secrets at `$MENTAT_SECRETS_DIR` (empty structure ships; creds per-machine — #5).
4. The installer stamps the deployed engine version into `.mentat-version` (see Versioning).

## Versioning
The **engine/package** version lives in `VERSION` (currently `0.1.0`); changes + bump rules are in
`CHANGELOG.md`. Versioning tracks the **shared slow layer** (skills / specs / conventions / template) —
**not** a tenant's fast layer (their tree / config / secrets). On install, the running engine version is
stamped into the tenant instance as `.mentat-version`; the **upgrade gap = `VERSION` − `.mentat-version`**
is what the improve-in-flight loop pushes. SemVer with harness semantics: PATCH = fixes, MINOR = new
capability / pre-1.0 contract change, MAJOR `1.0.0` = the productization trigger.
