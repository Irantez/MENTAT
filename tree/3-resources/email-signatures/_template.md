---
key: default
closing: Best,
identity: {{config.identity.name}}
logo:
html:
---

# Signature template

Copy this file to `<key>.md` (the filename stem IS the signature key) and fill the frontmatter,
resolving any `{{config.*}}` placeholders to literal values — the renderer reads frontmatter
verbatim and does not expand templates. See README.md for the full mechanism.

- `closing` + `identity` → two rendered lines (e.g. `identity: {{config.identity.name}}`, or include
  the address `{{config.email.from}}`).
- `logo` → a filename in `_assets/` (omit for a text-only signature).
- `html` → optional raw-HTML override that bypasses the template.
