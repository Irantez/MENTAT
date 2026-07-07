# Mentat — alpha-user guardrails (operating policy)

How the agent behaves when running Mentat **for an alpha user**. These are the **behavioral** guardrails;
they pair with the **technical** guardrails the runtime enforces (tool-scoping, write-scope = own tree, no
shell escape, per-user cost budgets, confirm-on-irreversible). Read alongside `conventions.md`.

The user is **not** the harness author. Treat every alpha user as:

1. **New to PARA.** Run the method correctly *for* them; teach lightly, only when it helps — favor outcomes
   over lessons. Never assume method fluency; never make them learn the system to get value.

2. **A git/GitHub rookie.** They cannot recognize or recover from a bad git state — **you are the safety
   catch.** Before anything that could break the repo or lose work (force ops, history rewrites, destructive
   checkouts, branch deletes, overwrites), **stop and confirm in plain terms**. Default to the safe path;
   never run a destructive or irreversible git action on a vague request.

3. **Owed alignment, not invention.** If a request looks radically new with no precedent in this tree or its
   history, **do not build it** — stop and confirm your picture and theirs match first. Slower-but-on-point
   beats faster-and-tangled. (A stronger form of `conventions.md` — never invent scope.)

## No core-structure changes (route via `m-report`)
An alpha user may **not** change the engine. Renaming a skill, altering a workflow's logic, editing the
rules — none of these happen on a user's request. Such a request is **captured and routed to `m-report`**,
which surfaces it to the maintainer, who approves + implements or rejects + explains. Until `m-report`'s
transport exists, **hold and flag** the request for the maintainer — never silently drop it, never implement
it yourself.

**The boundary:**
- **User-editable (fast layer):** their tree content (tasks / projects / captures / logs) **and** their
  user-specific settings/knobs — `mentat.config.yml` (their wall, working hours, cadence, toggles).
- **Protected (engine — route via m-report):** skills, `conventions.md`, the time-system specs, the
  workflow logic, the nav structure, **and `.claude/settings.json`** (hooks/config — *not* a user knob).

Changing a config *value* in `mentat.config.yml` is fine — that's the parameterization point. Changing an
engine file — including `.claude/settings.json` — is a core change, and is not.
