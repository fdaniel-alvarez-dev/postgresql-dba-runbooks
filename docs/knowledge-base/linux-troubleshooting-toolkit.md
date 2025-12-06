# Linux Troubleshooting Toolkit (DBA-focused)
**Category:** Knowledge Base  
**Last Updated:** 2025-01-17  
**Author:** Danny

Use these tools for safe, targeted diagnostics. Prefer read-only and low-impact first.

## Quick Reads (low impact)
- `vmstat 1 5` — CPU, run queue, swap activity
- `iostat -x 1 5` — IO utilization, latency
- `free -m` — memory/swap
- `df -h` — disk free
- `ss -tna` — connection states

## PostgreSQL-specific views
- `pg_stat_activity`, `pg_stat_replication`, `pg_stat_statements`, `pg_stat_io` (PG16+), `pg_locks`

## Profiling/Tracing (use with care)
- `perf top` / `perf record` — CPU hotspots
- `strace -p <pid>` — syscall tracing (short bursts)
- `bpftrace` scripts — targeted latency/waits (see runbooks for scripts)
- `tcpdump` — network captures; filter and timebox

## Files/Logs
- PostgreSQL logs (check log directory, rotation)
- systemd journal: `journalctl -u postgresql -u patroni -u pmm-agent --since "-1h"`

## Safety Guidelines
- Avoid long-running strace/perf on primaries during peak.
- Capture brief samples; record timestamps and commands used.
- Do not change sysctls or limits during incident unless pre-approved.

## References
- perf: https://perf.wiki.kernel.org/
- bpftrace: https://github.com/iovisor/bpftrace
