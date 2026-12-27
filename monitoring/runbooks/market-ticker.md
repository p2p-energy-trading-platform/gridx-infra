# Market Ticker Monitoring and Recovery Runbook

## Monitoring endpoints

- Prometheus: http://localhost:9090
- Grafana: http://localhost:3002/d/gridx-market-ticker
- Ticker metrics: market-ticker-service:9090/metrics
- Archive metrics: market-candle-archive:9091/metrics

Alert thresholds are provisional until release performance
benchmarks establish acceptable operational limits.

## Healthy baseline

For an idle, caught-up market:

- Required service scrape targets are up.
- Consumer lag measurements are available.
- Ticker and archive consumer lag are zero.
- Live publisher is healthy.
- Database backlog measurements are available.
- Pending live updates and outbox revisions are zero.
- Archive backlog age is available and zero.

An unavailable backlog age must not be interpreted as zero.

## Alert response

| Signal | Investigation and recovery |
|---|---|
| Service scrape unavailable | Check container status, logs, networking and metrics configuration. |
| High consumer lag | Inspect consumer group progress, broker availability and processing errors. |
| Lag measurement unavailable | Check Kafka connectivity, permissions and retained offsets. |
| Quarantined trades | Investigate producer validation or identity conflicts. Preserve quarantine records. |
| Offset acknowledgement errors | Check Kafka availability and consumer rebalances. Preserve database progress. |
| Delayed candle finalization | Check partition catch-up, database availability and finalizer errors. |
| Database backlog unavailable | Check TimescaleDB connectivity, migrations and query timeouts. |
| Unhealthy live publisher or old pending updates | Check Redis availability and publisher recovery. Allow pending updates to drain. |
| Old outbox backlog | Check Kafka publication errors and pending database acknowledgements. |
| Unknown outbox age | Inspect pending revisions created before enqueue timestamp tracking. |
| Archive backlog or operation failures | Check MinIO availability, access policy, Kafka lag and archive consumer logs. |
| Archive backlog age unavailable | Check retained offsets, pending partition timestamps and Kafka connectivity. |
| High history latency | Check database query performance, connection usage and request volume. |
| Abnormal WebSocket closures | Check gateway logs, connection pressure and slow-client backpressure. |

## Archive recovery

1. Confirm the archive consumer group and Kafka topic are unchanged.
2. Restore connectivity to Kafka and MinIO.
3. Restart only the archive consumer if necessary.
4. Confirm archive lag and oldest pending age decrease.
5. Run archive coverage verification against TimescaleDB.
6. Confirm all retained revisions are verified before enabling retention.

Do not reset Kafka offsets, delete archive manifests or prune source
records to clear an alert.

A zero backlog alone does not prove historical archive completeness.

## Verification procedure

Check Prometheus targets and rule health:

    curl -fsS http://localhost:9090/api/v1/targets
    curl -fsS http://localhost:9090/api/v1/rules

Inspect archive consumer progress:

    docker exec gridx-infra-kafka-1 \
      env -u KAFKA_OPTS \
      kafka-consumer-groups \
      --bootstrap-server kafka:29092 \
      --describe --group market-candle-archive

Validate Prometheus configuration:

    docker exec gridx-infra-prometheus-1 \
      promtool check config /etc/prometheus/prometheus.yml

Verify archive coverage using the archive verify command with an
authorized database connection. Keep database credentials out of logs,
screenshots and committed configuration.

## Development verification

- Prometheus configuration and alert rule tests passed.
- Required scrape unavailability was observed during deployment
  of an older archive image and resolved after upgrading the image.
- Archive backlog age alerts were tested for firing and recovery.
- Unknown age and empty backlog cases were tested separately.
- The updated archive deployment reported zero Kafka lag and
  zero backlog age.
- Both new Grafana panels displayed the expected idle values.

