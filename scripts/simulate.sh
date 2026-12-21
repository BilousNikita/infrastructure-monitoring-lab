#!/usr/bin/env bash
# Failure simulations for the monitoring lab.
# Each scenario breaks something on purpose so you can watch the alert fire,
# then `restore` puts everything back.
#
# Usage: scripts/simulate.sh <scenario>
set -euo pipefail

# Always run from the repository root, so docker compose finds its file.
cd "$(dirname "$0")/.."

CPU_SECONDS=420   # 7 minutes: HostHighCpu needs 5 minutes above 85%

usage() {
  cat <<'USAGE'
Usage: scripts/simulate.sh <scenario>

Scenarios:
  service-down   stop demo-app                  -> ServiceProbeFailed, TargetDown
  service-error  demo-app /health returns 500   -> ServiceProbeFailed
  slow           demo-app answers in 2 seconds  -> ServiceSlowResponse
  cpu            load every CPU core for 7 min  -> HostHighCpu
  restore        undo every scenario
  status         show containers and the simulation state
USAGE
}

start_demo_app() {
  # Recreates demo-app with the given failure switches.
  DEMO_FAIL="$1" DEMO_DELAY="$2" docker compose up -d demo-app
}

case "${1:-}" in
  service-down)
    docker compose stop demo-app
    echo "demo-app stopped. Expect ServiceProbeFailed and TargetDown in about 1-2 minutes."
    ;;
  service-error)
    start_demo_app 1 0
    echo "demo-app /health now returns 500. Expect ServiceProbeFailed in about 1-2 minutes."
    ;;
  slow)
    start_demo_app 0 2
    echo "demo-app now answers in 2 seconds. Expect ServiceSlowResponse in about 2-3 minutes."
    ;;
  cpu)
    docker run -d --rm --name sim-cpu busybox:1.37 sh -c \
      "for i in \$(seq \$(nproc)); do timeout $CPU_SECONDS sh -c 'while :; do :; done' & done; wait"
    echo "CPU load started for $CPU_SECONDS seconds. Expect HostHighCpu in about 5-6 minutes."
    echo "Stop it early with: scripts/simulate.sh restore"
    ;;
  restore)
    docker rm -f sim-cpu >/dev/null 2>&1 || true
    start_demo_app 0 0
    docker compose start node-exporter
    echo "Everything restored. Resolved notifications arrive within about 5 minutes."
    ;;
  status)
    docker compose ps
    if [[ -n "$(docker ps -q --filter name=^sim-cpu$)" ]]; then
      echo "CPU simulation: running"
    else
      echo "CPU simulation: not running"
    fi
    ;;
  -h|--help|help)
    usage
    ;;
  *)
    usage >&2
    exit 1
    ;;
esac