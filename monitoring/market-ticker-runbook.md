# Market Ticker Monitoring Runbook

## Monitoring endpoints

- Prometheus: http://localhost:9090
- Prometheus alerts: http://localhost:9090/alerts
- Grafana: http://localhost:3002
- Dashboard: GridX - Market Ticker

## Scrape targets

| Service | Target |
|---|---|
| Market ticker | market-ticker-service:9090 |
| Candle archive | market-candle-archive:9091 |
| API gateway | api-gateway:9464 |

Application availability alerts are opt-in through the `required`
target label. Set this label to `true` for services expected to run
in the deployed environment.

## Alert response

| Alert category | Investigation |
|---|---|
| Service unavailable | Inspect container status, startup logs and network connectivity. |
| Consumer lag | Inspect Kafka connectivity, consumer group progress and committed offsets. |
| Quarantine | Investigate producer compatibility and quarantine classification. |
| Offset errors | Check broker availability and acknowledgement failures. |
| Delayed candle closure | Check ingestion catch-up, grace period and database connectivity. |
| Live publisher unhealthy | Check Redis connectivity and publisher recovery. |
| Live backlog | Inspect pending updates and Redis publication failures. |
| Archive publication backlog | Check Kafka availability and pending outbox revisions. |
| Archive operation failure | Check MinIO connectivity, credentials and object integrity. |
| History latency | Inspect database load, query performance and gateway latency. |
| WebSocket closures | Inspect gateway load, close codes and backpressure. |

## Recovery precautions

- Never reset Kafka offsets as an initial recovery action.
- Preserve database volumes, outbox records and archive objects.
- Do not expose credentials or raw trade payloads in diagnostic logs.
- Maintain one active ticker publisher during deployment.
- Verify archive coverage before enabling source retention.
- Treat unavailable measurements as unknown rather than zero.

## Archive outage recovery

1. Confirm the archive container and metrics endpoint are unavailable.
2. Inspect archive logs and Kafka consumer group progress.
3. Restore the archive service without changing its consumer group.
4. Confirm Prometheus reports the scrape target as healthy.
5. Confirm archive lag recovers and storage operations succeed.
6. Run archive coverage verification against TimescaleDB.
7. Confirm the alert resolves for the required service.

## Verification evidence

Local development verification on 2026-12-27:

- Prometheus configuration validation passed.
- All 16 market alert rules passed syntax validation.
- All 11 automated alert test scenarios passed.
- The 20-panel Grafana dashboard was generated.
- All three application metrics targets returned up=1.
- Ticker and archive Kafka lag were zero.
- Database backlog measurements were available.
- Live publisher health was confirmed.
- The archive availability alert reached the firing state during
  a controlled archive interruption.
- The archive consumer recovered and all scrape targets returned
  to a healthy state.
- Exact recovery duration was not captured.

## Outstanding release verification

Alert thresholds are provisional until performance testing is complete.
Archive consumer lag measures Kafka offsets; elapsed end-to-end archive
backlog age requires additional verification.

Prometheus evaluates alerts locally. External Alertmanager notification
routing is not configured by this change.
