# ServiceProbeFailed

**Severity:** critical · **Rule:** `probe_success == 0` for 30 seconds

## What it means
The Blackbox Exporter checks `http://demo-app:8000/health` from the outside,
the way a user would. The check fails: no answer, a timeout, or a status code other than 200.

## Impact
Users most likely cannot use the service. This is the alert closest to what users feel.

## First checks
```bash
curl -i http://localhost:8000/health      # status code and body
docker compose ps demo-app
docker compose logs --tail 50 demo-app
```
In Prometheus, query `probe_http_status_code` — `0` means no answer at all,
`500` means the service answered with an error.

## Likely causes
- Service is down (TargetDown fires at the same time)
- Service is up but unhealthy, `/health` returns 500
- A dependency of the service is broken

## Fix
- Down: start it (`docker compose start demo-app`)
- Unhealthy: read the logs, fix the cause, then recreate (`docker compose up -d demo-app`)

## Verify
`curl http://localhost:8000/health` returns `ok`, `probe_success` is 1,
a `RESOLVED ServiceProbeFailed` notification arrives.

## Practise
```bash
./scripts/simulate.sh service-error     # unhealthy: /health returns 500
./scripts/simulate.sh service-down      # down: no answer
./scripts/simulate.sh restore
```
