#!/usr/bin/env bash
# Shared settings for the Android TV debloat scripts.
# Edit ADB and DEVICE below, or set them in the environment for one run:
#   DEVICE=192.168.1.50:5555 ./snapshot.sh
#   ADB=/path/to/adb DEVICE=192.168.1.50:5555 ./snapshot.sh

# ADB program. "adb" works when platform-tools is in your PATH.
ADB="${ADB:-adb}"

# TV address and ADB port. Find it in Settings > About > Status (IP address).
# ⚠ If you enabled adb over USB on a TV box, the port is often 5555.
DEVICE="${DEVICE:-}"

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HERE/backup"

# Run one adb shell command on the TV.
tv() {
  "$ADB" -s "$DEVICE" "$@" </dev/null
}

# Connect if needed and stop with a clear message when the TV is not reachable.
tv_ready() {
  if [ -z "$DEVICE" ]; then
    echo "ERROR: TV address is not set." >&2
    echo "Set it for one run:  DEVICE=192.168.1.50:5555 $0 ..." >&2
    echo "Or edit DEVICE in config.sh." >&2
    exit 1
  fi
  if ! "$ADB" -s "$DEVICE" get-state >/dev/null 2>&1; then
    "$ADB" connect "$DEVICE" >/dev/null 2>&1
  fi
  if [ "$("$ADB" -s "$DEVICE" get-state 2>/dev/null)" != "device" ]; then
    echo "ERROR: TV is not connected at $DEVICE." >&2
    echo "Check Wi-Fi, USB debugging, and that ADB is enabled on the TV." >&2
    exit 1
  fi
}

# Packages that must never be disabled (core system + home screen + remote).
PROTECTED="android com.android.systemui com.android.settings com.android.providers.settings com.cvte.metro com.android.launcher com.android.packageinstaller com.android.keychain com.android.shell com.droidlogic com.droidlogic.appinstall com.android.inputmethod.latin com.droidlogic.service.remotecontrol"

is_protected() {
  local q
  for q in $PROTECTED; do
    [ "$1" = "$q" ] && return 0
  done
  return 1
}
