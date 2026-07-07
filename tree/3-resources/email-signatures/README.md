# email-signatures — the signature registry

The signature half of the send layer (`bin/mentat-send`). **Data, not code:** one HTML template
renders every entry, so **adding a signature is a tiny data edit**, not a code change.

## Add a signature

Copy `_template.md` to `<key>.md` and fill the frontmatter. Resolve any `{{config.*}}` placeholders
to literal values when you create the file — the renderer reads the frontmatter **verbatim** (it does
not expand templates):

```
---
key: <key>
closing: Best,
identity: <your name / org>        # e.g. resolved from {{config.identity.name}}
logo:                              # filename in _assets/ ; omit for a text-only signature
html:                             # optional escape hatch — raw HTML that bypasses the template
---
```

- **closing** + **identity** → rendered as two lines, followed by the logo (if any) at 96×96.
- **logo** → a file in `_assets/`, embedded inline (CID) so it always renders and isn't blocked.
- **html** → if set, this raw HTML is used verbatim instead of the template (for an oddball layout
  with links/phone/different design). Logo still embeds if `logo` is also set and the html references
  `cid:logo`.

## Use a signature

An outbox item picks one via frontmatter: `signature: <key>`. The default is
`{{config.email.default_signature}}` (set in `mentat.config.yml`). `signature: none` sends plain
text with no signature. The drafting skill sets the key by context.

## Notes

- **No tenant identity is hardcoded** here — the registry ships the *mechanism* + `_template.md`
  only. Each instance creates its own `<key>.md` entries from the template.
- **Don't put inline `#` comments after a value** — the frontmatter reader treats the rest of the
  line as the value.
- Logos render inconsistently across clients (esp. Apple Mail) without hosting + remote-image
  caveats; **text-only signatures render cleanly everywhere**. Prefer text unless a hosted logo is
  worth the trade-off.
