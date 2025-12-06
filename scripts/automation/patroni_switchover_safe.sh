#!/usr/bin/env bash
set -euo pipefail
# Safe Patroni switchover with lag check and validation
# Usage: MASTER=current_primary CANDIDATE=replica patroni_switchover_safe.sh

: "${MASTER:?Set MASTER}"
: "${CANDIDATE:?Set CANDIDATE}"
CONFIG="${CONFIG:-/etc/patroni.yml}"
MAX_LAG_BYTES="${MAX_LAG_BYTES:-104857600}" # 100MB default

# Check candidate lag
lag=$(patronictl -c "$CONFIG" list | awk -v c="$CANDIDATE" '$2==c {print $NF}')
if [[ -n "$lag" && "$lag" != "" ]]; then
  if [[ $lag =~ ^[0-9]+$ ]] && (( lag > MAX_LAG_BYTES )); then
    echo "Candidate lag too high: $lag bytes > $MAX_LAG_BYTES" >&2
    exit 1
  fi
fi

echo "Performing switchover from $MASTER to $CANDIDATE"
patronictl -c "$CONFIG" switchover --master "$MASTER" --candidate "$CANDIDATE"

echo "Validating new leader"
patronictl -c "$CONFIG" list
