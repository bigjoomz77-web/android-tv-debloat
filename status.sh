#!/usr/bin/env bash
# Show what is currently disabled on the TV and what these scripts changed.
set -u
. "$(dirname "$0")/config.sh"
tv_ready
echo "=== Disabled (pm list packages -d) ==="
tv shell pm list packages -d | tr -d '\r' | sed 's/^package://' | sort
echo
echo "=== Disabled by these scripts (pm hide) ==="
if [ -f "$BACKUP/disabled-by-us.txt" ]; then
  while IFS= read -r p; do
    [ -z "$p" ] && continue
    if tv shell "dumpsys package '$p'" 2>/dev/null | tr -d '\r' | grep -q "hidden=true"; then
      echo "  $p  [hidden]"
    else
      echo "  $p  [NOT hidden]"
    fi
  done < "$BACKUP/disabled-by-us.txt"
else
  echo "(no snapshot yet)"
fi
echo
echo "=== Enabled by these scripts ==="
if [ -f "$BACKUP/enabled-by-us.txt" ]; then cat "$BACKUP/enabled-by-us.txt"; else echo "(none)"; fi
