#!/bin/sh
set -eu

unset KAFKA_OPTS

BROKER="${KAFKA_BOOTSTRAP_SERVERS:-kafka:29092}"
TOPIC="${KAFKA_CANDLE_TOPIC:-market-candles}"

kafka-topics \
  --bootstrap-server "$BROKER" \
  --create \
  --if-not-exists \
  --topic "$TOPIC" \
  --partitions 1 \
  --replication-factor 1 \
  --config cleanup.policy=delete \
  --config retention.ms=-1 \
  --config retention.bytes=-1

kafka-configs \
  --bootstrap-server "$BROKER" \
  --entity-type topics \
  --entity-name "$TOPIC" \
  --alter \
  --add-config 'cleanup.policy=delete,retention.ms=-1,retention.bytes=-1'

kafka-configs \
  --bootstrap-server "$BROKER" \
  --entity-type topics \
  --entity-name "$TOPIC" \
  --describe

echo "Market candle topic initialization complete"
