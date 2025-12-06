# Common PostgreSQL Errors and Quick Fixes
**Category:** Knowledge Base  
**Last Updated:** 2025-01-17  
**Author:** Danny

| Error Code | Message Snippet | Likely Cause | Quick Fix | Runbook/Reference |
|------------|-----------------|--------------|-----------|-------------------|
| 53300 | remaining connection slots are reserved | max_connections exhausted | Use pooling; reduce client connections; raise cap cautiously | Connection pooling patterns |
| 57P03 | the database system is starting up | Recovery or crash restart ongoing | Wait for recovery; check logs; ensure no split-brain | Outage playbook |
| 40P01 | deadlock detected | Conflicting transactions | Retry logic in app; review lock order | Lock contention runbook |
| 23505 | duplicate key value violates unique constraint | Unique constraint hit | Check input uniqueness; upsert logic | App-side validation |
| 55P03 | cannot obtain lock on relation | DDL locks | Avoid concurrent DDL; use CONCURRENTLY | Lock contention runbook |
| 53100 | disk full | Volume out of space | Free safe space; fix archiving; add storage | Disk full runbook |
| 57014 | canceling statement due to user request | Killed query | Investigate who/why; adjust timeouts | Slow query runbook |
| 55006 | object in use | Trying to drop/alter in use | Retry during maintenance; ensure no sessions | Lock contention |
| 53400 | configuration limit exceeded | e.g., too many locks/prepared xacts | Increase limit or reduce usage; resolve long xacts | Monitoring/locks |

Keep this list short and high-signal; expand only with real recurring issues.
