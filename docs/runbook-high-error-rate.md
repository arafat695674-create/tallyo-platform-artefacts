# Runbook: ErrorBudgetFastBurn / high 5xx rate

1. Acknowledge the page; open an incident channel; name an incident commander.
2. Was there a deployment in the last 60 minutes?  (`tallyo_build_info` version label or the release tags.)
   - Yes: run `scripts/rollback.sh production`; confirm /healthz and error ratio recover within 10 minutes.
3. No recent deploy: check dependencies (database CPU/connections, downstream APIs), then scale out (`desired_count`).
4. Communicate: status-page update within 15 minutes; update every 30 minutes until resolved.
5. After resolution: blameless post-mortem within 5 working days; action items tracked in the backlog.
