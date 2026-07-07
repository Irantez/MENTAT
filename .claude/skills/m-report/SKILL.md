---
name: m-report
description: Send prose feedback about Mentat back to the maintainer — the alpha feedback input surface. Use when an alpha tester wants to report a bug, a rough edge, a confusing moment, a wish, or any "this didn't work" / "it would be better if" comment about the Mentat harness itself. PLACEHOLDER — transport/storage logic not yet built. Mentat ops tree only.
---

# m-report — alpha feedback surface (placeholder)

> **Status: placeholder.** This skill is a **stub**. The real capture/transport/storage logic is
> built **retrospectively** — tracked by task **`t-260624-m-report-logic`** in the `mentat-alpha`
> project. Until that lands, this file only declares the surface and its intent; it does **not**
> implement how feedback is stored or sent.

## What this skill is for
`m-report {message in prose}` is how a Mentat **alpha tester** sends feedback about the harness
itself back to the maintainer — separate from `m-capture` (which captures the *tester's own*
thoughts into *their* PARA inbox). Feedback here is **about Mentat**: a bug, a confusing step, a rough
edge, a feature wish, "this skill did the wrong thing", "the morning plan put a call in a deep block",
etc. The tester types it as plain prose; the skill is the front door for getting that prose to the
maintainer.

## Roughly what it will do (once `t-260624-m-report-logic` is built)
- Take the tester's prose message (the skill arguments) verbatim — lossless, in whatever language it
  was written.
- Stamp it with light metadata for triage: timestamp, the tenant
  (`{{config.identity.name}}`), and (if resolvable) which skill / moment the feedback is about.
- Hand it to a feedback **transport/store** back to the maintainer — the exact channel is the open
  design decision the logic task resolves (e.g. an outbound feedback queue, a dedicated branch, an
  API). **Not decided here**; this stub deliberately implements none of it.

## Until then
If invoked now, **do not fabricate a transport.** Acknowledge that this is the feedback surface,
preserve the tester's message verbatim, tell them the delivery mechanism is still being built
(`t-260624-m-report-logic`), and — so the feedback isn't lost in the meantime — drop it as a
plain note in `0-inbox/` tagged as Mentat feedback (a stopgap, not the real channel). Don't route it,
don't act on it, don't treat it as the tester's own PARA capture.

## Out of scope (for the placeholder)
No transport, no storage backend, no queue, no API calls, no PARA routing of the feedback. This file
exists so the surface is named and reserved; the behaviour arrives with the logic task.
