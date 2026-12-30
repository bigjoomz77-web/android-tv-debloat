#!/usr/bin/env bash
# Re-enable packages that were disabled, or the packages in a file.
# Usage:  ./enable-packages.sh com.example.a ...
#         ./enable-packages.sh --file list.txt
set -u
. "$(dirname "$0")/config.sh"
tv_ready
mkdir -p "$BACKUP"

PKGS=""
if [ "${1:-}" = "--file" ]; then
  [ -f "${2:-}" ] || { echo "List file not found: ${2:-}" >&2; exit 1; }
  PKGS="$(tr -d '\r' < "$2" | sed 's/#.*//' | awk 'NF{print $1}')"
else
  PKGS="$*"
fi
[ -n "$PKGS" ] || { echo "Usage: $0 <package> [package ...]  |  $0 --file list.txt" >&2; exit 1; }

fail=0
for p in $PKGS; do
  out="$(tv shell "pm unhide --user 0 '$p'" 2>&1 | tr -d '\r')"
  out2="$(tv shell "pm enable '$p'" 2>&1 | tr -d '\r')"
  if echo "$out" | grep -qi "new hidden state: false" || echo "$out2" | grep -qi "new state: enabled"; then
    echo "ENABLED  $p"
  else
    echo "FAILED   $p  ($out2)"
    fail=1
  fi
  if [ -f "$BACKUP/disabled-by-us.txt" ]; then
    grep -vxF "$p" "$BACKUP/disabled-by-us.txt" > "$BACKUP/.tmp" && mv "$BACKUP/.tmp" "$BACKUP/disabled-by-us.txt"
  fi
done
echo "Done. Reboot the TV to apply cleanly."
exit $fail
