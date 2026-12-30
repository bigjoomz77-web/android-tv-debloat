# Android TV debloat — case study (Amlogic S905_5, Android 5.1.1)

Device: Amlogic S905_5, Android 5.1.1 (2017 firmware), 833 MB RAM, 4.8 GB data storage.
This is the record of what was done on one test TV. It is a guide, not a script.



## Why the TV is slow (measured 2026-12-30)

| Finding | Evidence |
|---|---|
| Very little RAM for Android | 833 MB total, ~57 MB free. Zram swap 500 MB is used. |
| Google Play Services runs 4 processes at once | gms.persistent 57 MB + gms 46 MB + gms.unstable 21 MB + gms.ui 17 MB = about 140 MB PSS, mostly location and sync services. |
| Home launcher (CVTE Metro) is the largest app | 67 MB PSS, `com.cvte.metro` (do not disable — it is the home screen). |
| Preloaded streaming apps run in the background | YouTube (phone version) 26 MB PSS stays running; Spotify keeps 8 MB of cache. |
| Old firmware | Android 5.1.1, build from 2017, uptime 17 days. The OS and apps are out of date. |
| Storage is OK, not the cause | /data is 3.3 GB used of 4.8 GB (1.5 GB free). |

CPU is mostly idle (load 0.27). The slowdown is memory pressure, not CPU.

## Group A — Safe to disable (junk that does nothing on your TV)

These are unused leftovers: live wallpapers, phone-only apps, and CVTE/EShare screen-share servers. Disabling them frees a little RAM and background wakeups.

| Package | What it is |
|---|---|
| com.android.galaxy4 | Live wallpaper |
| com.android.noisefield | Live wallpaper |
| com.android.phasebeam | Live wallpaper |
| com.android.wallpaper.livepicker | Live wallpaper picker |
| com.android.soundrecorder | Voice recorder (needs mic) |
| com.android.deskclock | Phone alarm/clock |
| com.android.browser | Old phone web browser |
| com.android.exchange | Phone Exchange email sync |
| com.android.smspush | Phone SMS push service |
| com.android.providers.telephony | Phone SMS/telephony database (no telephony on TV) |
| com.ecloud.eshare.server | EShare screen-share server (runs all the time, 7 MB) |
| com.ecloud.emedia | EDLNA media server (runs all the time) |
| com.screen.mirroring.tv.cast.remote | Screen-mirroring cast app |

Note: `com.android.camera2`, `com.android.galaxy4`, `com.android.musicvis`, `com.android.noisefield`, `com.android.providers.calendar`, `com.android.wallpaper`, `com.ecloud.eairplay` and `com.google.android.youtube.tv` are already disabled on the box. They will stay as they are. So from Group A, only 13 packages are still enabled.

## Group B — Optional (disable only if you do not use them)

| Package | What it is | If you disable it |
|---|---|---|
| com.spotify.music | Spotify | 8 MB cache can be cleared too |
| com.amazon.avod.thirdpartyclient | Amazon Prime Video | — |
| com.cbs.ca | CBS All Access | Service shut down in most regions |
| au.com.stan.and | Stan (Australian streaming) | — |
| com.google.android.apps.youtube.music | YouTube Music | — |
| com.google.android.youtube | YouTube (phone version, 26 MB, stays running) | Use YouTube TV instead, or keep it |
| com.droidlogic.PPPoE | PPPoE dialer | Only if you do NOT use a PPPoE internet login |
| com.android.bluetooth | Bluetooth stack | Only if you never use Bluetooth speakers/remotes |

## Group C — Advanced (biggest RAM gain, breaks Google)

| Package | Effect |
|---|---|
| com.google.android.gms | Google Play Services: frees ~140 MB RAM. Breaks Play Store, Google account, YouTube apps, Netflix login, Cast. |
| com.google.android.gsf and com.google.android.gsf.login | Google Services Framework: needed by Play Store. |
| com.android.vending | Play Store. |

Do Group C only if you use the TV for local media only (USB, DLNA, Kodi-style use) and do not need Play Store or YouTube.

## Never disable

`com.cvte.metro` (home screen), `com.android.systemui`, `com.android.settings`, `com.android.providers.settings`, `com.android.packageinstaller`, `com.droidlogic`, `com.android.inputmethod.latin`, `com.droidlogic.service.remotecontrol` (remote control), `com.android.launcher`.
The scripts block the protected ones automatically.

## Result after Group A (applied 2026-12-30, after reboot)

- 11 packages hidden. All show `hidden=true`; `status.sh` confirms them.
- EShare, EDLNA, screen-mirror and other hidden apps no longer run.
- MemAvailable went from ~285 MB (before) to ~408 MB after reboot. Zram swap is now empty (was 384 KB used, and the box was swapping under load).
- Home screen (CVTE Metro) is up and running normally.
- After reboot, YouTube Music (71 MB) and phone YouTube (32 MB) start by themselves. They are the biggest leftovers now. Group B covers them.
- To undo: `./restore-original.sh`.

## Result after Group B (confirmed and applied 2026-12-30, after reboot)

- Disabled 6 packages the user confirmed: YouTube Music, Spotify, Prime Video, CBS All Access, Stan, PPPoE dialer (`lists/group-b-confirmed.txt`).
- Kept on purpose: phone YouTube and Bluetooth.
- All 17 hidden packages show `hidden=true`; the 6 new ones no longer run.
- Phone YouTube still starts at boot and is now the largest leftover app (about 54 MB). Bluetooth runs a service at about 7 MB with no devices connected.
- Internet is still fine: the TV uses `eth0`, not PPPoE. No ppp interface was active before the change.
- MemAvailable about 382 MB at this check (about 408 MB after the Group A reboot; this number moves with time since boot). Zram swap stays empty.
- To undo Group B only, run `./enable-packages.sh --file lists/group-b-confirmed.txt`. To undo all, run `./restore-original.sh`.

## Shared storage cleanup (confirmed and applied 2026-12-30)

- Deleted 6 leftover folders of hidden apps (about 18.4 MB): `/sdcard/Android/data/com.spotify.music` (8.1 MB), `/sdcard/EShare` (9.8 MB, EShare update APK for EAirPlay), `/sdcard/Android/data/com.google.android.apps.youtube.music` (28 KB), and the 8 KB folders for `com.amazon.avod.thirdpartyclient`, `au.com.stan.and`, `com.android.browser`.
- Kept: `/sdcard/Android/data/com.google.android.youtube` (phone YouTube still on), `com.netflix.mediaclient` (Netflix still on), `com.google.android.gms`, `com.android.vending`, `/sdcard/backup` (2023 system backup), `/sdcard/backups` (system config), `/sdcard/media` (preinstalled notification sound), and the empty standard folders.
- Script: `./clean-storage.sh --file lists/cleanup-confirmed.txt`. It refuses any folder whose app is not hidden. The log is `backup/deleted-storage.txt`.
- Storage deletion cannot be undone by `restore-original.sh`. Re-enabling an app recreates its folder if needed.

## Phone YouTube and Bluetooth check (2026-12-30)

- Phone YouTube has no running background service. Its process was idle cache (`cached=true empty=true`, about 53 MB PSS). It starts at boot from its own boot receivers (notification restart, work reschedule) and from wake-up timers.
- TV clock is wrong (shows Jan 2015), so YouTube's timers carry old 2015 dates.
- Bluetooth adapter is off, no device is paired, `cvte.support.bluetooth=false`, and the Bluetooth process exits after boot. Nothing useful is using it. Left as is.
- User chose: force-stop phone YouTube once now (`am force-stop com.google.android.youtube`). Result: process gone, state `stopped=true`, still gone after 60 seconds. MemAvailable 362 MB -> 385 MB. Nothing was disabled; opening YouTube (or the next boot) starts it again.

## OTA update apps (applied 2026-12-30)

- `com.cvte.otaupdate` and `com.droidlogic.otaupgrade` were started at boot by their own BOOT_COMPLETED receivers (CVTE `StartBroadcastReceiver` -> `startService`; Droidlogic `LoaderReceiver` -> update service). Droidlogic also listens for `CONNECTIVITY_CHANGE`.
- Their update check ends because the only configured server, `10.28.11.53:8080` (factory LAN), is unreachable. Afterwards they sit as idle cached processes (no service, no alarms, no jobs, 0 CPU). Real memory: 3.7 MB + 2.3 MB PSS.
- User chose to hide both. Applied with `disable-packages.sh --file lists/ota-apps.txt`. After reboot: neither process starts, home screen and network OK, MemAvailable about 400 MB, zram swap empty.
- Undo: `./enable-packages.sh com.cvte.otaupdate com.droidlogic.otaupgrade`.

## Restore path test (2026-12-30)

- Ran `./restore-original.sh`: all 19 hidden packages were unhidden and enabled.
- Verified against the snapshot: `pm list packages -e` = 77 and `pm list packages -d` = 8, both identical to `backup/original-enabled.txt` and `backup/original-disabled.txt` (diff empty). All 19 show `hidden=false`. `backup/disabled-by-us.txt` was emptied by the restore.
- Re-applied `lists/group-a-safe.txt`, `lists/group-b-confirmed.txt`, `lists/ota-apps.txt` (19 packages), rebooted. `status.sh` shows all 19 hidden again; home screen and `eth0` route OK; MemAvailable about 407 MB; zram swap empty; OTA apps not running.
- Observed after the reboot: phone YouTube did not start (its earlier force-stop state persists across reboot). Bluetooth started as before.

## Clock fix (2026-12-30)

- TV showed Jan 2015. Time zone was correct (`Australia/Brisbane`, AEST +1000, `auto_time_zone=1`). Fault: `auto_time` was `0` (automatic time off), and the hardware clock starts at 2015-01-01 00:00 UTC at each power-up (no battery backup; kernel RTC file still reads 2015-01-01 even after sync). Network works; `pool.ntp.org` pinged fine.
- Applied with user OK: `settings put global auto_time 1`. Clock synced at once to Wed 30 Dec 2026 15:59 AEST, matching the PC.
- Rebooted to verify: `auto_time=1` persisted, and the clock was back to the correct time right after boot (16:00:42 vs PC 16:01:04, then 16:01:03 vs 16:01:04). 19 hidden packages, home screen and eth0 route still OK.
- Undo: `settings put global auto_time 0`.
- Note: after a full power cut the clock will show 2015 for a few seconds at boot until network sync runs.

## TV YouTube test (2026-12-30)

- `com.google.android.youtube.tv` is factory-disabled (`youtube.tv_1.2.7.apk`, v1.2.7, Aug 2017). `pm enable` is refused for the ADB shell, so it was enabled from the TV Settings app info screen with remote-key events (`input keyevent`), then launched.
- Result: app opens but shows a sad face and "This action isn't allowed". Logs: YouTube API `youtubei/v1/guide` returns 403, `device_204` returns 404, Google auth returns `BAD_AUTHENTICATION`. The old TV app does not work today.
- Disabled again from the same screen (confirmation dialog -> OK). State is back to `enabled=3`, hidden=false; it is in the original-disabled list again. The test created 112 KB of app cache; not cleared.
- Phone YouTube stays installed and enabled (currently force-stopped).

## Netflix and phone YouTube removal (2026-12-30)

- Netflix (`com.netflix.mediaclient`, system app v4.16.1): hidden with the debloat script (`pm hide`). Reversible with `./enable-packages.sh com.netflix.mediaclient`.
- Phone YouTube (`com.google.android.youtube`, 16.40.35, 105 MB APK in `/data/app`): uninstalled with `pm uninstall` (returned Success).
- **Mistake:** the planned APK backup to `backup/apps/` failed because Git Bash converted the device path (`/data/app/...` became `C:/...`). The uninstall ran anyway. No APK copy exists, and `restore-original.sh` cannot bring YouTube back. Reinstalling needs an APK or the Play Store.
- Shared storage: deleted `/sdcard/Android/data/com.netflix.mediaclient` and `/sdcard/Android/data/com.google.android.youtube` (logged in `backup/deleted-storage.txt`).
- After reboot: only `com.google.android.youtube.tv` (disabled) remains of YouTube; Netflix `hidden=true`; 20 hidden packages; home screen, clock, network OK; MemAvailable about 404 MB.
- List file: `lists/remove-netflix-youtube.txt`.

## What the scripts do

- `./snapshot.sh` — saves the original enabled/disabled package lists to `backup/`. Read-only.
- `./disable-packages.sh <pkg...>` or `--file list.txt` — asks for `YES`, then runs `pm hide --user 0` (Android 5.1 does not let the ADB shell use `pm disable-user`; `pm hide` is the same thing there). Nothing is deleted. Logs to `backup/disabled-by-us.txt`.
- `./enable-packages.sh <pkg...>` — turns packages back on with `pm unhide` + `pm enable`.
- `./restore-original.sh` — puts every package back to its state in `backup/` (asks for `YES`).
- `./status.sh` — shows what is disabled and what we changed.
- `./clean-storage.sh` — deletes leftover `/sdcard` folders of hidden apps (asks for `YES`).

See `README.md` for setup and usage.
