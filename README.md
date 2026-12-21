# infrastructure-monitoring-lab

A local monitoring lab built with Docker Compose. It collects host metrics,
checks that a demo service is available, shows dashboards in Grafana and
sends alerts through Alertmanager when something goes wrong.

The goal is to practise how monitoring works in a real team: break things
on purpose, get an alert, find the cause with a runbook and fix it.

This is a learning project. Everything runs locally, no cloud services.

## Stack

- Docker Compose
- Prometheus — collects and stores metrics
- Node Exporter — host metrics (CPU, memory, disk)
- Grafana — dashboards
- Alertmanager — alert routing
- Bash and Python — scripts and a small demo service
- GitHub Actions — config checks and tests

## Planned features

- Dashboards for host resources and service availability
- Alert rules for high CPU, low memory, low disk space and service down
- Scripts that simulate failures
- A runbook for every alert

## Status

Work in progress.
