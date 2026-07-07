---
name: m-capture
description: Capture a thought into the Mentat PARA 0-inbox with zero friction. Use whenever the user wants to jot down, save, note, or "remember" a thought, idea, reminder, link, or brief — even a half-formed one — without sorting or acting on it yet. The front door of the capture → process → decompose flow. Mentat ops tree only.
---

# m-capture

Drop whatever the user hands you into `0-inbox/` with **zero friction**. This is the front door of
the capture → process → decompose flow (`engine/conventions.md`). Capturing is cheap and
lossless: never judge, sort, or decompose here — that happens later in the process step
(`m-process`). Just get it saved verbatim and tell the user where it landed.

Why so hands-off? The value of a capture system is that it's *trustworthy* — if the user has to
decide anything to write a thought down, they stop writing thoughts down. So the bar here is "did it
get saved exactly as said, instantly?" Sorting comes later, on purpose.

## Guard
Run only in a Mentat ops tree (`{{config.paths.repo_root}}`). Confirm `0-inbox/` exists before
writing; if it doesn't, stop and say so (you're probably in the wrong directory).

## Input
The thing to capture is the skill arguments. If arguments are empty, ask the user for the thought in
one line, then proceed. Capture the user's words — don't paraphrase or "improve" the content; light
formatting (bullets, a title) is fine.

## Procedure
1. Get the timestamp: run `date "+%Y-%m-%d %H:%M %Z"`. Use the date part for filenames and the full
   string for the `captured` field.
2. Choose a format by size:
   - **Quick line** (a one-liner, a reminder, a link, a single sentence): append a timestamped bullet
     to the running log `0-inbox/quick.md`. Create the file with an `# Inbox — quick captures`
     heading if it's missing. Format: `- HH:MM — <text>`.
   - **Note** (a titled idea, multiple sentences/lines, a brief, anything structured): create a
     dedicated file `0-inbox/<YYYY-MM-DD>-<slug>.md`. Derive `<slug>` from a short title (kebab-case,
     ~3–6 words). If a file with that name already exists, append `-2`, `-3`, … . Use the note
     frontmatter below.
   When unsure, prefer a dedicated note — it's easier to process and to hand to `m-decompose`.
3. Write the file (see formats). Preserve the user's content faithfully — in **whatever language it
   was said in**. Captures are lossless and verbatim; translation (if needed) happens later at the
   `m-process` routing boundary, never here (`conventions.md` § Language).
4. Confirm: report the relative path and a one-line summary of what you saved. If it reads like a
   project/brief, mention `m-decompose` as the natural next step; otherwise note it'll be sorted
   in the process pass (`m-process`). Do **not** decompose, create tasks, or move it now.

## Note frontmatter
Capture frontmatter is intentionally minimal and distinct from task frontmatter — no `id`, no
`status: backlog`. An inbox item is inert until processed.
```yaml
---
captured: 2026-06-01 09:30 WEST   # full timestamp from `date`
type: idea                        # idea | note | task-seed | link | reference
status: inbox                     # always inbox here; cleared when processed
---
```
Body: a `# <Title>` heading, then the content. Keep links and structure the user gave you.

## Examples
- "remember to renew the domain" → quick line in `quick.md`.
- A 5-step product idea with a title → dedicated `<date>-<slug>.md` note, `type: idea`.

## Out of scope
No sorting into projects/areas, no task files, no scheduling, no calendar writes, no translating the
capture. Capture only.
