# Section 11: ElastiCache

## The idea

Imagine a librarian who keeps getting asked the same question: *"What time do you close?"* The first time, she walks to the back office, checks the policy binder, walks back — thirty seconds. After the hundredth ask, she tapes a sticky note to the front desk: **"We close at 9."** Now every answer takes half a second. She didn't make the binder faster — she stopped consulting it for questions she'd already answered. **That sticky note is a cache.**

A **cache** keeps the answers to repeated questions in **RAM** (memory) instead of making the database work them out again. Memory access is much faster than a database round trip, so a cache hit can reduce latency and database load. End-to-end response time depends on the network, hit ratio, item size, and application.

**ElastiCache** is AWS's managed cache service. It supports **Valkey, Redis OSS, and Memcached**, as node-based clusters or ElastiCache Serverless. AWS manages the cache infrastructure; available replication, backup, failover, and optional durability features depend on engine and deployment type. Most caches are disposable accelerators; a narrow Valkey durability option is described below. ElastiCache generally requires application integration: your app uses a cache client/pattern to check or update the cache. DAX is DynamoDB-specific and also requires use of a compatible DAX client, usually with only a few code changes.

The flow your app implements:

```
App request
    │
    ▼
[Check ElastiCache] ──hit──► return quickly on a cache hit ✔
    │
   miss
    │
    ▼
[Query database] ──► get result ──► write into cache ──► return
                                    (next asker gets the sticky note)
```

### Valkey / Redis OSS vs Memcached — the main differences

| Capability | **Valkey / Redis OSS** | **Memcached** |
|---|---|---|
| Replication | Yes (primary + replicas) | No engine-level replication in node-based clusters; Serverless is managed across AZs |
| Multi-AZ automatic failover | Valkey/Redis OSS failover requires replicas per shard; Memcached node-based has none | No for node-based clusters; Serverless provides managed multi-AZ resilience |
| Backup & restore | Node-based and Serverless Valkey/Redis OSS support snapshots | Node-based Memcached has no snapshots; Serverless Memcached supports snapshots |
| **Sorted sets**, pub/sub | Yes | No |
| Multi-threading | Primarily command-threaded; scales through sharding | Yes |

ElastiCache offers both **node-based** and **Serverless** deployment options. Serverless automatically scales and stores data redundantly across three AZs; it is useful when you want to reduce capacity planning. Backups are supported for Serverless Valkey/Redis OSS and Memcached. Feature availability still depends on engine and deployment type.


**Node-based cluster modes (Valkey/Redis OSS):** cluster mode **disabled** is one shard (one primary with optional replicas); replicas can scale reads and support failover, but the single shard limits horizontal data/write scaling. Cluster mode **enabled** partitions keys across multiple shards, each with its own primary/replicas, for horizontal capacity and throughput; the application must use a cluster-aware client. Serverless abstracts this sharding from the application.
Rule of thumb: choose **Valkey/Redis OSS** for data structures such as sorted sets, pub/sub, or node-based replication and failover. Choose **Memcached** for a simple, disposable, multi-threaded cache. Caches are usually disposable accelerators; do not treat ordinary Valkey/Redis or Memcached deployments as durable systems of record. Valkey 9.0+ has a limited node-based durability mode described next.
**Common exam signal:** *"gaming leaderboard with real-time ranking"* → **Valkey/Redis OSS sorted sets**. Sorted sets keep members ordered by score automatically, making ranked lookups efficient.

### Valkey durability exception

Node-based **ElastiCache for Valkey 9.0+** can persist writes to a Multi-AZ transactional log. With **synchronous** writes, the write is logged across at least two AZs before acknowledgment, providing zero loss of acknowledged writes during failures at single-digit-millisecond write latency. With **asynchronous** writes, the response returns before persistence; up to 10 seconds of acknowledged writes may be lost during failure. Both preserve microsecond read latency.

This does not make every ElastiCache deployment durable: durability must be enabled when creating the cluster and cannot later be disabled; it is unavailable for Serverless, cluster-mode-disabled clusters, Global Datastore, and data-tiered clusters. It requires Multi-AZ, at least one replica per shard, supported node families, and at-rest encryption. This is a specialized Valkey design, not a general substitute for a transactional relational database.

### Cross-Region cache replicas and data tiering

- **Global Datastore** for Valkey/Redis OSS asynchronously replicates a primary cluster to read-only secondary clusters in other Regions. Use it for low-latency regional reads and DR. It is not synchronous, and ElastiCache does **not** automatically fail over between Regions; promote a secondary deliberately.
- **Data tiering** on supported Valkey/Redis OSS node-based clusters (R6gd) moves least-recently-used values from memory to local SSD when memory fills. It suits large datasets where most values are cold and extra latency on SSD hits is acceptable. It is not a durable database or an all-engine feature.
### The session store pattern

Picture a web tier behind an **ALB and Auto Scaling Group**. A user logs in; server #3 remembers her session — in its own memory. Then the ASG scales in, terminates server #3, and she's suddenly logged out. That's the exam giveaway phrase: **"users are logged out when instances are terminated/scaled in."**

The fix: make the web tier **stateless** by moving sessions to a shared, fast store outside the instances — **ElastiCache for Valkey or Redis OSS** (or DynamoDB). Any server can now handle any request.

```
Users → ALB → [EC2] [EC2] [EC2]  ← stateless, disposable
                 └─────┴─────┘
                       ▼
              ElastiCache (Valkey/Redis OSS)  ← sessions live here
```

### Caching strategies — when do you write the sticky note?

- **Lazy loading** (cache-aside): populate the cache **on a read miss**. Like writing a cheat sheet *during* the exam — you only jot down answers to questions actually asked. Efficient (only hot data is cached), but data can be **stale** if the database changes underneath, and every miss pays a penalty.
- **Write-through**: after a database write, update the cache as part of the application write path. This can reduce staleness for that path, but adds write latency and can still become stale if any writer bypasses the cache/update or if the cache write fails. It can also cache data nobody reads.
- **TTL** (time-to-live) can be applied to cached entries in either strategy so that entries expire automatically after a chosen interval; it bounds cache lifetime but does not guarantee freshness.

**THE trap:** a cache alone cannot guarantee never-stale prices or inventory. Keep the database authoritative; use write-through/invalidation and appropriate consistency controls, and read from the source when strict freshness is required. TTL limits how long an entry can remain, but does not guarantee freshness.

### The read-offloader triangle

Three services all claim to "reduce database read load" — the scenario tells you which:

| Read pattern | Answer |
|---|---|
| **Repeated, identical** reads (same product page 10,000x) | **ElastiCache** |
| Reads that cannot reuse cached values but can be offloaded to a separate database copy | **Read Replica** (if supported by the DB engine; analytics platforms may fit large analytical workloads better) |
| DynamoDB + low-latency read cache | **DAX** (compatible client integration) |

**THE trap:** a cache helps only when results are reused with an acceptable freshness window. A read replica can offload eligible read-only database queries; for large analytical workloads, consider a purpose-built analytics service.

### Security and connectivity

ElastiCache is deployed in a VPC and should accept connections only from application security groups. For supported engine/deployment versions, use TLS in transit, at-rest encryption, and Valkey/Redis OSS user authentication/ACLs or IAM authentication as required. Serverless caches require TLS and enable at-rest encryption; node-based settings depend on engine/version and configuration.
## Current AWS references

- [ElastiCache deployment options](https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/WhatIs.deployment.html)
- [Valkey/Redis OSS cluster modes and shards](https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/CacheNodes.NodeGroups.html)
- [Global Datastore](https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/Redis-Global-Datastore.html)
- [ElastiCache data tiering](https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/data-tiering.html)
- [ElastiCache encryption and authentication](https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/encryption.html)
- [Valkey durability](https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/durability.html)
- [Serverless and node-based backups](https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/backups.html)
- [In-transit encryption](https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/in-transit-encryption.html)
## Question patterns

> *"Popular product pages generate thousands of identical reads that overload RDS"* → **ElastiCache** (repeated reads belong in memory)
> *"Real-time gaming leaderboard with player rankings"* → **Valkey/Redis OSS sorted sets** (ranking is built in — free points)
> *"Users get logged out when the Auto Scaling Group terminates instances"* → **store sessions in ElastiCache for Valkey or Redis OSS** (make the web tier stateless)
> *"Cache should recover quickly from a node failure"* → **Valkey/Redis OSS with replicas and Multi-AZ automatic failover**; standard replication is asynchronous, so some recent writes can be lost. For Valkey 9.0+ node-based clusters, synchronous durability can protect acknowledged writes, with constraints.
> *"Simple disposable, multi-threaded cache"* → **Memcached** (node-based Memcached has no engine-level replication or snapshots; Serverless Memcached does support backups)
> *"Cached prices must be strictly current"* → read from the authoritative database or use strict consistency controls; cache write-through alone does not guarantee freshness
> *"Read-only reporting queries are adding load to the production database"* → **Read Replica** when appropriate; use an analytics service for large analytical workloads
> *"Speed up DynamoDB reads with minimal application changes"* → **DAX** (use its compatible client; ElastiCache requires an application-managed cache pattern)
> *"Publish/subscribe messaging between app components using the cache layer"* → **Valkey / Redis OSS** (pub/sub support)
> *"Scale cache writes/data horizontally across shards"* → **Valkey/Redis OSS cluster mode enabled** (use a cluster-aware client)
> *"Replicate cache data to another Region for local reads/DR"* → **Global Datastore** (asynchronous; cross-Region promotion is manual)

## Pocket card

| Keyword | Answer |
|---|---|
| Repeated identical reads hammering DB | ElastiCache |
| Leaderboard / ranking | Valkey / Redis OSS sorted sets |
| Sessions / stateless web tier | Valkey / Redis OSS (or DynamoDB) |
| Sorted sets, pub/sub, replicated node-based cache | Valkey / Redis OSS |
| Simple disposable multi-threaded cache | Memcached (node-based; Serverless supports backups) |
| Persist Valkey writes through AZ/node failure | Valkey 9.0+ node-based durability (sync = no acknowledged loss; async = up to 10s loss; strict deployment limits) |
| Reduce staleness on application writes | Write-through + invalidation (not a strict freshness guarantee) |
| Stale-tolerant, cache only hot data | Lazy loading (+ TTL) |
| Read-only DB offload | Read Replica (large analytics may need a purpose-built service) |
| DynamoDB caching with compatible client | DAX (small application change) |
| Lower latency for cache hits | ElastiCache / DAX (actual latency varies) |
| Horizontal sharding for larger data/write scale | Valkey/Redis OSS cluster mode enabled (cluster-aware client) |
| Single shard; replicas scale reads and failover | Valkey/Redis OSS cluster mode disabled |
| Regional cache copies / DR | Global Datastore (asynchronous; manual regional promotion) |
| Large mostly cold dataset; SSD latency acceptable | Data tiering (R6gd; supported Valkey/Redis OSS versions) |
| Secure cache connections | VPC + SG restrictions; TLS and encryption/auth where supported |

You now have the main caching patterns and engine tradeoffs. Section 12 covers specialty databases and their use cases.


