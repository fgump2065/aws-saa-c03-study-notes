# Section 36: Classic Traps & Must-Know Combos

## The idea

The SAA-C03 isn't trying to see if you've *heard* of services — it's checking whether you know where the **tripwires** are. Think of this section as the **map of the minefield**: every trap below is a wrong answer that *sounds* right and appears on the exam over and over, paired with the truth that defuses it. Walk this list twice before exam day and you'll feel the wires before you step on them.

## The greatest-hits trap list

| THE trap | The truth |
|---|---|
| "Read from a standard RDS Multi-AZ DB instance standby to offload queries" | **NO** — that standby cannot serve reads; use a read replica. A **Multi-AZ DB cluster** is different: it has two readable standbys and a reader endpoint |
| "CNAME record at the zone apex (example.com)" | CNAMEs can't sit at the apex — use an **Alias record** |
| "Add a deny rule to the security group" | Security groups have **no deny rules** (allow-only, stateful) — deny lives in **NACLs** |
| "Private subnet reaches S3 via NAT Gateway" | Works but incurs NAT processing/data costs — an **S3 Gateway VPC Endpoint** avoids NAT for S3 traffic and has no endpoint hourly/data-processing charge (ordinary service/data transfer charges can still apply) |
| "Run a standard 20-minute job in one Lambda invocation" | Standard Lambda invocation caps at **15 minutes** — use ECS/Fargate, AWS Batch, or another long-running compute service; Step Functions can orchestrate work but does not extend a Lambda invocation |
| "Mount EFS on Windows instances" | EFS is Linux-only — Windows shared storage = **FSx for Windows File Server** |
| "Snowball imports directly into Glacier" | No — legacy Snowball import lands in **S3**, then a **lifecycle policy** transitions objects. Snowball Edge is existing-customers-only; new customers should evaluate current transfer alternatives |
| "A↔B and B↔C peering lets A reach C" | Peering is **non-transitive** — need **Transit Gateway** (or direct A↔C peering) |
| "Encrypt the existing unencrypted RDS/EBS in place" | Impossible in place — **snapshot → copy snapshot with encryption → restore** |
| "FIPS Level 3 means CloudHSM" | Incorrect: standard KMS keys use FIPS 140-3 Level 3 validated HSMs; choose CloudHSM for dedicated customer-controlled HSM requirements |
| "Shield Standard stops layer-7 application attacks" | Shield Standard provides automatic L3/L4 DDoS protection; use **AWS WAF** for layer-7 filtering and consider Shield Advanced for enhanced DDoS protection/response |
| "Apply an SCP to restrict the management account" | SCPs **never affect the management account** |
| "Replay DynamoDB Streams data from last month" | DynamoDB Streams keep **24 hours** — use a durable archive or **Kinesis Data Streams** for a separately retained stream (Kinesis retention is configurable up to 365 days) |
| "Give the ALB a static IP" | ALBs have no static IPs — **NLB** has static/Elastic IPs (or NLB in front of ALB) |
| "Add an LSI to the existing DynamoDB table" | **LSIs only at table creation** — after creation, add a **GSI** |
| "Accelerate UDP traffic with CloudFront" | CloudFront is HTTP(S) only — UDP/TCP acceleration = **Global Accelerator** |
| "Parameter Store rotates the DB password automatically" | No native rotation — automatic rotation = **Secrets Manager** |
| "One NAT Gateway serves all AZs, highly available" | AZ failure kills it — deploy **one NAT Gateway per AZ** |
| "SNS alone guarantees consumers never miss messages" | Delivery retries vary by protocol; use **SNS → SQS** for a durable consumer backlog, and a subscription DLQ for failed deliveries |
| "Direct Connect is encrypted because it's private" | DX is not encrypted by default; use **MACsec** for supported link encryption or an **IPsec VPN overlay** for IP encryption |

Additional traps to keep distinct:

| Confusion | Correct distinction |
|---|---|
| "RDS Multi-AZ" always means no readable standby | A traditional Multi-AZ DB **instance** standby is for failover; a Multi-AZ DB **cluster** has two readable standbys and a reader endpoint |
| "S3 CRR copies all old objects automatically" | CRR replicates eligible objects after configuration; use **S3 Batch Replication** to backfill existing objects |
| "SCP grants admin permissions" | SCP sets the maximum permissions for identities in member accounts; IAM still must grant the action |
| "DataSync and Storage Gateway are both migrations" | DataSync copies/synchronizes data; Storage Gateway provides ongoing hybrid access |
| "KMS multi-Region key is one global endpoint/policy" | Related keys share key material/ID, but each Region has its own regional key resource, policy, grants, and endpoint |

## Must-know combos (the exam's favorite Lego sets)

| Need | The combo |
|---|---|
| Serverless web app | **CloudFront + S3 (static) + API Gateway + Lambda + DynamoDB** |
| Reliable fan-out | **SNS → multiple SQS queues** (durable, each consumer own queue) |
| Global highly available DB | **Aurora Global Database** (SQL) / **DynamoDB Global Tables** (NoSQL) |
| Protect a web app | **CloudFront + WAF + Shield + ALB** |
| Real-time streaming pipeline | **Kinesis Data Streams → Lambda → DynamoDB/S3** |
| Analytics on data lake | **S3 + Glue (catalog/ETL) + Athena (query) + QuickSight (dashboards)** |
| Migration toolkit | **DataSync (files) + DMS (databases) + DX/Snow family (transport)** |
| DR stack | **Route 53 failover + Aurora Global + S3 CRR** |
| App authentication | **Cognito User Pools (login) + Identity Pools (AWS credentials)** |

## Exam technique (the meta-game)

- **Read the last sentence first** — that's where the actual question and qualifier live; the story above it is scenery.
- **Eliminate two** — almost every question has two obviously wrong answers. Kill them, then compare the survivors.
- **The qualifier decides** between two working answers: **cost** → cheapest that still works; **least operational overhead** → most managed/serverless; **highly available** → Multi-AZ; **survive region failure** → multi-region.
- **~2 minutes per question** (130 min, 65 questions). Stuck at 90 seconds? **Flag it and move on** — later questions often jog your memory.
- **Answer everything.** No penalty for wrong answers; a guess beats a blank.

## Question patterns

> *"Route example.com (apex) to an ALB"* → **Alias record** (CNAME illegal at apex)

> *"Block a specific malicious IP address"* → **NACL deny rule** (security groups can't deny)

> *"Private subnet needs S3 access at no cost"* → **Gateway VPC Endpoint** (NAT Gateway is the paid decoy)

> *"Encrypt an existing unencrypted RDS instance"* → **Snapshot → encrypted copy → restore** ("enable encryption" checkbox doesn't exist)

> *"Fan out orders to inventory, billing, shipping — none may be lost"* → **SNS topic → three SQS queues** (durability per consumer)

> *"Static IPs required by the firewall team for the load balancer"* → **Network Load Balancer** (ALB has none)

> *"Improve performance AND static IPs for global TCP/UDP app"* → **Global Accelerator** (CloudFront can't do UDP)

> *"Rotate database credentials automatically every 30 days"* → **Secrets Manager** (Parameter Store is the decoy)

## Pocket card

| Keyword | Answer |
|---|---|
| Apex domain | Alias record |
| Deny traffic | NACL (never SG) |
| Free S3 access from VPC | Gateway Endpoint |
| >15 minutes | Not Lambda (Fargate/Batch) |
| Windows file share | FSx for Windows |
| Transitive routing | Transit Gateway |
| Encrypt existing volume/DB | Snapshot dance |
| FIPS 140-3 Level 3 only | Standard AWS KMS keys; CloudHSM if dedicated HSM control is required |
| Static IP load balancer | NLB |
| UDP acceleration | Global Accelerator |
| Auto-rotation | Secrets Manager |
| HA NAT | One per AZ |
| Durable fan-out | SNS → SQS |
| Encrypt DX link where supported | MACsec |
| IPsec over DX | Site-to-Site VPN overlay |

## Authoritative references for facts with changing limits

- [Lambda quotas](https://docs.aws.amazon.com/lambda/latest/dg/gettingstarted-limits.html): standard function timeout is 900 seconds; special Lambda Managed Instances invocation modes have limited exceptions.
- [DynamoDB Streams retention](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/Streams.html) and [Kinesis Data Streams retention](https://docs.aws.amazon.com/streams/latest/dev/kinesis-extended-retention.html): 24-hour DynamoDB Streams lifetime versus configurable Kinesis retention up to 365 days.
- [RDS Multi-AZ DB cluster endpoints](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/multi-az-db-clusters-concepts-connection-management.html): reader endpoint routes to readable standby instances.
- [S3 Batch Replication](https://docs.aws.amazon.com/AmazonS3/latest/userguide/s3-batch-replication-batch.html): backfill objects that existed before live replication configuration.

Traps mapped, combos memorized — one last sweep remains: the small-but-tested gap-fill services that each show up for one or two easy points.


