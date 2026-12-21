# HostLowMemory

**Severity:** critical · **Rule:** less than 10% of memory available for 5 minutes

## What it means
The machine is close to running out of memory.
`MemAvailable` already counts cache that Linux can free, so this is real pressure.

## Impact
When memory runs out, the Linux OOM killer stops processes, often the largest service.
Before that, the system can slow down heavily.

## First checks
```bash
docker stats --no-stream                  # memory per container
free -m                                   # on a normal Linux server
dmesg | grep -i "out of memory"           # has the OOM killer already acted?
```

## Likely causes
- A memory leak: one service grows slowly until it uses everything
- Too many services for the machine size
- A traffic spike or a large job

## Fix
- Restart the leaking service to buy time, then find the leak
- Set memory limits so one container cannot take all memory
- Add memory if the load is expected

## Verify
Available memory stays above 10% on the dashboard, a `RESOLVED HostLowMemory` notification arrives.

## Practise
No simulation yet: filling memory on purpose can freeze a laptop.
