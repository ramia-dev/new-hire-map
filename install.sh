#!/usr/bin/env bash
# Installs the new-hire-map skill.
#   curl -fsSL https://raw.githubusercontent.com/ramia-dev/new-hire-map/main/install.sh | bash
# Options:
#   --project      install into ./.claude/skills (this repo only) instead of ~/.claude/skills
#   --dir PATH     install into PATH/new-hire-map (any agent's skills folder)
set -euo pipefail

REPO_URL="${NEW_HIRE_MAP_REPO:-https://github.com/ramia-dev/new-hire-map.git}"
TARGET="${HOME}/.claude/skills"

while [ $# -gt 0 ]; do
  case "$1" in
    --project) TARGET="$(pwd)/.claude/skills"; shift ;;
    --dir) TARGET="${2:?--dir needs a path}"; shift 2 ;;
    -h|--help) sed -n '2,7p' "$0" 2>/dev/null || true; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 1 ;;
  esac
done

command -v git >/dev/null 2>&1 || { echo "git is required" >&2; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
git clone --quiet --depth 1 "$REPO_URL" "$TMP/src"

mkdir -p "$TARGET"
rm -rf "$TARGET/new-hire-map"
cp -R "$TMP/src/skills/new-hire-map" "$TARGET/new-hire-map"
chmod +x "$TARGET/new-hire-map/scripts/vitals.sh"

echo "✓ new-hire-map installed to $TARGET/new-hire-map"
echo "  Open any repo in your agent and ask: \"onboard me to this repo\""
