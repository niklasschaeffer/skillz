---
name: nas-resource-saturation-diagnosis
description: "Diagnose what is saturating an Unraid NAS — load, iowait, disk contention, Sonarr/Radarr *arr activity, parity-check state"
---

# NAS Resource Saturation Diagnosis

For the Unraid NAS — ask the user for the SSH host and key path if not known.

## Quick triage (one SSH session)
```
ssh -i <ssh-key-path> <user>@<nas-host> '
  uptime;                                       # load avg (2-CPU box → load>2 = saturated)
  top -bn1 | head -25;                          # top procs, %iowait, D-state procs
  iostat -xz sdc sdd sde 1 2 | tail -8;         # per-disk r/s w/s await %util
  ps -eo pid,stat,wchan:24,comm | awk "\$2 ~ /D/ {print}";   # who is blocked on IO
  ps -eo pid,ppid,stat,comm | awk "\$3 ~ /Z/ {print}" | head; # zombies (cosmetic unless parent dead)
'
```
High **iowait** + many **D-state** procs = IO-bound, not CPU-bound. Spinning disks + 2 cores saturate fast.

## Disk contention culprits (in order of likelihood here)
1. **Unraid parity check / rebuild** — `/usr/local/sbin/mdcmd status` → `mdResyncAction` (`check P`/`reconstruct`/`rebuild`), `mdResync` (1=running), `mdResyncPos`/`mdResyncSize` (progress). `sbSyncExit=-4` = cancelled/paused. `mdNumDisabled`/`mdNumInvalid` → degraded array.
2. **\*arr apps doing bulk refresh/search** — `docker stats --no-stream` shows modest CPU but heavy BlockIO. Confirm via API (Sonarr example below).
3. **Jellyfin ffmpeg** transcode (often D-state on shfs).
4. **shfs / mdunraidd** themselves (Unraid user-share filesystem).

## Sonarr/Radarr activity (the usual suspect)
Get API key: `docker exec <sonarr-container> sh -c "grep -oP '(?<=<ApiKey>)[^<]+' /config/config.xml"`
Use the extracted key for the API calls below.

```
SKEY=...; curl -s "http://localhost:8989/api/v3/command?apikey=$SKEY" \
 | jq -r '.[] | "\(.name) | status=\(.status) | trigger=\(.trigger // "?") | msg=\(.message // "")"'
```
- `status=started` + `trigger=manual` + message like `"Processing release 106/1004"` = a long bulk SeasonSearch. Safe to **cancel** via `DELETE /api/v3/command/{id}` if user approves.
- `RefreshSeries` `trigger=scheduled` = full-library refresh; let it finish (it's the scheduled housekeeping).
- `RssSync`, `ImportListSync`, `MessagingCleanup` queued = backlogged behind the running task.
- `/api/v3/queue` = download import queue size; `/api/v3/scheduled` = cron task next-run times.

Parse with `jq` — **python3 is not installed** on the NAS host.

## Zombie processes
`wget <defunct>` under `next-server` (Unraid web UI) and `curl <defunct>` under `vaultwarden` are known harmless leaks — parents (`Ssl` state) aren't reaping. They cost only a task struct; ignore unless the parent is also dead.

## Decision rule
- IO-bound + parity-check running → that's the root cause; \*arr activity just stacks on top.
- \*arr bulk manual command running → ask user before cancelling (it may be intentional).
- Never restart the Docker daemon to "fix" load — it kills 27+ containers and doesn't touch the parity-check.
