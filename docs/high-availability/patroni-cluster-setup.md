# Patroni Cluster Setup (3 Nodes + DCS)
**Category:** High Availability  
**Severity/Use Case:** Planned build  
**Expected Duration:** 45-60 minutes  
**MTTR/RPO/RTO Targets:** MTTR < 5m after failover test; RPO 0 with sync replica; RTO < 15m for rebuilds  
**Tested On:** PostgreSQL 14/15/16, Patroni 3.x, etcd 3.5  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Build a production-ready Patroni HA cluster (3 nodes) with etcd as DCS, ready for failover/switchover, monitoring, and backups.

## 2) Scope
- Fresh install or rebuild of a small cluster (3 nodes) on Linux.
- Includes base configs, systemd service, DCS bootstrap, replication user, and health checks.
- Out of scope: TLS offload, custom storage tuning, app-side connection pooling.

## 3) Prerequisites
- OS: Ubuntu 22.04+ (or equivalent) with sudo.
- Network: nodes reachable on SSH, Postgres port (5432), Patroni REST (8008), etcd (2379).
- Packages: python3, pip, PostgreSQL binaries, patroni, etcd/consul/zookeeper (choose etcd here).
- Users: `postgres` system user; password for replication/monitoring users.
- Time sync: NTP/chrony enabled.

## 4) Pre-Flight Safety Checks
- [ ] Confirm correct hosts: export `NODE1`, `NODE2`, `NODE3` IPs/hostnames.
- [ ] Disk and WAL: ensure separate volume or adequate IOPS; `df -h`, `iostat -x 1 5`.
- [ ] Kernel params: `vm.overcommit_memory=2` not set; transparent huge pages off.
- [ ] Firewall: allow 5432 (DB), 8008 (Patroni REST), 2379 (etcd peer/client) between nodes.
- [ ] Backups: snapshot/AMI or rollback plan exists before install.

## 5) Step-by-Step Procedure

### Step 1: Install dependencies
```bash
sudo apt-get update
sudo apt-get install -y python3 python3-pip postgresql-16 postgresql-client-16 etcd
sudo pip install 'patroni[etcd]'
```
**Verify:** `patroni --version` and `etcd --version` succeed.

### Step 2: Configure etcd cluster (repeat with node-specific values)
Edit `/etc/default/etcd` on each node:
```bash
ETCD_NAME="node1"
ETCD_DATA_DIR="/var/lib/etcd"
ETCD_INITIAL_CLUSTER="node1=https://NODE1:2380,node2=https://NODE2:2380,node3=https://NODE3:2380"
ETCD_INITIAL_CLUSTER_STATE="new"
ETCD_INITIAL_CLUSTER_TOKEN="patroni-etcd"
ETCD_LISTEN_PEER_URLS="https://0.0.0.0:2380"
ETCD_LISTEN_CLIENT_URLS="https://0.0.0.0:2379"
ETCD_ADVERTISE_CLIENT_URLS="https://NODE1:2379"
ETCD_INITIAL_ADVERTISE_PEER_URLS="https://NODE1:2380"
ETCD_CERT_FILE="/etc/ssl/etcd/server.crt"
ETCD_KEY_FILE="/etc/ssl/etcd/server.key"
ETCD_CLIENT_CERT_AUTH="true"
ETCD_TRUSTED_CA_FILE="/etc/ssl/etcd/ca.crt"
```
**Verify:**
```bash
sudo systemctl enable --now etcd
etcdctl --endpoints=https://NODE1:2379 --cacert=/etc/ssl/etcd/ca.crt cluster-health
```
Expect all members healthy.

### Step 3: Create Patroni config on each node
`/etc/patroni.yml` (adjust names/ips/paths):
```yaml
authentication:
  replication:
    username: replicator
    password: CHANGEME_REPL
  superuser:
    username: postgres
    password: CHANGEME_SUPER
  rewind:
    username: rewind
    password: CHANGEME_REWIND
restapi:
  listen: 0.0.0.0:8008
  connect_address: NODE1:8008
ttl: 30
loop_wait: 10
retry_timeout: 10
name: node1
scope: prod-pg
namespace: /service/
bootstrap:
  dcs:
    postgresql:
      parameters:
        max_connections: 500
        max_wal_senders: 10
        wal_keep_size: 1024MB
        hot_standby: 'on'
      use_pg_rewind: true
      use_slots: true
    slots: {}
    loop_wait: 10
    ttl: 30
    retry_timeout: 10
  initdb:
  - auth-local: trust
  - auth-host: md5
  users:
    replicator:
      password: CHANGEME_REPL
      options:
      - replication
    rewind:
      password: CHANGEME_REWIND
      options:
      - replication
postgresql:
  listen: 0.0.0.0:5432
  connect_address: NODE1:5432
  data_dir: /var/lib/postgresql/16/main
  bin_dir: /usr/lib/postgresql/16/bin
  parameters:
    shared_buffers: '2GB'
    wal_level: replica
    archive_mode: on
    archive_command: 'cd .'
    max_wal_senders: 10
    max_replication_slots: 10
    hot_standby: on
    log_min_duration_statement: 500
  pg_hba:
  - host replication replicator 0.0.0.0/0 md5
  - host all all 0.0.0.0/0 md5
etcd:
  hosts: https://NODE1:2379,https://NODE2:2379,https://NODE3:2379
  protocol: https
  cacert: /etc/ssl/etcd/ca.crt
  cert: /etc/ssl/etcd/server.crt
  key: /etc/ssl/etcd/server.key
```
**Verify:** YAML syntax: `patroni --validate-config /etc/patroni.yml`

### Step 4: Enable Patroni service
Create systemd unit `/etc/systemd/system/patroni.service`:
```ini
[Unit]
Description=Patroni PostgreSQL
After=network.target

[Service]
Type=simple
User=postgres
Group=postgres
ExecStart=/usr/local/bin/patroni /etc/patroni.yml
Restart=on-failure
LimitNOFILE=10240

[Install]
WantedBy=multi-user.target
```
Start:
```bash
sudo systemctl daemon-reload
sudo systemctl enable --now patroni
```
**Verify:**
```bash
sudo systemctl status patroni --no-pager
patronictl -c /etc/patroni.yml list
```
Expect one Leader, two Replicas after all nodes start.

### Step 5: Configure monitoring user (once, on leader)
```bash
psql -h LEADER -U postgres -c "CREATE ROLE monitoring LOGIN PASSWORD 'CHANGEME_MON'";
psql -h LEADER -U postgres -c "GRANT pg_monitor TO monitoring";
```
**Verify:** `psql -h LEADER -U monitoring -c "select 1"`

### Step 6: Baseline health capture
```bash
patronictl -c /etc/patroni.yml list
psql -h LEADER -U postgres -c "select client_addr, state, sync_state, sync_priority, pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) as lag_bytes from pg_stat_replication;"
```
Record primary, replicas, and lag.

## 6) Rollback Plan
- If Patroni fails to start: check logs `/var/log/patroni.log`; fix YAML or permissions; restart service.
- If cluster fails to form: stop Patroni on all nodes, clear `/var/lib/postgresql/16/main/*` on replicas only, re-run with correct `connect_address` and DCS endpoints.
- If etcd members unhealthy: `systemctl restart etcd` per node; verify certificates/endpoints.
- If accidental data directory init on wrong node: stop Patroni, move bad data dir aside, re-clone from leader via `patronictl reinit --force`.

## 7) Success Criteria
- `patronictl list` shows 1 Leader, 2 Replicas, sync_state populated, lag stable/low.
- Replication slots present and streaming; `pg_stat_replication` entries healthy.
- Monitoring user can connect and query.
- systemd services enabled for etcd and Patroni on all nodes.

## 8) Post-Run Actions
- Add Patroni/etcd endpoints to monitoring (PMM exporters, blackbox checks on 8008).
- Secure secrets (Vault/Ansible Vault); rotate temp passwords.
- Document IPs, hostnames, and Leader at build time.

## 9) Common Pitfalls and Prevention
| Issue | Cause | Prevention/Detection |
|-------|-------|----------------------|
| Wrong connect_address | Using public/loopback IPs | Set to routable internal IPs; test with `nc -zv IP 5432` |
| Etcd quorum fail | Firewalls or bad certs | Verify 2379/2380 open; check etcd logs; use health checks |
| Archive_command left as noop | Forgotten config | Set real archive_command before enabling backups |
| Patroni cannot write DCS | Bad CA/cert paths | Validate TLS files and permissions; test etcdctl with same certs |

## 10) References
- Patroni: https://patroni.readthedocs.io/
- PostgreSQL HA: https://www.postgresql.org/docs/current/high-availability.html
- etcd: https://etcd.io/docs/
