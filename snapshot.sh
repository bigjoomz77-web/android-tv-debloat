#!/usr/bin/env bash
# Save the TV's current package state so it can be restored exactly.
# Safe to run at any time. It only reads from the TV.
set -u
. "$(dirname "$0")/config.sh"
tv_ready
mkdir -p "$BACKUP"

tv shell pm list packages -e | tr -d '\r' | sed 's/^package://' | sort > "$BACKUP/original-enabled.txt"
tv shell pm list packages -d | tr -d '\r' | sed 's/^package://' | sort > "$BACKUP/original-disabled.txt"
tv shell pm list packages     | tr -d '\r' | sed 's/^package://' | sort > "$BACKUP/original-all.txt"
# Start an empty list of changes made by these scripts, unless one already exists.
[ -f "$BACKUP/disabled-by-us.txt" ] || : > "$BACKUP/disabled-by-us.txt"
[ -f "$BACKUP/enabled-by-us.txt" ]  || : > "$BACKUP/enabled-by-us.txt"

echo "Saved:"
echo "  $BACKUP/original-enabled.txt  ($(wc -l < "$BACKUP/original-enabled.txt" | tr -d ' ') packages)"
echo "  $BACKUP/original-disabled.txt ($(wc -l < "$BACKUP/original-disabled.txt" | tr -d ' ') packages)"
echo "  $BACKUP/original-all.txt      ($(wc -l < "$BACKUP/original-all.txt" | tr -d ' ') packages)"
