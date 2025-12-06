# Case Study: Patroni Failover Under Peak Load

## Context
- Cluster: 3-node Patroni, PostgreSQL 15, HAProxy fronting PgBouncer.
- Traffic: Peak hour, ~20k TPS read/write mix.
- Goal: Validate automatic failover under real load with MTTR < 5 minutes.

## Execution
- Baseline captured: replication lag < 20MB, healthy sync replica.
- Simulated primary failure by stopping Patroni on leader.
- Observed DCS election, promotion of best replica.
- HAProxy health checks flipped to new primary automatically.

## Results
- Failover detection + promotion: ~35 seconds.
- Application error spike: brief (~15–20 seconds) until poolers reconnected.
- RPO: 0 (sync replica). RTO: ~2 minutes including app stabilization.

## Lessons
- Pooler config (`target_session_attrs=read-write`) reduced errors; essential.
- Keep etcd/consul timeouts tuned; slow DCS can delay promotion.
- Post-test reinit of old primary ensures clean rejoin; document steps.
