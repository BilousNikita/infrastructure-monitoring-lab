#!/usr/bin/env bash
# End-to-end check of the running stack:
#   1. every Prometheus target is UP
#   2. breaking demo-app sends a FIRING alert all the way to alert-receiver
#   3. fixing it sends a RESOLVED alert
#
# Usage: start the stack with `docker compose up -d`, then run scripts/smoke_test.sh
set -euo pipefail
cd "$(dirname "$0")/.."

PROMETHEUS_URL="http://localhost:9090"
EXPECTED_TARGETS=4

# Put demo-app back even if the test fails half-way.
trap 'scripts/simulate.sh restore >/dev/null 2>&1 || true' EXIT

wait_for() {
  # wait_for <description> <timeout in seconds> <command...>
  local description=$1 timeout=$2
  shift 2
  local start=$SECONDS
  echo "Waiting for: $description"
  until "$@" >/dev/null 2>&1; do
    if (( SECONDS - start >= timeout )); then
      echo "FAIL: timed out after ${timeout}s waiting for: $description" >&2
      return 1
    fi
    sleep 5
  done
  echo "OK after $(( SECONDS - start ))s: $description"
}

all_targets_up() {
  local health up total
  health=$(curl -fsS "$PROMETHEUS_URL/api/v1/targets?state=active" | grep -o '"health":"[a-z]*"') || return 1
  total=$(grep -c . <<< "$health")
  up=$(grep -c '"health":"up"' <<< "$health")
  [[ $total -eq $EXPECTED_TARGETS && $up -eq $total ]]
}

receiver_logged() {
  grep -q "$1" <<< "$(docker compose logs --since "$test_start" alert-receiver)"
}

wait_for "all $EXPECTED_TARGETS Prometheus targets UP" 120 all_targets_up

test_start=$(date -u +%Y-%m-%dT%H:%M:%SZ)
scripts/simulate.sh service-down
wait_for "FIRING ServiceProbeFailed in alert-receiver" 180 receiver_logged "FIRING ServiceProbeFailed"

scripts/simulate.sh restore
wait_for "RESOLVED ServiceProbeFailed in alert-receiver" 180 receiver_logged "RESOLVED ServiceProbeFailed"

echo "Smoke test passed."
