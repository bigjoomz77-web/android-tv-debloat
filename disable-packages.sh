#!/usr/bin/env bash
# Disable the packages you name, or the packages in a file (one per line).
# Usage:  ./disable-packages.sh com.example.a com.example.b
#         ./disable-packages.sh --file my-list.txt
# Each disabled package is written to backup/disabled-by-us.txt for restore.
# Nothing is deleted. On Android 5.1 this uses "pm hide", which "pm unhide" undoes.
set -u
. "$(dirname "$0")/config.sh"
tv_ready
mkdir -p "$BACKUP"
[ -f "$BACKUP/original-all.txt" ] || { echo "Run ./snapshot.sh first." >&2; exit 1; }

PKGS=""
if [ "${1:-}" = "--file" ]; then
  [ -f "${2:-}" ] || { echo "List file not found: ${2:-}" >&2; exit 1; }
  PKGS="$(tr -d '\r' < "$2" | sed 's/#.*//' | awk 'NF{print $1}')"
else
  PKGS="$*"
fi
[ -n "$PKGS" ] || { echo "Usage: $0 <package> [package ...]  |  $0 --file list.txt" >&2; exit 1; }

echo "Packages to disable:"
for p in $PKGS; do echo "  $p"; done
printf "Type YES to disable them now: "
read -r answer
[ "$answer" = "YES" ] || { echo "Cancelled. Nothing changed."; exit 0; }

fail=0
for p in $PKGS; do
  if is_protected "$p"; then
    echo "SKIP   $p  (protected core package)"
    fail=1
    continue
  fi
  if ! grep -qxF "$p" "$BACKUP/original-all.txt"; then
    echo "SKIP   $p  (not installed on the TV)"
    continue
  fi
  if grep -qxF "$p" "$BACKUP/original-disabled.txt"; then
    echo "OK     $p  (already disabled before)"
    continue
  fi
  out="$(tv shell "pm hide --user 0 '$p'" 2>&1 | tr -d '\r')"
  if echo "$out" | grep -qi "new hidden state: true"; then
    grep -qxF "$p" "$BACKUP/disabled-by-us.txt" || echo "$p" >> "$BACKUP/disabled-by-us.txt"
    echo "DISABLED $p"
  else
    out2="$(tv shell "pm disable-user --user 0 '$p'" 2>&1 | tr -d '\r')"
    if echo "$out2" | grep -qi "new state: disabled"; then
      grep -qxF "$p" "$BACKUP/disabled-by-us.txt" || echo "$p" >> "$BACKUP/disabled-by-us.txt"
      echo "DISABLED $p"
    else
      echo "FAILED $p  ($out)"
      fail=1
    fi
  fi
done
echo
echo "Done. Reboot the TV to apply cleanly:"
echo "  \"$ADB\" -s $DEVICE reboot"
echo "To undo: ./restore-original.sh disabled-by-us"
exit $fail
