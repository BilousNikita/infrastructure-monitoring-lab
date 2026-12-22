# infrastructure-monitoring-lab

[![CI](https://github.com/BilousNikita/infrastructure-monitoring-lab/actions/workflows/ci.yml/badge.svg)](https://github.com/BilousNikita/infrastructure-monitoring-lab/actions/workflows/ci.yml)

A local monitoring lab built with Docker Compose. It collects host metrics,
checks that a demo service is available, shows dashboards in Grafana and
sends alerts through Alertmanager when something goes wrong.

The goal is to practise how monitoring works in a real team: break things
on purpose, get an alert, find the cause with a runbook and fix it.

This is a learning project. Everything runs locally, no cloud services.
It was tested on Windows (Docker Desktop with WSL2), macOS (Docker Desktop)
and Linux (GitHub Actions).

## Architecture

```mermaid
flowchart LR
    subgraph targets[Monitored]
        NE[Node Exporter<br/>host metrics]
        APP[demo-app<br/>/health, /metrics]
    end
    BB[Blackbox Exporter<br/>HTTP health check]
    P[Prometheus<br/>scrape, store, alert rules]
    G[Grafana<br/>dashboards]
    AM[Alertmanager<br/>group, route, inhibit]
    R[alert-receiver<br/>webhook, logs alerts]

    NE -->|metrics| P
    APP -->|metrics| P
    BB -->|probes| APP
    BB -->|probe results| P
    P -->|queries| G
    P -->|firing alerts| AM
    AM -->|webhook| R
```

- **Prometheus** scrapes every 15 seconds and evaluates the alert rules.
- **Node Exporter** gives CPU, memory, disk and network metrics.
- **demo-app** is a small Python service to monitor and to break on purpose.
- **Blackbox Exporter** checks `/health` from the outside, the way a user would.
- **Alertmanager** groups alerts and routes them by severity.
- **alert-receiver** is a small Python webhook that prints every alert as one log line,
  with a link to its runbook. In a real team this would be Slack, PagerDuty or similar.

## Stack

| Component | Version |
|---|---|
| Prometheus | v3.17.0 |
| Alertmanager | v0.35.1 |
| Node Exporter | v1.13.1 |
| Blackbox Exporter | v0.30.0 |
| Grafana | 13.4.0 |
| demo-app, alert-receiver | Python 3.12 (standard library only) |
| Scripts | Bash |
| CI | GitHub Actions |

All image versions are pinned, so the lab starts the same way every time.

## Quick start

Requirements: Docker with Docker Compose, Git. On Windows use Docker Desktop with WSL2
and run the scripts in Git Bash.

```bash
git clone https://github.com/BilousNikita/infrastructure-monitoring-lab.git
cd infrastructure-monitoring-lab
cp .env.example .env          # then set your own Grafana password in .env
docker compose up -d --build
```

| What | Address |
|---|---|
| Grafana (login `admin`, password from `.env`) | http://localhost:3000 |
| Prometheus targets and alerts | http://localhost:9090/targets, http://localhost:9090/alerts |
| Alertmanager | http://localhost:9093 |
| demo-app | http://localhost:8000 |

All ports are published on `127.0.0.1` only. Watch the alerts arrive:

```bash
docker compose logs -f alert-receiver
```

Stop the lab with `docker compose down` (data stays in volumes) or
`docker compose down -v` (also deletes the data).

## Screenshots

**Host overview dashboard (provisioned from a JSON file):**

![Grafana Host overview dashboard](docs/screenshots/grafana-host-overview.png)

**An alert firing in Prometheus:**

![TargetDown firing in Prometheus](docs/screenshots/prometheus-alert-firing.png)

**Firing and resolved notifications in alert-receiver, with the runbook link:**

![alert-receiver log](docs/screenshots/alert-receiver-log.png)

## Break it on purpose

```bash
./scripts/simulate.sh service-down    # stop demo-app       -> ServiceProbeFailed, TargetDown
./scripts/simulate.sh service-error   # /health returns 500 -> ServiceProbeFailed
./scripts/simulate.sh slow            # 2-second responses  -> ServiceSlowResponse
./scripts/simulate.sh cpu             # load all CPU cores  -> HostHighCpu (after 5 minutes)
./scripts/simulate.sh restore         # undo everything
./scripts/simulate.sh status
```

Firing and resolved notifications arrive in about one minute.

## Alerts

| Alert | Severity | Fires when | Runbook |
|---|---|---|---|
| TargetDown | critical | a target cannot be scraped for 30s | [target-down](docs/runbooks/target-down.md) |
| ServiceProbeFailed | critical | the `/health` check fails for 30s | [service-probe-failed](docs/runbooks/service-probe-failed.md) |
| ServiceSlowResponse | warning | `/health` answers but takes over 1s, for 1m | [service-slow-response](docs/runbooks/service-slow-response.md) |
| HostHighCpu | warning | CPU usage above 85% for 5m | [host-high-cpu](docs/runbooks/host-high-cpu.md) |
| HostLowMemory | critical | less than 10% memory available for 5m | [host-low-memory](docs/runbooks/host-low-memory.md) |
| HostDiskSpaceLow | warning | less than 15% free on a writable disk for 5m | [host-disk-space-low](docs/runbooks/host-disk-space-low.md) |

Alertmanager sends critical alerts to a separate receiver, groups alerts by name and instance,
and does not send warnings for an instance that already has a critical alert.

**Lab timers.** `for` durations, `group_wait` (10s) and `group_interval` (30s) are short so
you see results quickly. In production `group_interval` is usually several minutes,
so a flapping service does not flood the on-call person.

## Problems found while building it

Testing on different machines turned up real problems. Each one was traced with
Prometheus queries or logs and fixed through a pull request:

1. **False disk alert on Windows.** HostDiskSpaceLow fired on a read-only WSL2 mount
   that always reports 0 bytes free. Confirmed with `node_filesystem_readonly == 1`;
   the rule and the dashboard now look only at writable filesystems.
2. **False "slow response" for a service that was down.** When demo-app was stopped, the
   failing DNS lookup took several seconds, so the probe looked slow. ServiceSlowResponse
   now fires only when the probe succeeded.
3. **False disk alerts on macOS.** Docker Desktop shares Mac folders with its VM through
   virtiofs; Node Exporter saw 11 extra filesystems with unreliable sizes (3% free while
   `df -h` on the Mac showed 50% used). Those filesystem types are now excluded.
4. **Exit code 137 on every restart.** The Python services ran as PID 1 and ignored SIGTERM,
   so Docker killed them after 10 seconds. `init: true` adds tini as PID 1 to forward signals.

The three false alerts (1–3) are covered by alert rule unit tests, so they cannot come back unnoticed.

## Tests and CI

GitHub Actions runs on every pull request and on every push to `main`:

- **Validate configs:** `docker compose config`, `promtool check config`,
  alert rule unit tests (`promtool test rules`), `amtool check-config`,
  Blackbox config check, ShellCheck, Python syntax, dashboard JSON.
- **Smoke test:** starts the whole stack and runs `scripts/smoke_test.sh`, which waits
  until every target is UP, stops demo-app, checks that the FIRING alert reaches
  alert-receiver, restores it and checks for the RESOLVED alert.

Run the same checks locally (on Windows, in Git Bash, add `MSYS_NO_PATHCONV=1 ` before `docker run`
so the container paths are not rewritten):

```bash
docker run --rm -v "$PWD/prometheus:/etc/prometheus:ro" --entrypoint promtool \
  prom/prometheus:v3.17.0 test rules /etc/prometheus/tests/rules.test.yml
./scripts/smoke_test.sh       # needs the stack running
```

## Project structure

```
├── docker-compose.yml        # the whole stack
├── prometheus/
│   ├── prometheus.yml        # scrape targets, Alertmanager address
│   ├── rules/                # alert rules
│   └── tests/                # alert rule unit tests
├── alertmanager/             # routing, grouping, inhibition
├── blackbox/                 # HTTP probe module
├── grafana/
│   ├── provisioning/         # data source and dashboard provider
│   └── dashboards/           # Host overview dashboard (JSON)
├── demo-app/                 # service to monitor, with failure switches
├── alert-receiver/           # webhook that logs alerts
├── scripts/
│   ├── simulate.sh           # failure scenarios
│   └── smoke_test.sh         # end-to-end check used by CI
├── docs/runbooks/            # one runbook per alert
└── .github/workflows/ci.yml
```

## Known limitations

- On Windows and macOS, Docker runs inside a Linux VM, so Node Exporter shows the metrics
  of that VM, not of the computer itself. On a Linux host it shows the real machine.
- Memory and disk alerts have no failure simulation: filling memory or a disk on purpose
  can freeze a laptop.
- The single Prometheus and Alertmanager instances keep data for 7 days and are not
  highly available. That is fine for a lab, not for production.

## License

[MIT](LICENSE)
