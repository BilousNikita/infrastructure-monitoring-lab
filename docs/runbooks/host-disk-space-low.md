# HostDiskSpaceLow

**Severity:** warning · **Rule:** less than 15% free on a writable filesystem for 5 minutes

## What it means
A disk is filling up. Read-only filesystems and Docker Desktop host file shares
(virtiofs, fakeowner) are excluded, because they are not disks of the monitored machine.

## Impact
At 100% applications cannot write: logs stop, databases fail, containers do not start.

## First checks
```bash
df -h                                     # which filesystem, how full?
du -xh --max-depth=1 / | sort -h | tail   # what takes the space? (Linux server)
docker system df                          # space used by images, containers, volumes
```

## Likely causes
- Logs growing without rotation
- Old Docker images and stopped containers
- Backups or temporary files that are never deleted

## Fix
```bash
docker image prune                        # removes unused images (asks first)
```
Set up log rotation, delete old backups, or grow the disk.
Never delete files you do not understand.

## Verify
Free space is above 15% in `df -h`, a `RESOLVED HostDiskSpaceLow` notification arrives.

## Practise
No simulation yet: filling a real disk on purpose is risky.
This alert fired as a false positive on Windows (WSL2 read-only mount) and on macOS
(virtiofs shares) — see the pull requests for how the rule was fixed.
