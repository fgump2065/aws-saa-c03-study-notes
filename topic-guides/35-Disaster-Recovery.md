# Section 35: Disaster Recovery

## The idea

Disaster recovery (DR) defines how a workload recovers after a disruptive event. **RTO/RPO targets are workload-specific** and actual recovery time/data loss depends on architecture, replication lag, automation, dependencies, and tested procedures.

- **RPO — Recovery Point Objective**: maximum acceptable **data loss**. How far back does the tape rewind? If you back up nightly, your RPO is up to 24 hours of lost work.
- **RTO — Recovery Time Objective**: maximum acceptable **downtime**. How long until you're serving customers again?

```
 last backup          DISASTER              back online
──────●───────────────────✖───────────────────────●──────▶ time
      ◀───── RPO ─────────▶◀───────── RTO ────────▶
       (data you lost)        (time you were down)
```

Think of DR strategies as **kinds of spare tires**. Backup & Restore is *no spare — call a tow truck*. Pilot Light is a *space-saver donut in the trunk*. Warm Standby is a *full spare, already inflated*. Active-Active is *a second identical car driving alongside you*. Better spares cost more to carry around; a common exam task is selecting the **lowest-cost strategy that meets the stated RPO/RTO** — the same eliminate-then-cheapest logic you used for S3 storage classes.

## The four strategies

| Strategy | RTO | RPO | Cost | What runs in the DR region |
|---|---|---|---|---|
| **Backup & Restore** | Hours | Hours | $ cheapest | Nothing — backups in S3, rebuild on disaster |
| **Pilot Light** | Tens of minutes (illustrative) | Tens of minutes (illustrative) | $$ | Data replicated; core services idle; provision/scale other resources during recovery |
| **Warm Standby** | Minutes (illustrative) | Minutes (illustrative) | $$$ | **Scaled-down but functional copy always running** → scale up on disaster |
| **Multi-Site Active-Active** | Near-zero (design-dependent) | Near-zero / potentially nonzero (design-dependent) | $$$$ | Multiple Regions serve live traffic; requires application and data consistency design |

Signal phrases:

- "**Minimal DR footprint**, database continuously replicated, compute launched only on disaster" → **Pilot Light** (the pilot flame is lit; the furnace is off).
- "A smaller version of the full environment is **always running**" → **Warm Standby**.
- "**Near-zero recovery time**, both regions actively serving" → **Multi-Site Active-Active**.
- "Lowest cost, RTO of hours is fine" → **Backup & Restore**.

**THE trap: don't buy a better spare tire than the question asks for.** If a lower-cost strategy meets the stated recovery targets, avoid paying for a more expensive design without a requirement for it.

## The supporting cast

| Service | Role in DR |
|---|---|
| **Aurora Global Database** | Asynchronous cross-Region replication; RPO typically seconds, RTO on the order of minutes (outage/failover dependent) |
| **DynamoDB Global Tables** | Multi-Region, multi-active NoSQL — writes in any replica Region; replication is asynchronous and conflict resolution is last-writer-wins, so design for consistency and concurrent-write behavior |
| **S3 Cross-Region Replication (CRR)** | Asynchronously copies eligible new/updated objects to another Region; source and destination buckets must have versioning enabled. Existing objects need S3 Batch Replication (or another copy process). Replication Time Control can provide an SLA that 99.99% of new objects replicate within 15 minutes |
| **AWS Backup** | Centralized plans/copies for supported services/accounts/Regions; Vault Lock can enforce retention and protect against deletion (governance vs compliance modes) |
| **AWS Elastic Disaster Recovery (DRS)** | Continuous block-level replication for supported source servers into AWS; RPO is typically seconds (can be sub-second when replication keeps up) and RTO typically 5–20 minutes, depending on workload, OS boot time, capacity, and configuration |
| **Route 53 failover routing** | Can return the DR endpoint in DNS after a health check; client recovery depends on DNS TTL/caching and application behavior |
| **DMS** | Database Migration Service — also does ongoing replication between databases |

**Additional tools:** AWS Resilience Hub assesses application resilience against policies, helps estimate RTO/RPO, and tracks recommendations. AWS Application Recovery Controller (ARC) provides routing controls and readiness checks for controlled recovery. Neither replaces regular recovery/failover testing. Backups and replicas must be restored/promoted and the application dependencies, DNS, identity, quotas, and data consistency validated.

## How to answer any DR question

1. Find the stated **RPO/RTO numbers** (or terms such as "near-zero downtime").
2. **Eliminate** strategies that can't meet them.
3. Pick the **cheapest survivor**.

## Question patterns

> *"RTO of 10 minutes, RPO of seconds, keep costs reasonable"* → **Warm Standby** (Active-Active also works but costs more; Pilot Light is too slow)

> *"DR needed at the LOWEST cost; hours of downtime acceptable"* → **Backup & Restore** (cheapest strategy that meets a relaxed RTO)

> *"Application must continue serving through a Region failure with near-zero interruption"* → **Multi-Site Active-Active** if the application/data design supports it; validate consistency and residual failure modes

> *"Database continuously replicated to DR region; EC2 launched only during a disaster"* → **Pilot Light** (core data live, compute off)

> *"Centrally manage and automate backups of EBS, RDS, and DynamoDB across the organization"* → **AWS Backup** (one service, backup plans + vault lock)

> *"Cost-effective DR for 200 on-premises servers into AWS"* → **Elastic Disaster Recovery (DRS)** (continuous block replication, pay tiny until failover)

> *"Global relational database needs low-latency cross-Region replication"* → **Aurora Global Database** (replication lag is typically sub-second; unplanned failover RPO is typically seconds and RTO on the order of minutes)

> *"Automatically route users to the standby region when the primary fails"* → **Route 53 failover routing with health checks** (DNS TTL and client-side caching affect observed RTO; DNS routing does not start or promote the application)

> *"Replicate existing S3 objects to a DR bucket after enabling CRR"* → **S3 Batch Replication**; live CRR applies to eligible objects after configuration.

## Pocket card

| Keyword | Answer |
|---|---|
| Max data loss | RPO |
| Max downtime | RTO |
| Cheapest, RTO hours | Backup & Restore |
| DB replicated, servers off | Pilot Light |
| Scaled-down copy running | Warm Standby |
| Near-zero recovery goals, both Regions serving | Multi-Site Active-Active (validate application/data consistency) |
| Low-latency cross-Region Aurora DR | Aurora Global Database (unplanned RPO typically seconds; RTO minutes) |
| Multi-region multi-active NoSQL | DynamoDB Global Tables |
| Centralized cross-service backups | AWS Backup (+ Vault Lock) |
| Replicate on-prem servers for DR | Elastic Disaster Recovery (DRS) |
| DNS failover to DR region | Route 53 health checks/failover; TTL and client caching affect recovery |
| Replicate pre-existing S3 objects | S3 Batch Replication |
| Controlled application traffic shift / recovery readiness | AWS Application Recovery Controller (ARC) |

DR plans must be tested against the workload's real RTO/RPO. AWS Resilience Hub can assess resilience and estimate whether a design meets targets. You now hold the full toolbox — time to sharpen it against the exam's favorite tricks: the classic traps and must-know combos.





## Exam updates and authoritative references

- [Aurora Global Database DR](https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/aurora-global-database-disaster-recovery.html): unplanned failover has typically seconds of RPO and minutes of RTO; planned switchover can achieve zero data loss when healthy.
- [AWS Elastic Disaster Recovery RPO/RTO](https://docs.aws.amazon.com/drs/latest/userguide/CloudEndure-Concepts.html): outcomes depend on replication capacity, source write rate, OS, and recovery configuration.
- [S3 CRR requirements](https://docs.aws.amazon.com/AmazonS3/latest/userguide/replication-requirements.html), [S3 Batch Replication](https://docs.aws.amazon.com/AmazonS3/latest/userguide/s3-batch-replication-batch.html), and [Replication Time Control](https://docs.aws.amazon.com/AmazonS3/latest/userguide/replication-time-control.html): distinguish live replication from backfilling existing objects.
- [Route 53 failover record TTL](https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/resource-record-sets-values-failover.html): health-check failover is DNS-based and TTL affects how quickly clients use the changed answer.
- [DynamoDB Global Tables](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/GlobalTables.html): understand asynchronous replication and conflict resolution.
- [AWS Resilience Hub](https://docs.aws.amazon.com/resilience-hub/latest/userguide/what-is.html) and [ARC](https://docs.aws.amazon.com/r53recovery/latest/dg/what-is.html): assessment and recovery controls support, but do not replace, tested procedures.
