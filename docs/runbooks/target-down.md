# TargetDown

**Severity:** critical · **Rule:** `up == 0` for 30 seconds

## What it means
Prometheus cannot scrape a target. The process is stopped, crashed,
unreachable on the network, or its `/metrics` endpoint is broken.

## Impact
No fresh metrics from that target, so other alerts for it can no longer fire.
If the target is a service (not only an exporter), users may be affected too.

## First checks
```bash
docker compose ps                         # is the container running?
docker compose logs --tail 50 <service>   # why did it stop?
```
Open http://localhost:9090/targets — the `Error` column shows why the scrape failed
(connection refused, timeout, DNS lookup failed).

## Likely causes
- Container stopped or crashed (exit code in `docker compose ps -a`)
- Process running but listening on another port
- Wrong target address in `prometheus/prometheus.yml`

## Fix
```bash
docker compose start <service>            # if it was stopped
docker compose up -d <service>            # if it needs to be recreated
```
If it keeps crashing, read the logs before restarting it again.

## Verify
The target is UP on /targets, and a `RESOLVED TargetDown` notification arrives.

## Practise
```bash
./scripts/simulate.sh service-down
./scripts/simulate.sh restore
```
