#!/bin/bash
# Install the org.niker.neonnotes plasmoid from this project onto niker's Plasma session.
# Usage: ./install.sh [--no-backup] [--no-restart] [--src <dir>] [--dry-run]
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$DIR/src"
USER_NAME="niker"
UID_NUM=1000
PKG="org.niker.neonnotes"
TARGET_DIR="/home/$USER_NAME/.local/share/plasma/plasmoids"
TARGET="$TARGET_DIR/$PKG"
BACKUP_DIR="$DIR/backup"

DO_BACKUP=1; DO_RESTART=1; DRY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --no-backup) DO_BACKUP=0 ;;
    --no-restart) DO_RESTART=0 ;;
    --dry-run) DRY=1 ;;
    --src) shift; SRC="$1" ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

[ -f "$SRC/metadata.json" ] || { echo "FATAL: no metadata.json in $SRC" >&2; exit 1; }
command -v sudo >/dev/null || { echo "FATAL: sudo missing" >&2; exit 1; }

# Make the source tree world-readable so the niker user can copy it.
chmod -R a+rX "$SRC"

if [ "$DO_BACKUP" = 1 ] && [ -d "$TARGET" ]; then
  TS="$(date +%Y%m%d-%H%M%S)"
  sudo -n tar --owner="$USER_NAME" --group="$USER_NAME" -C "$TARGET_DIR" \
       -czf "$BACKUP_DIR/live-$PKG-$TS.tar.gz" "$PKG"
  echo "backup: $BACKUP_DIR/live-$PKG-$TS.tar.gz"
fi

if [ "$DRY" = 1 ]; then
  echo "dry run: would replace $TARGET with $SRC"
  exit 0
fi

# Replace the package directory contents, keeping native niker ownership.
# rename(2) cannot swap in a directory over a non-empty one, so the live copy is
# parked in .old first and only then deleted -> the swap itself is atomic.
sudo -n install -d -o "$USER_NAME" -g "$USER_NAME" -m 755 "$TARGET_DIR"
sudo -n -u "$USER_NAME" rm -rf "$TARGET.new" "$TARGET.old"
# The package tree is $SRC itself (cp -a of an existing directory into another
# existing one would nest it), and the source directory is the git checkout, so a
# plain copy dropped a whole .git/ into the installed plasmoid. rsync copies the
# contents and leaves the version control bookkeeping out. It has to run as the
# package owner: rsync started as root with --chown demotes itself to that user
# before creating anything, and every mkdir then failed with "Permission denied".
if command -v rsync >/dev/null 2>&1; then
  sudo -n install -d -o "$USER_NAME" -g "$USER_NAME" -m 755 "$TARGET.new"
  sudo -n -u "$USER_NAME" rsync -a --exclude .git --exclude .gitignore \
    "$SRC/" "$TARGET.new/" || { echo "FATAL: copy failed" >&2; exit 1; }
else
  sudo -n -u "$USER_NAME" cp -a "$SRC" "$TARGET.new"
fi
if [ -d "$TARGET" ]; then
  sudo -n -u "$USER_NAME" mv "$TARGET" "$TARGET.old" || {
    echo "FATAL: could not park $TARGET" >&2; exit 1; }
fi
if ! sudo -n -u "$USER_NAME" mv "$TARGET.new" "$TARGET"; then
  echo "FATAL: swap failed, restoring previous copy" >&2
  [ -d "$TARGET.old" ] && sudo -n -u "$USER_NAME" mv "$TARGET.old" "$TARGET"
  exit 1
fi
sudo -n -u "$USER_NAME" rm -rf "$TARGET.old"
sudo -n chown -R "$USER_NAME":"$(id -gn "$USER_NAME")" "$TARGET"
sudo -n find "$TARGET" -type d -exec chmod 755 {} +
sudo -n find "$TARGET" -type f -exec chmod 644 {} +

echo "installed: $TARGET"
grep -m1 '"Version"' "$TARGET/metadata.json" || true

if [ "$DO_RESTART" = 1 ]; then
  echo "restarting plasma-plasmashell.service as $USER_NAME (desktop flashes for a few seconds)"
  sudo -n -u "$USER_NAME" env XDG_RUNTIME_DIR="/run/user/$UID_NUM" \
    DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$UID_NUM/bus" \
    systemctl --user restart plasma-plasmashell.service
fi
