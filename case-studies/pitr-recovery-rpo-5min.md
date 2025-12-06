# Case Study: PITR Recovery with 5-Minute RPO

## Context
- Incident: Accidental delete in critical table at 14:33 UTC.
- Backups: pgBackRest full + diff; WAL archived continuously.
- Target: Recover to 14:32 UTC (1 minute before error), RPO <= 5 minutes, RTO <= 90 minutes.

## Execution
- Verified backup inventory and WAL continuity.
- Restored to recovery directory on separate host/port (5433) with `recovery_target_time` 14:32 UTC.
- Started recovery; monitored recovery.log for stop before target.
- Validated row counts and key queries; exported affected table and replayed into prod.

## Results
- Recovery completed in ~48 minutes (DB size ~800GB).
- RPO achieved: ~1 minute (targeted before bad statement).
- No data loss beyond intended rewind; application impact limited to the delete window.

## Lessons
- Having a drilled PITR runbook cut decision time.
- Explicit UTC target avoids timezone mistakes.
- Keeping recovery on a separate port prevents accidental collisions with prod.
