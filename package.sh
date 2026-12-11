#!/bin/bash
# Build the pre-built plasmoid package that Plasma itself installs, so nobody
# has to clone this repository or run a dev script to try the widget.
#
#   ./package.sh            -> dist/neon-notes-<version>.plasmoid
#   ./package.sh /some/dir  -> /some/dir/neon-notes-<version>.plasmoid
#
# Install it with:
#   kpackagetool6 -t Plasma/Applet -i dist/neon-notes-<version>.plasmoid
# or in the desktop: right-click -> Add Widgets -> Add New Widget ->
# Install from Local File...
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$DIR/src"
OUT="${1:-$DIR/dist}"
PKG_ID="eu.elite-force.neon-notes"

[ -f "$SRC/metadata.json" ] || { echo "FATAL: no metadata.json in $SRC" >&2; exit 1; }

# the version lives in metadata.json, so a release bump is one edit
VER="$(sed -n 's/.*"Version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$SRC/metadata.json" | head -1)"
[ -n "$VER" ] || { echo "FATAL: no Version in $SRC/metadata.json" >&2; exit 1; }

PKG="$OUT/neon-notes-$VER.plasmoid"
mkdir -p "$OUT"
rm -f "$PKG"

# Plasma reads metadata.json from the root of the archive, so the package tree
# is staged flat: metadata.json + contents/, plus the files that make the
# downloaded artifact readable on its own. A .plasmoid has to be a zip: kpackagetool6
# rejects a tar.gz with "Could not find required file metadata", and it also
# rejects a tree wrapped in a directory named after the package id.
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -a "$SRC/metadata.json" "$SRC/contents" "$STAGE/"
cp "$DIR/README.md" "$DIR/LICENSE" "$STAGE/"

if command -v zip >/dev/null 2>&1; then
  ( cd "$STAGE" && zip -qr "$PKG" metadata.json contents README.md LICENSE )
else
  ( cd "$STAGE" && python3 -m zipfile -c "$PKG" metadata.json contents README.md LICENSE )
fi

printf 'package: %s (%s)\n' "$PKG" "$(du -h "$PKG" | cut -f1)"
printf 'entries: %s\n' "$(python3 -m zipfile -l "$PKG" | wc -l)"
printf 'ui files: %s\n' "$(python3 -c 'import sys,zipfile;print(sum(1 for n in zipfile.ZipFile(sys.argv[1]).namelist() if "/ui/" in n))' "$PKG")"
grep -m1 "\"Id\"" "$STAGE/metadata.json" | sed 's/^.*: *"/id: /;s/",*$//'
printf 'install: kpackagetool6 -t Plasma/Applet -i %s\n' "$PKG"
