# HostHighCpu

**Severity:** warning · **Rule:** CPU usage above 85% for 5 minutes

## What it means
The machine has been busy for 5 minutes in a row. The 5 minutes filter out
short spikes such as a Docker build.

## Impact
Everything on the host gets slower. If it continues, services start timing out.

## First checks
```bash
docker stats --no-stream                  # which container uses the CPU?
top                                       # on a normal Linux server: which process?
```
Open the **Host overview** dashboard in Grafana: when did it start, is it growing?

## Likely causes
- A runaway process or an endless loop
- More traffic than usual
- A heavy job (backup, build, batch import) running at the wrong time

## Fix
- Runaway container: `docker stop <name>` or `docker compose restart <service>`
- Expected load: move the job to another time or add resources
- Find the root cause before restarting, or it will come back

## Verify
CPU usage on the dashboard drops below 85%, a `RESOLVED HostHighCpu` notification arrives.

## Practise
```bash
./scripts/simulate.sh cpu        # loads every core for 7 minutes
./scripts/simulate.sh restore    # stops it early
```
