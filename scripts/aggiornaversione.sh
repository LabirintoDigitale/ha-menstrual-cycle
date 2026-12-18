#!/usr/bin/env bash
# Release di ha-menstrual-cycle, lanciata a mano invece del workflow GitHub.
# Versione da custom_components/menstrual_cycle/manifest.json. Note: la sezione del CHANGELOG.
set -euo pipefail
cd "$(dirname "$0")/.."
DRY_RUN="${DRY_RUN:-0}"
if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "Ci sono modifiche non committate: committa o annulla prima della release." >&2
  exit 1
fi
git checkout -q main
git pull -q --ff-only origin main
git fetch -q --tags origin
VERSION=$(grep -oP "\"version\"\s*:\s*\"\K[^\"]+" custom_components/menstrual_cycle/manifest.json | head -1)
if gh release view "v$VERSION" >/dev/null 2>&1; then
  echo "v$VERSION ha già la sua release"
  exit 0
fi
NOTES=$(mktemp)
awk -v v="$VERSION" '
  /^## \[/ { found = index($0, "## [" v "]") == 1; next }
  found
' CHANGELOG.md | sed -e '/./,$!d' > "$NOTES"
if [ ! -s "$NOTES" ]; then
  echo "Nessuna sezione in CHANGELOG.md per $VERSION: uso l'ultimo messaggio di commit"
  git log -1 --format=%B | grep -v -e '^Co-Authored-By:' -e '^Claude-Session:' > "$NOTES"
fi
printf '\nAfter updating, restart Home Assistant.\n' >> "$NOTES"
echo "Creo la release v$VERSION"
if [ "$DRY_RUN" = 1 ]; then echo "[dry-run] gh release create v$VERSION --latest"; cat "$NOTES"; exit 0; fi
gh release create "v$VERSION" --target "$(git rev-parse HEAD)" --title "v$VERSION" --notes-file "$NOTES" --latest
echo "Release v$VERSION pubblicata."
