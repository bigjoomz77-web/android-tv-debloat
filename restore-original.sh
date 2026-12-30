#!/usr/bin/env bash
# Put the TV's package state back to how it was when snapshot.sh ran.
# Safe to run more than once.
#
# Usage:
#   ./restore-original.sh              # undo every change (enable what we disabled, re-disable what was disabled in the snapshot)
#   ./restore-original.sh disabled-by-us  # only undo what disable-packages.sh did
#   ./restore-original.sh enabled-by-us   # only re-apply the snapshot's originally-disabled list
set -u
. "$(dirname "$0")/config.sh"
tv_ready

MODE="${1:-all}"
for f in original-enabled.txt original-disabled.txt; do
  [ -f "$BACKUP/$f" ] || { echo "Missing $BACKUP/$f. Run ./snapshot.sh first." >&2; exit 1; }
done

enable_list=""
disable_list=""

if [ "$MODE" = "all" ] || [ "$MODE" = "disabled-by-us" ]; then
  if [ -f "$BACKUP/disabled-by-us.txt" ]; then
    enable_list="$(sed '/^$/d' "$BACKUP/disabled-by-us.txt")"
  fi
fi
if [ "$MODE" = "all" ] || [ "$MODE" = "enabled-by-us" ]; then
  # Packages that were disabled in the snapshot and are currently enabled.
  on_now="$(comm -23 "$BACKUP/original-enabled.txt" <(tv shell pm list packages -d | tr -d '\r' | sed 's/^package://' | sort))"
  disable_list="$(comm -12 <(printf '%s\n' "$on_now" | sort) "$BACKUP/original-disabled.txt" | sed '/^$/d')"
fi

if [ -z "$enable_list" ] && [ -z "$disable_list" ]; then
  echo "Already matches the original state. Nothing to do."
  exit 0
fi

printf "Type YES to restore the original package state: "
read -r answer
[ "$answer" = "YES" ] || { echo "Cancelled. Nothing changed."; exit 0; }

rc=0
if [ -n "$enable_list" ]; then
  echo "Re-enabling package(s) that these scripts disabled:"
  while IFS= read -r p; do
    [ -z "$p" ] && continue
    out_hide="$(tv shell "pm unhide --user 0 '$p'" 2>&1 | tr -d '\r')"
    out_en="$(tv shell "pm enable '$p'" 2>&1 | tr -d '\r')"
    if echo "$out_hide" | grep -qi "new hidden state: false" || echo "$out_en" | grep -qi "new state: enabled"; then
      echo "  ENABLED  $p"
    else
      echo "  FAILED   $p  ($out_en)"
      rc=1
    fi
  done <<< "$enable_list"
fi
if [ -n "$disable_list" ]; then
  echo "Putting back package(s) that were disabled in the snapshot:"
  while IFS= read -r p; do
    [ -z "$p" ] && continue
    if tv shell "pm hide --user 0 '$p'" 2>&1 | tr -d '\r' | grep -qi "new hidden state: true"; then
      echo "  DISABLED $p"
    else
      echo "  FAILED   $p"
      rc=1
    fi
  done <<< "$disable_list"
fi
[ "$MODE" = "all" ] || [ "$MODE" = "disabled-by-us" ] && : > "$BACKUP/disabled-by-us.txt"
: > "$BACKUP/enabled-by-us.txt"
echo
echo "Done. Reboot the TV to apply cleanly:"
echo "  \"$ADB\" -s $DEVICE reboot"
exit $rc
