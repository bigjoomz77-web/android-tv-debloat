#!/usr/bin/env bash
# Delete leftover folders on the TV's shared storage (/sdcard) for hidden apps.
# Usage:  ./clean-storage.sh --file lists/cleanup-confirmed.txt
# Safety: only paths under /sdcard/Android/data/<package> or /sdcard/EShare
# are allowed, and the owning app must be hidden (pm hide) on the TV.
# Every deleted path is logged to backup/deleted-storage.txt.
set -u
. "$(dirname "$0")/config.sh"
tv_ready
mkdir -p "$BACKUP"

if [ "${1:-}" != "--file" ] || [ ! -f "${2:-}" ]; then
  echo "Usage: $0 --file <list.txt>   (one /sdcard path per line, # for comments)" >&2
  exit 1
fi

PATHS="$(tr -d '\r' < "$2" | sed 's/#.*//' | awk 'NF{print $1}')"
[ -n "$PATHS" ] || { echo "List file has no paths." >&2; exit 1; }

is_hidden() {
  tv shell "dumpsys package '$1'" 2>/dev/null | tr -d '\r' | grep -q "hidden=true"
}

valid=""
echo "Folders to delete:"
while IFS= read -r path; do
  [ -z "$path" ] && continue
  case "$path" in
    /sdcard/Android/data/*)
      pkg="${path#/sdcard/Android/data/}"
      pkg="${pkg%%/*}"
      if ! is_hidden "$pkg"; then
        echo "  SKIP  $path  (app $pkg is not hidden; refusing to delete)"
        continue
      fi
      ;;
    /sdcard/EShare)
      if ! is_hidden "com.ecloud.eshare.server"; then
        echo "  SKIP  $path  (EShare server is not hidden; refusing to delete)"
        continue
      fi
      ;;
    *)
      echo "  SKIP  $path  (not an allowed leftover path)"
      continue
      ;;
  esac
  if ! tv shell "[ -e '$path' ] && echo yes" 2>/dev/null | tr -d '\r' | grep -q yes; then
    echo "  SKIP  $path  (does not exist)"
    continue
  fi
  size="$(tv shell "du -sk '$path' 2>/dev/null" | tr -d '\r' | awk '{print $1}')"
  echo "  $path  (${size:-?} KB)"
  valid="$valid$path"$'\n'
done <<< "$PATHS"

[ -n "${valid//$'\n'/}" ] || { echo "Nothing valid to delete."; exit 0; }

printf "Type YES to delete these folders from the TV: "
read -r answer
[ "$answer" = "YES" ] || { echo "Cancelled. Nothing deleted."; exit 0; }

rc=0
while IFS= read -r path; do
  [ -z "$path" ] && continue
  if tv shell "rm -rf '$path'" 2>&1 | tr -d '\r' | grep -qi "denied\|error"; then
    echo "FAILED  $path"
    rc=1
  elif tv shell "[ -e '$path' ] && echo yes" 2>/dev/null | tr -d '\r' | grep -q yes; then
    echo "FAILED  $path  (still exists)"
    rc=1
  else
    echo "DELETED $path"
    echo "$(date '+%Y-%m-%d %H:%M:%S') $path" >> "$BACKUP/deleted-storage.txt"
  fi
done <<< "$valid"
echo
echo "Done. Deleted paths are listed in backup/deleted-storage.txt"
echo "(Deleting storage cannot be undone by restore-original.sh.)"
exit $rc
