#!/usr/bin/env bash
# Install or update pstack (Claude Code build from cursor/plugins) into an Orca bot home.
# Run from the bot home, or set BOT_HOME. Exit codes: 0 installed, 1 not a bot home, 2 conflict (nothing changed), 3 files missing after install.
set -euo pipefail
BOT_HOME="${BOT_HOME:-$(pwd)}"
test -f "$BOT_HOME/SOUL.md" || { echo "STOP: $BOT_HOME has no SOUL.md; run from the bot home"; exit 1; }

TMP="$(mktemp -d)"
git clone --quiet --depth 1 --filter=blob:none --sparse https://github.com/cursor/plugins.git "$TMP/plugins"
git -C "$TMP/plugins" sparse-checkout set harness/pstack/claude-code
SRC="$TMP/plugins/harness/pstack/claude-code"
COMMIT="$(git -C "$TMP/plugins" rev-parse HEAD)"
VERSION="$(sed -nE 's/^[[:space:]]*"version":[[:space:]]*"([^"]+)".*/\1/p' "$SRC/plugin.json" | head -n 1)"
NEW_SKILLS="$(ls "$SRC/skills")"
OLD_SKILLS=""
if [ -f "$BOT_HOME/pstack/source.yaml" ]; then
  OLD_SKILLS="$(sed -nE 's/^  - (.+)$/\1/p' "$BOT_HOME/pstack/source.yaml")"
fi

CONFLICTS=""
for s in $NEW_SKILLS; do
  if [ -e "$BOT_HOME/skills/$s" ] && ! printf '%s\n' "$OLD_SKILLS" | grep -qx "$s"; then
    CONFLICTS="$CONFLICTS skills/$s"
  fi
done
if [ -z "$OLD_SKILLS" ]; then
  for d in docs agents; do
    [ -e "$BOT_HOME/$d" ] && CONFLICTS="$CONFLICTS $d"
  done
fi
if [ -n "$CONFLICTS" ]; then
  echo "CONFLICT:$CONFLICTS"
  rm -rf "$TMP"
  exit 2
fi

for s in $OLD_SKILLS; do rm -rf "$BOT_HOME/skills/$s"; done
mkdir -p "$BOT_HOME/skills" "$BOT_HOME/pstack"
cp -R "$SRC/skills/." "$BOT_HOME/skills/"
rm -rf "$BOT_HOME/docs" "$BOT_HOME/agents"
cp -R "$SRC/docs" "$SRC/agents" "$BOT_HOME/"
cp "$SRC/LICENSE" "$SRC/README.md" "$SRC/plugin.json" "$BOT_HOME/pstack/"

{
  echo "source: https://github.com/cursor/plugins/tree/main/harness/pstack/claude-code"
  echo "pstack_version: \"$VERSION\""
  echo "pstack_commit: $COMMIT"
  echo "installed_at: $(date +%F)"
  echo "skills:"
  for s in $NEW_SKILLS; do echo "  - $s"; done
} > "$BOT_HOME/pstack/source.yaml"
rm -rf "$TMP"

for f in skills/poteto-mode/SKILL.md skills/poteto-mode/worker.md skills/setup-pstack/SKILL.md docs/harness/claude-code.md agents/poteto-agent.md pstack/source.yaml; do
  test -f "$BOT_HOME/$f" || { echo "MISSING: $f"; exit 3; }
done
echo "OK pstack $VERSION ($COMMIT), $(printf '%s\n' $NEW_SKILLS | wc -l | tr -d ' ') skills"
