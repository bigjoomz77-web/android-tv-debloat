# Android TV debloat scripts

Safe, reversible debloat scripts for old Android TVs and TV boxes, controlled over ADB.

- Every change asks for `YES` before it runs.
- Nothing is uninstalled. Apps are hidden with `pm hide --user 0`, which `pm unhide` undoes.
- A snapshot of the original package state is saved first, so `restore-original.sh` can put everything back.

Tested on an Amlogic S905_5 TV box (CVTE firmware, Android 5.1.1, 833 MB RAM, 4.8 GB data).

The scripts were only tested on this Amlogic S905_5 Android 5.1.1 box. Other TVs may need different package names or commands.
Android 5.1 does not allow the ADB shell to run `pm disable-user` (`SecurityException`), so the scripts use `pm hide` instead.
`docs/case-study.md` has the full story and measurements.

## Requirements

- Bash (Linux, macOS, or Git Bash on Windows)
- Android platform-tools (`adb`) in your `PATH`, or set `ADB` to its path
- USB debugging on, and ADB over network on the TV (port 5555 usually):
  `adb connect TV_IP:5555`
- The TV on the same network as your computer

## Setup

```bash
git clone https://github.com/bigjoomz77-web/android-tv-debloat.git
cd android-tv-debloat
```

Set the TV address once in `config.sh`, or pass it for each run:

```bash
DEVICE=192.168.1.50:5555 ./snapshot.sh
# or: edit DEVICE= in config.sh
# if adb is not in PATH: ADB=/path/to/adb
```

## Use

```bash
./snapshot.sh                    # 1. Save the original state (read-only). Do this first.
./status.sh                      # 2. Look at what is on the TV.
./disable-packages.sh --file lists/group-a-safe.txt   # 3. Hide the junk apps. Type YES.
# reboot the TV: adb -s TV_IP:5555 reboot
./status.sh                      # 4. Check the result
```

Pick only the apps you do not use. Read the package names first (`./status.sh`, or `adb shell pm list packages`).

### Undo

```bash
./enable-packages.sh --file lists/group-a-safe.txt   # turn a list back on
./enable-packages.sh com.example.pkg                 # turn one app back on
./restore-original.sh                                # put every package back to the snapshot state
./restore-original.sh disabled-by-us                 # undo only what disable-packages.sh hid
```

Reboot after an undo. Tested: after `restore-original.sh`, the enabled and disabled package lists match the snapshot exactly.

### Shared storage cleanup (optional)

```bash
./clean-storage.sh --file lists/cleanup-confirmed.txt
```

Deletes leftover folders under `/sdcard/Android/data/<package>` or `/sdcard/EShare` **only** when the owner app is hidden. Every path is logged to `backup/deleted-storage.txt`. Storage deletion cannot be undone by the restore script.

## Files

| File | Purpose |
|---|---|
| `config.sh` | ADB path, TV address, protected package list |
| `snapshot.sh` | Saves `backup/original-enabled.txt`, `original-disabled.txt`, `original-all.txt` |
| `disable-packages.sh` | Hides packages with `pm hide --user 0`; logs to `backup/disabled-by-us.txt` |
| `enable-packages.sh` | Unhides with `pm unhide` + `pm enable` |
| `restore-original.sh` | Restores the snapshot state |
| `status.sh` | Shows disabled, hidden-by-us and enabled-by-us packages |
| `clean-storage.sh` | Deletes leftover `/sdcard` folders of hidden apps |
| `lists/` | Example package lists by risk group |
| `backup/` | Created on first run. Not in git. |

## Example lists

| List | What it hides | Risk |
|---|---|---|
| `group-a-safe.txt` | Live wallpapers, phone-only leftovers, screen-share servers | Low |
| `group-b-optional.txt` | Streaming apps and Bluetooth | Only if you do not use them |
| `group-b-confirmed.txt` | Streaming apps + PPPoE dialer, as applied on the test TV | Only if you do not use them |
| `ota-apps.txt` | CVTE / Droidlogic OTA update apps (unreachable factory server) | Only if you cannot update anyway |
| `group-c-advanced.txt` | Google Play Services, Google Services Framework, Play Store | High: frees ~140 MB RAM, breaks Play Store and Google apps |
| `cleanup-confirmed.txt` | `/sdcard` leftovers for the hidden apps above | Deletes data |

`group-b-confirmed.txt` and `cleanup-confirmed.txt` match what was applied on the test TV. Remove lines for apps you want to keep.

## Safety rules the scripts follow

- Protected core packages (home screen `com.cvte.metro`, System UI, Settings, package installer, remote-control service, keyboard, etc.) are refused in `config.sh`.
- `disable-packages.sh` skips packages that are not installed and packages that were already disabled before the snapshot.
- `clean-storage.sh` refuses any folder whose app is not hidden.
- Every destructive action needs `YES`.

## Notes and limits

- **Apps in `/system/app` cannot be truly removed** without root. Hide them. To "remove" a built-in app, hiding is the real option.
- **Preloaded apps in `/data/app` can be uninstalled** with `adb shell pm uninstall <package>` (the shell is allowed to do this on many old builds, but not to enable/disable system apps).
  **Back up the APK first**: `adb pull /data/app/<pkg>-1/base.apk`. On Git Bash for Windows, prefix the command with `MSYS2_ARG_CONV_EXCL='*'` so the `/data/...` path is not changed.
  After uninstall, `restore-original.sh` cannot bring the app back. On the test TV the APK backup failed and the app was uninstalled anyway — see `docs/case-study.md`.
- **Disabled or hidden packages do not show in `pm list packages -d`.** Check with `dumpsys package <pkg> | grep hidden=true`; `status.sh` does this for you.
- **A broken preinstalled app may be disabled, not hidden.** The TV's own Settings > Apps screen can turn those on and off when ADB is refused (`SecurityException` for `pm enable`).
- **Running apps:** `am force-stop <pkg>` stops an app until it is opened or the device reboots. It does not disable it.
- **Clock:** if the TV clock is wrong after a power cut (common when there is no RTC battery), enable automatic time:
  `adb shell settings put global auto_time 1`

## License

MIT. See `LICENSE`.
