#!/usr/bin/env bash
# generate-logs.sh
# Writes JSON log lines to logs/app.log every 2 seconds.
# Use this as an alternative to the Docker log-generator service
# when running FluentBit directly on the host.

set -euo pipefail

LOG_FILE="$(dirname "$0")/logs/app.log"
mkdir -p "$(dirname "$LOG_FILE")"

echo "Writing logs to $LOG_FILE — Ctrl-C to stop"

i=0
while true; do
  i=$((i + 1))
  ts=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
  printf '{"timestamp":"%s","level":"INFO","message":"sample log event #%d","service":"demo"}\n' \
    "$ts" "$i" >> "$LOG_FILE"
  sleep 2
done
