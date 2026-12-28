#!/bin/sh

# GridX — reapply market_data permissions
# Run after the market ticker migrations create or change market tables,
# so the AI service gets read access to the candles table.

set -eu

cd "$(dirname "$0")/.."

TIMESCALE_SERVICE="${TIMESCALE_SERVICE:-timescaledb}"

docker compose exec -T "$TIMESCALE_SERVICE" \
  sh -c 'psql -X -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB"' \
  < init-scripts/timescaledb/02-market-permissions.sql
