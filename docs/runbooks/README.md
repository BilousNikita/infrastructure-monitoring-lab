# Runbooks

One runbook per alert. Each alert links to its runbook through the `runbook_url` annotation,
so the link arrives together with the notification.

| Alert | Severity | Runbook |
|---|---|---|
| TargetDown | critical | [target-down.md](target-down.md) |
| ServiceProbeFailed | critical | [service-probe-failed.md](service-probe-failed.md) |
| ServiceSlowResponse | warning | [service-slow-response.md](service-slow-response.md) |
| HostHighCpu | warning | [host-high-cpu.md](host-high-cpu.md) |
| HostLowMemory | critical | [host-low-memory.md](host-low-memory.md) |
| HostDiskSpaceLow | warning | [host-disk-space-low.md](host-disk-space-low.md) |

Every runbook has the same sections: what the alert means, impact, first checks,
likely causes, how to fix, how to verify, and how to practise it in this lab.
