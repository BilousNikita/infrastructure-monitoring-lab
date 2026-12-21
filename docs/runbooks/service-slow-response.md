# ServiceSlowResponse

**Severity:** warning · **Rule:** `probe_duration_seconds > 1` for 1 minute, only while the probe succeeds

## What it means
The service answers correctly, but the health check takes longer than 1 second.

## Impact
Users wait longer. Slow responses often come before a full outage.

## First checks
```bash
time curl -s http://localhost:8000/health
docker stats --no-stream                  # is any container short on CPU or memory?
docker compose logs --tail 50 demo-app
```
In Prometheus, graph `probe_duration_seconds` to see when it started and whether it grows.

## Likely causes
- High CPU or memory pressure on the host (check HostHighCpu / HostLowMemory)
- A slow dependency (database, external API)
- A configuration change, for example a debug delay left on

## Fix
Remove the cause: free resources, fix or restart the slow dependency,
roll back the change. In this lab the delay comes from `DEMO_DELAY`.

## Verify
`probe_duration_seconds` goes back below 1 second,
a `RESOLVED ServiceSlowResponse` notification arrives.

## Practise
```bash
./scripts/simulate.sh slow
./scripts/simulate.sh restore
```
