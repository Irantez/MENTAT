#!/usr/bin/env bash
# mentat install.sh — bootstrap a Mentat instance on a fresh host.
#
# Transport-agnostic: run it however you reached the host (plain ssh, Tailscale SSH,
# or locally). It git-clones the tenant repo, provisions the EMPTY secrets dir, stamps
# the engine version, and runs the structural smoke check. SSH is only the first contact;
# from here the instance operates + upgrades over git.
#
# Idempotent: clone-if-absent / pull-if-present; never clobbers a filled config or real
# secrets; re-stamps the version; safe to re-run.
#
# Usage (args OR env):
#   bash install.sh <tenant_repo> <clone_dir> <secrets_dir>
#   MENTAT_TENANT_REPO=… MENTAT_CLONE_DIR=… MENTAT_SECRETS_DIR=… bash install.sh
#
# Layout after install:
#   <clone_dir>/.claude/skills/…        ← Claude Code loads skills from here (cwd = clone_dir)
#   <clone_dir>/bin/…                   ← engine tools (email layer: mentat-send/triage/read/act)
#   <clone_dir>/.venv/                  ← Python venv for bin/ (from requirements.txt)
#   <clone_dir>/tree/…                  ← the PARA tree; config.paths.repo_root points here
#   <clone_dir>/mentat.config.yml VERSION .mentat-version requirements.txt secrets.template/
set -euo pipefail

TENANT_REPO="${1:-${MENTAT_TENANT_REPO:-}}"
CLONE_DIR="${2:-${MENTAT_CLONE_DIR:-}}"
SECRETS_DIR="${3:-${MENTAT_SECRETS_DIR:-}}"

err(){ echo "install: ERROR: $*" >&2; exit 1; }
[ -n "$TENANT_REPO" ] || err "tenant repo required (git url or local path) — arg 1 or \$MENTAT_TENANT_REPO"
[ -n "$CLONE_DIR" ]   || err "clone dir required (install destination) — arg 2 or \$MENTAT_CLONE_DIR"
[ -n "$SECRETS_DIR" ] || err "secrets dir required (per-machine, OUTSIDE the repo) — arg 3 or \$MENTAT_SECRETS_DIR"

# 1) Clone-if-absent / pull-if-present (idempotent)
if [ -d "$CLONE_DIR/.git" ]; then
  echo "install: repo present at $CLONE_DIR → git pull --ff-only"
  git -C "$CLONE_DIR" pull --ff-only
else
  echo "install: cloning $TENANT_REPO → $CLONE_DIR"
  git clone "$TENANT_REPO" "$CLONE_DIR"
fi

REPO_ROOT="$CLONE_DIR/tree"
[ -d "$REPO_ROOT" ] || err "expected a tree/ dir in the repo (looked for $REPO_ROOT)"
CONF="$CLONE_DIR/mentat.config.yml"
[ -f "$CONF" ] || err "missing mentat.config.yml in the repo"

# 2) Point paths.repo_root at the real install location (idempotent; preserves trailing comment)
awk -v rr="$REPO_ROOT" '
  /^[[:space:]]*repo_root:/ {
    match($0, /#.*/); c = (RSTART ? " " substr($0, RSTART) : "")
    sub(/^[[:space:]]*/, "&"); printf "  repo_root:         %s%s\n", rr, c; next
  }
  { print }
' "$CONF" > "$CONF.tmp" && mv "$CONF.tmp" "$CONF"
echo "install: set paths.repo_root = $REPO_ROOT"

# 3) Provision the EMPTY secrets dir (never clobber real secrets)
mkdir -p "$SECRETS_DIR/clients"
if [ ! -f "$SECRETS_DIR/env" ]; then
  cp "$CLONE_DIR/secrets.template/env.example" "$SECRETS_DIR/env"
  echo "install: seeded empty $SECRETS_DIR/env (fill real values per-machine; never committed)"
else
  echo "install: $SECRETS_DIR/env already present → left untouched"
fi
chmod 700 "$SECRETS_DIR" 2>/dev/null || true
chmod 600 "$SECRETS_DIR/env" 2>/dev/null || true

# 4) Stamp .mentat-version = engine VERSION (fresh install: no upgrade gap), commit if changed
VER="$(tr -d '[:space:]' < "$CLONE_DIR/VERSION")"
echo "$VER" > "$CLONE_DIR/.mentat-version"
if [ -n "$(git -C "$CLONE_DIR" status --porcelain -- .mentat-version mentat.config.yml)" ]; then
  git -C "$CLONE_DIR" add .mentat-version mentat.config.yml
  git -C "$CLONE_DIR" -c user.email=install@mentat -c user.name=mentat-install \
      commit -q -m "install: stamp .mentat-version=$VER + set repo_root" || true
  echo "install: committed version stamp + repo_root"
fi

# 5) Python venv for the engine's bin/ tools (the email layer) — idempotent
if [ -f "$CLONE_DIR/requirements.txt" ]; then
  if [ ! -x "$CLONE_DIR/.venv/bin/python" ]; then
    echo "install: creating Python venv at $CLONE_DIR/.venv"
    python3 -m venv "$CLONE_DIR/.venv"
  fi
  echo "install: installing Python deps (requirements.txt) into .venv"
  "$CLONE_DIR/.venv/bin/python" -m pip install --quiet --upgrade pip
  "$CLONE_DIR/.venv/bin/python" -m pip install --quiet -r "$CLONE_DIR/requirements.txt"
fi

# 6) Structural smoke check
bash "$CLONE_DIR/verify.sh" "$CLONE_DIR"
echo "install: DONE — Mentat $VER at $CLONE_DIR (repo_root=$REPO_ROOT, secrets=$SECRETS_DIR)"
