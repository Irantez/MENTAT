#!/usr/bin/env bash
# mentat verify.sh — structural smoke check of an installed instance.
# Not a functional test (that's the deploy-side acceptance run) — it proves the package
# landed complete, the config resolves, the version is stamped, and there are zero
# operator-isms (no Mike/host/identity leakage). Exit 0 = PASS, 1 = FAIL.
#
# Usage: bash verify.sh [clone_dir]   (defaults to the script's own dir)
set -uo pipefail
ROOT="${1:-$(cd "$(dirname "$0")" && pwd)}"
TREE="$ROOT/tree"
fail=0
ok(){  echo "  ok   $*"; }
bad(){ echo "  FAIL $*"; fail=1; }

echo "verify: $ROOT"

# 1) PARA tree dirs
for d in 0-inbox 1-projects 2-areas 3-resources 4-archive; do
  [ -d "$TREE/$d" ] && ok "tree/$d" || bad "missing tree/$d"
done

# 2) the 9 shipping skills
for s in m-capture m-process m-decompose m-morning m-next \
         m-sleep m-weekly-review m-open m-report; do
  [ -f "$ROOT/.claude/skills/$s/SKILL.md" ] && ok "skill $s" || bad "missing skill $s"
done

# 3) engine specs (time-system)
TS="$ROOT/engine/time-system"
for f in cadence.md budget-model.md log-writer.md time-log.md dashboard-spec.md \
         scheduler.md budget-engine.md matrix-classifier.md deep-by-block.md; do
  [ -f "$TS/$f" ] && ok "spec $f" || bad "missing spec $f"
done

# 4) nav geography map + session auto-load hook
NAV="$ROOT/nav/INDEX.md"
[ -f "$NAV" ] && ok "nav/INDEX.md" || bad "missing nav/INDEX.md"
SET="$ROOT/.claude/settings.json"
if [ -f "$SET" ] && grep -q 'SessionStart' "$SET" && grep -q 'nav/INDEX.md' "$SET"; then
  ok "SessionStart nav auto-load hook (.claude/settings.json)"
else
  bad ".claude/settings.json missing or no SessionStart nav/INDEX.md hook"
fi

# 5) required config keys non-empty
CONF="$ROOT/mentat.config.yml"
req(){ # regex label
  local v; v="$(grep -E "$1" "$CONF" 2>/dev/null | head -1 | sed -E 's/^[^:]*:[[:space:]]*//; s/[[:space:]]*#.*$//')"
  [ -n "$v" ] && ok "config $2 = $v" || bad "config $2 empty/missing"
}
req '^[[:space:]]*name:'        "identity.name"
req '^[[:space:]]*repo_root:'   "paths.repo_root"
req '^[[:space:]]*mcp_account:' "calendar.mcp_account"

# 6) version stamp matches engine version
if [ -f "$ROOT/.mentat-version" ] && \
   [ "$(tr -d '[:space:]' < "$ROOT/.mentat-version")" = "$(tr -d '[:space:]' < "$ROOT/VERSION")" ]; then
  ok ".mentat-version = VERSION ($(tr -d '[:space:]' < "$ROOT/VERSION"))"
else
  bad ".mentat-version missing or != VERSION"
fi

# 7) no operator-isms in the tree + skills (the productization gate)
ISMS='Mike|/Users/mhlv|[Ll]ucidareia|LUCIDAREIA_SECRETS_DIR|(^|[^A-Za-z])para-(capture|process|decompose|morning|next|close|weekly|drain|call|discovery|summary|onboard)'
HITS="$(grep -rInE "$ISMS" "$TREE" "$ROOT/.claude/skills" "$ROOT/bin" 2>/dev/null || true)"
if [ -z "$HITS" ]; then ok "no operator-isms (Mike / path / lucidareia / para-*)"; \
  else bad "operator-isms found:"; printf '%s\n' "$HITS" | sed 's/^/       /'; fi

# 8) no real secrets committed inside the repo
SHITS="$(find "$ROOT" -name 'env' -path '*secrets*' ! -name 'env.example' 2>/dev/null || true)"
[ -z "$SHITS" ] && ok "no real secrets inside the repo" || { bad "possible secret in repo:"; printf '%s\n' "$SHITS" | sed 's/^/       /'; }

echo
if [ "$fail" -eq 0 ]; then echo "verify: PASS"; exit 0; else echo "verify: FAIL"; exit 1; fi
