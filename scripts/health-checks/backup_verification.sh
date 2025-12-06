#!/usr/bin/env bash
set -euo pipefail
# Quick pgBackRest backup verification (info + check)
# Usage: STANZA=main ./backup_verification.sh

STANZA="${STANZA:-main}"
LOG="/var/log/pgbackrest-verify.log"
TS=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

{
  echo "[$TS] Starting pgBackRest check for stanza=$STANZA"
  pgbackrest --stanza="$STANZA" check
  pgbackrest --stanza="$STANZA" info
  echo "[$TS] Completed pgBackRest check for stanza=$STANZA"
} >>"$LOG" 2>&1

echo "Verification complete. See $LOG for details."
