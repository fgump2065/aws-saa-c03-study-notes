# Section 17: SQS, SNS & Kinesis — the messaging block

## The idea

These services appear in many architecture patterns, so let's build the selection logic from zero.

Imagine your web tier calls your order processor **directly**:

```
[Web server] --(sync call)--> [Order processor]
```

Three ways this hurts you:
1. **The spinner**: processor is slow → the customer stares at a loading wheel.
2. **Lost orders**: processor crashes mid-call → the order evaporates.
3. **Drowning**: Black Friday spike → processor gets 100x traffic and falls over.

Now put a **buffer** in between:

```
[Web server] --> [ QUEUE:  msg | msg | msg ] --> [Order processor]
   (instant "OK!")    (holds messages for the configured retention period)        (works at its own pace)
```

A queue lets the web tier acknowledge after the message is accepted, retains the message until it is deleted or expires, and absorbs bursts so workers can process at their own pace. Producers and consumers still need retry/error handling, and queue retention is finite. This is **decoupling**, and the vivid analogy for the whole section: SQS is a **mailbox** (messages wait until consumers retrieve and delete them), SNS is a **megaphone** (asynchronous fan-out; delivery retries depend on endpoint protocol, and subscriptions can have DLQs), and Kinesis is a **river** (multiple consumers can read retained records and replay within the retention window). EventBridge is a better fit when events need content-based rule routing across AWS services; see Section 18.

## SQS — the mailbox (queue, PULL, usually one consumer at a time)

**SQS (Simple Queue Service)**: producers put messages in; consumers **pull** them out. After a consumer receives a message, the visibility timeout normally hides it from other consumers while it is processed. SQS standard queues are at-least-once: duplicates can still occur, so consumers should be idempotent. Receiving is not the same as deleting the message.

**Visibility timeout** — the mechanic the exam adores:
- When a worker reads a message, it is **hidden, not deleted** (default **30 seconds**).
- Worker finishes → explicitly deletes it. Worker **crashes** → timeout expires → message **reappears** for another worker. That's your built-in retry.
- **THE trap: "messages are being processed twice."** A short visibility timeout can make a message visible while the first worker is still processing it; at-least-once delivery can also produce duplicates independently. Set a timeout appropriate to processing time, extend it with `ChangeMessageVisibility` if needed, and make processing idempotent. The visibility timeout cannot exceed **12 hours from the first receive**; use Step Functions or break up work that needs longer.

More SQS facts:
- **DLQ (Dead-Letter Queue)**: a "poison message" that keeps failing gets moved to a side queue after **MaxReceiveCount** attempts — inspect failures without clogging the main queue.
- **Long polling** (up to **20 seconds**): consumer waits for messages instead of hammering empty-poll requests. "Reduce cost / empty responses from polling" → **long polling**.
- **Maximum message size: 1 MiB.** For larger payloads, use an S3-backed extended client or store the object in S3 and send a pointer.
- **Retention: 4 days default, 14 days max.** Not a database — collect your mail.
- **Standard vs FIFO**:

| | Standard | FIFO |
|---|---|---|
| Throughput | Nearly unlimited | Lower default throughput than Standard; high-throughput FIFO is available and quotas vary by Region/configuration |
| Delivery / deduplication | At-least-once (duplicates possible) | Deduplicates producer sends within a 5-minute window; consumers should still be idempotent because redelivery/duplicate processing can occur |
| Order | Best-effort | **Strict order within each MessageGroupId**; different groups can progress in parallel |
| Trigger | Default choice | "Order matters" / "no duplicates" |

- **Worker scaling**: use CloudWatch queue metrics such as `ApproximateNumberOfMessagesVisible`; a backlog-per-worker metric is often more useful than raw queue depth when sizing an Auto Scaling group.

## SNS — the megaphone (PUSH, asynchronous one → MANY)

**SNS (Simple Notification Service)**: publish one message to a **topic**, and SNS asynchronously fans it out to its **subscribers** — **Lambda, SQS, HTTP endpoints, email, SMS, mobile push**.

SNS is a **push notification service**, not a general-purpose durable message store. Delivery retries depend on the endpoint protocol; AWS-managed SQS/Lambda endpoints have extensive retries, while other protocols have different retry windows. Attach a subscription DLQ to retain undeliverable messages. **Message filtering** lets each subscriber receive only messages matching a policy (e.g., billing gets only `order_type: refund`).

**THE fan-out pattern** — the exam's darling:

```
                        +--> [SQS: analytics queue] --> analytics workers
[Order service] --> [SNS topic]
                        +--> [SQS: fulfillment queue] --> fulfillment workers
                        +--> [SQS: fraud queue]      --> fraud checker
```

SNS → **multiple SQS queues**. Why not SNS alone? **Durability**: if the fraud service is down for an hour, its **queue holds the messages** until it recovers. For consumers that need a durable backlog and independent processing pace, fan out to **SQS queues**. An SNS subscription DLQ captures messages SNS could not deliver to that endpoint; an SQS queue DLQ captures messages delivered to a queue but repeatedly failing consumer processing.

## Kinesis Data Streams — the river

**Real-time streaming** with two superpowers SQS simply lacks:
1. **MULTIPLE consumers read the SAME data** (in SQS, one worker takes the message and it's gone; in the river, everyone on the bank sees the same water).
2. **REPLAY**: data is retained (**24 hours default, up to 365 days**) — rewind and reprocess.

A **shard** supports up to **1 MB/s or 1,000 records/s of writes** and **2 MB/s of reads**. With standard polling, consumers share the per-shard read throughput; **Enhanced Fan-Out** gives each registered consumer a dedicated read path of up to 2 MB/s per shard. Ordering is by partition key within a shard. **Provisioned** mode requires shard-count management; **on-demand** mode automatically adjusts capacity, but abrupt growth beyond twice the prior peak can throttle temporarily, and a hot partition key can still exceed per-shard limits. Use retries and choose partition keys that distribute traffic.

Kinesis's kill-shots vs SQS: **"reprocess yesterday's data"** or **"two applications must read the same stream"** → Kinesis Data Streams, never SQS.

## Amazon Data Firehose (formerly Kinesis Data Firehose) — the delivery truck

Streams is a river; **Amazon Data Firehose** is a fully managed delivery service that buffers to a configurable size/time threshold and delivers to destinations such as **S3, Redshift, OpenSearch, Splunk, Apache Iceberg tables, and supported HTTP endpoints** (plus optional **Lambda transformation** en route). Delivery latency depends on destination and buffer settings; 60 seconds is a common default, not a universal guarantee.

Trigger phrase: **"deliver streaming data into S3 or another supported destination with the LEAST operational effort"** → **Amazon Data Firehose** (formerly Kinesis Data Firehose). If the answer needs custom consumers or replay → Streams.

## Amazon MQ — the lift-and-shift broker

For an existing app tied to a broker engine/protocol, evaluate **Amazon MQ** (ActiveMQ or RabbitMQ) and confirm the exact engine version, protocol, client, and broker features. ActiveMQ supports AMQP, MQTT, OpenWire, STOMP, and WebSocket variants. Amazon MQ RabbitMQ supports a narrower, engine-version-dependent set of protocols (including AMQP 0-9-1 and, on supported versions, AMQP 1.0); do not assume every RabbitMQ plugin or protocol is available. Migration may still require changes.

## Four-way decision table

| Service | Model | Consumers | Storage/Replay | Pick when |
|---|---|---|---|---|
| **SQS** | Queue, PULL | Normally one consumer per received message at a time; duplicates possible | 4–14 days, no replay after delete | Decouple, buffer spikes, work distribution |
| **SNS** | Pub/sub, PUSH | MANY subscribers; asynchronous delivery | No pullable backlog/replay; protocol retries and subscription DLQ available | Notify many systems asynchronously (fan out to SQS for durable consumer backlog) |
| **Kinesis Streams** | Stream (river) | MANY read SAME data | 24h–365d, **replayable** | Real-time analytics, multiple readers, reprocessing |
| **Amazon Data Firehose** (formerly Kinesis Data Firehose) | Managed delivery pipe | Supported destinations | Configurable, destination-specific buffering | Deliver to S3/Redshift/OpenSearch/Splunk/Iceberg/HTTP with low operations |
| **Amazon MQ** | Traditional broker | Protocol/engine dependent | Broker semantics | Existing ActiveMQ/RabbitMQ compatibility; verify engine protocol support |

## Current AWS references

- [SQS visibility timeout](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-visibility-timeout.html)
- [SQS quotas and message size](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/quotas-messages.html)
- [SQS FIFO queues and deduplication](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-fifo-queues.html)
- [SNS delivery retries](https://docs.aws.amazon.com/sns/latest/dg/sns-message-delivery-retries.html)
- [SNS subscription DLQs](https://docs.aws.amazon.com/sns/latest/dg/sns-dead-letter-queues.html)
- [Kinesis shard limits and retention](https://docs.aws.amazon.com/streams/latest/dev/service-sizes-and-limits.html)
- [Kinesis capacity modes](https://docs.aws.amazon.com/streams/latest/dev/how-do-i-size-a-stream.html)
- [Kinesis Enhanced Fan-Out](https://docs.aws.amazon.com/streams/latest/dev/enhanced-consumers.html)
- [Amazon Data Firehose overview](https://docs.aws.amazon.com/firehose/latest/dev/what-is-this-service.html)
- [Amazon MQ supported protocols: ActiveMQ](https://docs.aws.amazon.com/amazon-mq/latest/developer-guide/working-with-activemq.html)
- [Amazon MQ supported protocols: RabbitMQ](https://docs.aws.amazon.com/amazon-mq/latest/developer-guide/rabbitmq-supported-protocols.html)

## Question patterns

> *"Web tier overwhelmed by traffic spikes; orders being lost"* → **SQS + Auto Scaling worker group** (queue buffers within its retention/capacity; scale workers on a suitable backlog metric)
> *"Messages must be processed in strict order and producer retries must not enqueue duplicate messages"* → **SQS FIFO** (order within each MessageGroupId + 5-minute send deduplication; make consumers idempotent because redelivery can still occur)
> *"One event must notify three downstream systems, and none may miss it even if temporarily down"* → **SNS fan-out to multiple SQS queues** (each queue buffers independently; subscription DLQ and queue-processing DLQ address different failures)
> *"Some SQS messages are being processed twice"* → Ensure visibility timeout covers processing, extend it if needed (12-hour maximum from first receive), and make the consumer idempotent
> *"Messages that repeatedly fail are blocking the queue"* → **Dead-Letter Queue with MaxReceiveCount** (quarantine poison messages)
> *"Clickstream analytics: two applications must consume the same real-time data, with ability to reprocess yesterday"* → **Kinesis Data Streams** (multiple consumers + replay = its two kill-shots)
> *"Deliver IoT telemetry into S3 with the least operational overhead"* → **Amazon Data Firehose** (formerly Kinesis Data Firehose; fully managed delivery and configurable buffering)
> *"Reduce cost of consumers polling an often-empty queue"* → **Long polling (20s)** (fewer empty receives)
> *"Migrate an existing ActiveMQ or RabbitMQ workload with compatible protocols"* → **Amazon MQ** (choose the matching broker engine; verify protocol/client compatibility)
> *"Message payload exceeds 1 MiB"* → **Use the SQS Extended Client Library or store it in S3 and send a pointer**
> *"Each subscriber should only receive certain message types from a topic"* → **SNS message filtering** (filter policy per subscription)

## Pocket card

| Keyword | Answer |
|---|---|
| Decouple / buffer spikes | SQS |
| Queue work distribution, PULL; at-least-once standard delivery | SQS |
| Processing outlasts visibility timeout | Tune/extend timeout (≤12h from first receive); idempotent consumer |
| Poison messages | DLQ + MaxReceiveCount |
| Empty-poll cost | Long polling (20s) |
| Strict per-group order + producer deduplication | FIFO (5-minute dedup window; idempotent consumer still needed) |
| Message > 1 MiB | S3 + pointer / Extended Client Library |
| Retention | 4 days default / 14 max |
| One → many, PUSH | SNS (no pullable consumer backlog; protocol retries and subscription DLQ are available) |
| Notify many, durably | SNS → multiple SQS (fan-out) |
| Multiple consumers, same data, replay | Kinesis Data Streams (24h–365d; provisioned/on-demand; enhanced fan-out) |
| Shard throughput | 1 MB/s or 1,000 records/s write; 2 MB/s shared read; Enhanced Fan-Out gets dedicated 2 MB/s per consumer/shard; order by partition key |
| Stream → managed delivery destination | Data Firehose (configurable destination-specific buffering; S3/Redshift/OpenSearch/Splunk/Iceberg/HTTP) |
| ActiveMQ / RabbitMQ broker compatibility | Amazon MQ (choose engine, check protocol support) |
| Workers scale on backlog | ASG + CloudWatch queue metric; use backlog per worker when appropriate |

Queues and streams improve resilience when a producer and consumer need independent scaling or failure handling, but choose retention, retries, DLQs, ordering, and idempotency deliberately.

