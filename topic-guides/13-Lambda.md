# Section 13: Lambda

## The idea

Imagine a contractor who **materializes on your doorstep the instant the doorbell rings**, does exactly one job, vanishes — and bills you only for the minutes he existed. No salary, no idle time, no office. Ring the bell a thousand times at once? A thousand contractors materialize in parallel. **That's Lambda: code without a computer.**

Spell it out: Lambda is **serverless compute**. You upload a **function** (your code), tell AWS what **event** triggers it (an S3 upload, an API call, a schedule), and AWS runs it — provisioning, scaling, and patching invisible to you. For on-demand execution, you pay per request and execution duration, and Lambda scales automatically. Provisioned Concurrency and other features can add charges even while invocation traffic is low or absent. This is *event-driven* architecture: things happen, code reacts. Design handlers to be **idempotent** because retries and duplicate delivery can occur, especially for asynchronous and queue/stream integrations.

### Hard limits — where half the traps live

| Limit | Value |
|---|---|
| **Max execution time** | **15 MINUTES** |
| Memory | **128 MB – 10 GB** |
| CPU | **scales WITH memory** (no separate CPU knob) |
| Ephemeral `/tmp` storage | **512 MB – 10 GB** |
| Deployment package | **50 MB zipped for direct upload / 250 MB unzipped** (use S3 for larger zipped uploads) |
| Container image | up to **10 GB uncompressed** |
| Default concurrency per region | **1,000** (raisable) |

**THE trap:** *"a 2-hour video processing job"* → standard Lambda invocations have a **15-minute ceiling**. Use **AWS Batch** or **ECS/Fargate**, or Step Functions if the work can be split into bounded steps. **Nuance:** Lambda Managed Instances support up to 90 minutes for asynchronous and event-source-mapping invocations (with documented exceptions); check the invocation model and exam context.

**THE trap (the counterintuitive favorite):** *"CPU-bound Lambda function is slow — how to speed it up?"* → **increase the memory**. There's no CPU setting; **more memory = more CPU**. It reads like a wrong answer. It's the right one.

### Three ways a Lambda gets invoked

Think of how mail reaches you: someone **hands it to you and waits** for a reply, someone **drops it through the slot** and leaves, or **you walk to the PO box** and collect a batch.

1. **Synchronous** (hand-delivered): the caller **waits** for the result. Classic: **API Gateway** → Lambda. Errors go straight back to the caller.
2. **Asynchronous** (through the slot): the source **PUSHES** the event and walks away — **S3, SNS, EventBridge**. For function errors, Lambda retries twice by default; throttling and system errors can be retried for up to six hours by default. Events that fail all attempts or expire are discarded unless you configure a **DLQ or on-failure destination**. **THE trap:** *"retain failed asynchronous events"* → configure a **DLQ / on-failure destination** and set retry/age behavior for the workload.
3. **Event Source Mapping** (PO box): for **SQS, Kinesis, and DynamoDB Streams**, the source doesn't knock — **Lambda PULLS**, polling the stream/queue and grabbing records **in batches**. Failed batches are retried; without partial batch response handling, a failed record can cause the whole batch to be retried. For SQS, enable **partial batch responses** to retry only failed messages, set the queue visibility timeout to at least six times the function timeout, and configure a **redrive policy/DLQ** if exhausted messages must be retained. Stream sources such as Kinesis and DynamoDB Streams have their own retry, checkpoint, and failure-destination settings. Push vs pull: knockers (S3/SNS/EventBridge) vs buckets you must visit (SQS/Kinesis/Streams).

### Cold starts and the two "concurrencies"

First invocation after idle, AWS must materialize the contractor — load runtime + code. That pause is a **cold start**, and it shows up as *"sporadic latency spikes after periods of inactivity."*

Two similarly-named settings, opposite jobs — hook: **P = Pre-initialized, R = Restricted**:

- **Provisioned Concurrency** = **Pre-initialized** environments kept ready for the configured capacity → reduces cold-start latency for requests served by that capacity. It has an additional charge; bursts beyond it can use standard concurrency and may cold start.
- **Reserved Concurrency** = a **Restricted cap** on how many copies can run at once → **protects downstream systems** (e.g., a fragile legacy database that dies past 50 connections).

### Lambda in a VPC

By default Lambda is not attached to your VPC and cannot reach private VPC resources. Attach it to private subnets to reach private RDS and other VPC resources. Internet access then depends on your VPC routes and controls: for IPv4 internet egress, route through a **NAT Gateway**; use **VPC endpoints** for supported AWS services when private connectivity is preferred. VPC attachment alone does not provide internet access.

When **Lambda talks to RDS/Aurora**, a connection pooler can protect the database from connection churn and bursts. **RDS Proxy** is a common fit for supported engines; also size concurrency, use timeouts, and handle connection failures. It is not mandatory for every Lambda + database design.

### Odds and ends the exam sprinkles in

- **Execution role**: the **IAM role attached to the function** IS its permissions. "Lambda can't write to DynamoDB" → fix the execution role.
- **Layers**: package **shared libraries/dependencies** once, reuse across functions.
- **Container images**: deploy Lambda as a container up to **10 GB** — the answer when dependencies blow past the 250 MB zip limit.
- **Environment variables**: non-secret configuration outside code. For credentials and other secrets, prefer **Secrets Manager** or **Parameter Store SecureString** with least-privilege access; KMS encryption alone does not provide secret rotation or retrieval controls.
- **EventBridge Scheduler → Lambda** = the recommended serverless cron for new schedules. Scheduled EventBridge rules are a legacy feature.

### Code at the edge: Lambda@Edge vs CloudFront Functions

Both run code at CloudFront edge locations; the split is muscle vs speed:

| | **Lambda@Edge** | **CloudFront Functions** |
|---|---|---|
| Runtime | Supported Node.js/Python runtimes; up to 5 seconds for viewer events and 30 seconds for origin events | JavaScript, **sub-millisecond** |
| **Network calls** | **YES** | **NO** |
| Hooks | **viewer + origin** request/response | Lightweight viewer events only; no origin events |
| Cost | Higher per-invocation cost | Lower-cost option for lightweight edge logic; compare current pricing |
| Use | **JWT/auth validation, origin selection**, real logic | **header manipulation, URL rewrites/redirects** — trivial tweaks at massive scale |

Rule: *needs external calls or real logic* → **Lambda@Edge**; *trivial header/URL tweak on every request* → **CloudFront Functions**.

## Current AWS references

- [Lambda quotas and deployment limits](https://docs.aws.amazon.com/lambda/latest/dg/gettingstarted-limits.html)
- [Lambda Managed Instances timeout exception](https://docs.aws.amazon.com/lambda/latest/dg/lambda-managed-instances-best-practices.html)
- [Asynchronous invocation retries and error handling](https://docs.aws.amazon.com/lambda/latest/dg/invocation-async-error-handling.html)
- [SQS event source mapping configuration](https://docs.aws.amazon.com/lambda/latest/dg/services-sqs-configure.html)
- [Lambda concurrency and Provisioned Concurrency](https://docs.aws.amazon.com/lambda/latest/dg/lambda-concurrency.html)
- [Lambda and VPC networking](https://docs.aws.amazon.com/lambda/latest/dg/configuration-vpc.html)
- [Lambda@Edge events and limits](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/lambda-cloudfront-trigger-events.html)

## Question patterns

> *"90-minute video transcoding job — can it run on a standard Lambda invocation?"* → **No — AWS Batch / Fargate** (15-minute limit; split into bounded workflow steps if appropriate)
> *"Generate a thumbnail whenever an image lands in S3"* → **S3 event notification → Lambda** (the canonical async trigger)
> *"API is fast normally but has latency spikes after idle periods"* → **Provisioned Concurrency** (pre-initialized capacity reduces cold starts; bursts beyond it may cold start)
> *"Lambda scaling overwhelms a legacy database that handles only 50 connections"* → **Reserved Concurrency** cap (Restricted) — and mention **RDS Proxy**
> *"Lambda must query an RDS database in a private subnet"* → **attach Lambda to the VPC + RDS Proxy** (add NAT if it still needs internet)
> *"CPU-intensive function is too slow"* → **increase memory** (CPU scales with memory — the counterintuitive one)
> *"Run a cleanup script every night at 2 AM, no servers"* → **EventBridge Scheduler → Lambda** (recommended for new schedules)
> *"Validate JWT tokens / call an external auth service at the edge"* → **Lambda@Edge** (network calls allowed; CF Functions can't)
> *"Rewrite URLs or add security headers on millions of requests, cheapest"* → **CloudFront Functions** (sub-ms, lower cost, no network)
> *"Retain failed asynchronous invocations"* → configure a **DLQ or on-failure destination** (function errors retry twice by default; throttles/system errors retry up to 6 hours by default)
> *"Lambda should process SQS messages"* → **Event Source Mapping** (Lambda pulls batches; set visibility timeout ≥ 6× function timeout, use partial batch responses when appropriate, and configure a source-queue DLQ/redrive policy)

## Pocket card

| Keyword | Answer |
|---|---|
| Standard Lambda job > 15 minutes | Batch / Fargate (Managed Instances have a documented 90-minute async/event-source-mapping exception) |
| Divisible into <15-min steps | Step Functions |
| CPU-bound slow function | Increase memory |
| Cold start latency | Provisioned Concurrency (pre-initialized capacity) |
| Protect downstream / cap invocations | Reserved Concurrency (Restricted) |
| Lambda + bursty RDS/Aurora connections | Consider RDS Proxy (+ VPC config); verify engine support and tune concurrency |
| Lambda needs private VPC access and internet egress | Private subnet route through NAT Gateway; use VPC endpoints for supported AWS services |
| Async failures/expiry | Configure DLQ or on-failure destination; tune retry attempts and event age |
| SQS / Kinesis / DDB Streams | Event Source Mapping (Lambda polls and batches; retry behavior depends on source) |
| S3 / SNS / EventBridge | Async push; function errors retry twice by default, system/throttle errors retry up to 6h |
| Serverless cron (new schedules) | EventBridge Scheduler → Lambda |
| Shared dependencies | Layers |
| Deps > 250 MB | Container image (10 GB) |
| Function permissions | Execution role; least privilege |
| Retry-safe event processing | Idempotent handler; duplicates/retries are possible |
| Edge + network calls / JWT | Lambda@Edge |
| Edge header/URL tweak, cheapest | CloudFront Functions |
| Max runtime / memory / account concurrency | 15 min / 10 GB / account-specific quota (often 1,000 default) |

Lambda is the glue in many serverless designs — for example, API Gateway → Lambda → DynamoDB. Keep invocation mode, retry behavior, and idempotency tied to the source integration.
