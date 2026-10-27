# Section 18: EventBridge & Step Functions

## The idea

Modern AWS apps are event-driven: something happens somewhere ("an order was placed", "it's 2 AM", "a Zendesk ticket was created"), and something else needs to react. Event routing and workflow orchestration solve different problems; match the service to the required delivery model.

Picture a **railway control room**. **EventBridge** is the switchboard operator: trains (events) roll in from every direction — AWS services, outside SaaS companies, your own apps — and the operator reads each train's manifest and routes it down the right track to the right destination. **Step Functions** is the station master with a clipboard: it doesn't route random trains, it runs one *planned journey* from start to finish — "stop here, wait there, if the signal is red take the branch line, retry the crossing three times" — and writes down every step in a logbook.

**EventBridge** evolved from CloudWatch Events. Its default and Custom Event Bus - Classic use **rules and targets**; the newer **Custom Event Bus** uses **subscribers** and retains events. **EventBridge Pipes** connects one source to one target with optional filtering and enrichment. **Step Functions** is a workflow orchestrator: an Amazon States Language state machine coordinates tasks and branching step by step.

## EventBridge: event buses, Pipes, and schedules

For the default or Custom Event Bus - Classic, the common flow is source → bus → matching rule → target. EventBridge also offers a newer Custom Event Bus and Pipes, described below.

```
 SOURCES                    BUS + RULES                 TARGETS
┌──────────────┐          ┌──────────────┐          ┌──────────────┐
│ AWS services │──event──▶│  Event bus   │──match──▶│ Lambda       │
│ SaaS partners│          │  Rule: does  │          │ SQS / SNS    │
│ (Zendesk,    │          │  the event   │          │ Step Functions│
│  Datadog...) │          │  pattern     │          │ Kinesis      │
│ Custom apps  │          │  match?      │          │ Other targets │
└──────────────┘          └──────────────┘          └──────────────┘
```

- **Sources**: many AWS services emit events ("EC2 instance state changed to stopped"), **SaaS partners** like Zendesk, Datadog, Auth0, Shopify deliver events straight onto a **partner event bus**, and your own apps can publish custom events. Default/Classic bus producers use `PutEvents`; the newer Custom Event Bus has its own publishing API and supports formats such as CloudEvents.
- **Rules** on the default/Classic bus use event patterns to match fields in the event JSON, including nested fields and comparison operators. SNS subscriptions can also filter on message attributes or JSON message bodies; EventBridge is especially useful for routing event envelopes from AWS services and SaaS sources across many targets.
- **Targets**: rules on the default/Classic bus can send to multiple targets (up to five per rule). The newer Custom Event Bus uses one target per subscriber, so create one subscriber for each consumer/target.

Extra features the exam pokes at:

- **EventBridge Scheduler = recommended serverless cron for new schedules.** Use cron or rate expressions, including one-time schedules and flexible delivery windows. Scheduled rules still work but are a legacy feature. **No EC2 instance running crontab** is needed.
- **Retention and replay**: Classic event buses can use an **archive** with a retention period; replay sends archived events back to the source bus. The newer **Custom Event Bus** retains events directly (24 hours by default, configurable up to one year) and lets a subscriber start from a point in retained history. It also supports ordered delivery, content-based deduplication, event-bus sharing, and open event formats; as of October 2026 it is available in a limited set of Regions, so check regional support.
- **Schema registry**: EventBridge discovers event structures and generates code bindings, so developers know what fields to expect.
- **Cross-account routing**: Classic buses can forward events to another bus with the required resource policy/permissions. The newer Custom Event Bus can be shared across accounts with AWS RAM.
- **Delivery failures**: retry defaults depend on the EventBridge resource. Default/Classic rule targets retry for up to 24 hours and 185 attempts by default; the newer Custom Event Bus subscriber defaults are 5 attempts or 300 seconds. Without a configured **DLQ**, exhausted events can be dropped. Tune retry age/count and configure a DLQ when failed delivery must be retained.

**THE trap: EventBridge vs SNS.** Both "send events to targets", so exams bait you. **EventBridge buses** = event routing from AWS, SaaS, and custom sources, with rules or subscribers, retention/replay options, and cross-account patterns. **SNS** = topic-based push fan-out (including mobile push, SMS, email, and service endpoints); SNS subscriptions can also filter messages. These can be combined when a design needs both. "Route events from AWS/SaaS sources to multiple systems" → EventBridge. "Publish to a topic and push to subscribers" → SNS.

## Step Functions: the workflow orchestrator

A **state machine** is your flowchart; each box is a **state**:

| State | What it does | Exam cue |
|---|---|---|
| **Task** | Do work (invoke Lambda, ECS, DynamoDB, etc.) | the worker step |
| **Choice** | If/else branching | "different path based on result" |
| **Wait** | Pause for time or until a timestamp | "wait 3 days then..." |
| **Parallel** | Run branches at the same time | "simultaneously" |
| **Map** | For-each over a dataset; Inline or Distributed mode | "process each item"; Distributed Map for large datasets/high concurrency |
| **Retry/Catch** | **Exponential backoff retries built in** | "retry with backoff **without custom code**" |

The Retry state can apply retry counts, intervals, backoff rates, and error matching in the workflow definition, without writing retry-loop code. For Map state, Inline supports up to 40 concurrent iterations and counts history in the parent execution; Distributed Map reads supported S3 datasets, runs up to 10,000 child workflows in parallel, and is available with Standard workflows. Standard executions also have a 25,000-event history limit, so use Distributed Map or split work before reaching it.

Use **Step Functions** when a multi-step process needs branching, waits, retries, task coordination, or inspectable execution history, especially when the overall workflow runs longer than one Lambda invocation. Direct Lambda-to-Lambda calls can still suit simple synchronous cases, but they leave coordination and retry handling to application code. You get a visual workflow and configurable per-step retry. Standard history is retained for 90 days; CloudWatch Logs and other storage incur separate charges. External side effects may still need idempotency, especially when a task is retried after an ambiguous failure.

**Standard vs Express workflows** — memorize this table:

| | **Standard** | **Express** |
|---|---|---|
| Max duration | **1 YEAR** | **5 minutes** |
| Pricing | per **state transition** | per execution/duration (cheaper at volume) |
| Execution history | Recorded by Step Functions; available for 90 days after completion | Not stored by Step Functions; configure CloudWatch Logs for execution details (logging is best-effort and billed) |
| Fit | long-running, **human approval**, audit-heavy | **high-volume, short** (IoT ingestion, streaming) |

"Workflow includes a **human approval step**" or "runs for days" → **Standard**. Choose **Express** for high-volume work that finishes within five minutes and fits its delivery semantics. Asynchronous Express is at-least-once; synchronous Express is at-most-once. Add idempotency where duplicate side effects are possible.

## EventBridge Pipes

Use **EventBridge Pipes** for a point-to-point integration from one supported source (for example, SQS, Kinesis, or DynamoDB Streams) to one target, with optional filtering and enrichment. Use an event bus when events need many-to-many routing. Pipes preserve source ordering when the source provides ordered events.

## Current AWS references

- [SNS message filtering](https://docs.aws.amazon.com/sns/latest/dg/sns-message-filtering.html)
- [EventBridge bus types and migration](https://docs.aws.amazon.com/eventbridge/latest/userguide/eb-custom-bus.html)
- [EventBridge Pipes](https://docs.aws.amazon.com/eventbridge/latest/userguide/eb-pipes.html)
- [EventBridge retry policies and DLQs](https://docs.aws.amazon.com/eventbridge/latest/userguide/eb-rule-retry-policy.html)
- [EventBridge archives and replay](https://docs.aws.amazon.com/eventbridge/latest/userguide/eb-archive.html)
- [EventBridge Scheduler](https://docs.aws.amazon.com/eventbridge/latest/userguide/using-eventbridge-scheduler.html)
- [Step Functions workflow types](https://docs.aws.amazon.com/step-functions/latest/dg/choosing-workflow-type.html)
- [Step Functions Map state](https://docs.aws.amazon.com/step-functions/latest/dg/state-map.html)
- [Step Functions execution history and logging](https://docs.aws.amazon.com/step-functions/latest/dg/concepts-view-execution-details.html)

## Question patterns

> *"Run a cleanup Lambda every night at 2 AM without managing servers."* → **EventBridge Scheduler → Lambda** (recommended for new schedules; no EC2 crontab).

> *"Ingest events from Zendesk/Datadog into AWS and route them to Lambda."* → **EventBridge partner event bus** (a direct integration pattern for supported SaaS providers).

> *"Order workflow needs retries, error handling, and a manual approval step that may take days."* → **Step Functions Standard** (up to 1 year + human-in-the-loop).

> *"Multi-step data pipeline of Lambdas exceeds 15 minutes end to end."* → **Step Functions** (orchestrate, don't chain — Lambda's 15-min cap is per function, the workflow can run far longer).

> *"Process each item in an array of records as a separate step."* → **Map state** (Inline handles arrays with up to 40 concurrent iterations; Distributed Map handles large/S3 datasets and up to 10,000 parallel child workflows).

> *"Need inspectable input/output history for workflow steps"* → **Step Functions Standard** (history is available for 90 days; store records separately for longer audit retention).

> *"Route only events where a specific JSON field matches a value, to different targets."* → **EventBridge rule with content-based filtering**.

> *"High-volume workflow completes in under five minutes"* → **Step Functions Express** when its execution semantics fit (async is at-least-once; sync is at-most-once).

> *"Reprocess retained events after fixing a bug."* → **EventBridge archive + replay** on a default/Classic bus, or a subscriber starting from retained history on the newer Custom Event Bus.

> *"Retry a failing step with exponential backoff, no custom retry code."* → **Step Functions Retry** (built into the state definition).

## Pocket card

| Keyword | Answer |
|---|---|
| Serverless cron / "nightly job" (new schedule) | EventBridge Scheduler |
| SaaS events (Zendesk, Datadog) | EventBridge partner event bus |
| Content-based event filtering | EventBridge rule |
| Replay past events | Default/Classic: archive + replay; newer Custom Event Bus: subscriber starts from retained history |
| Cross-account event routing | EventBridge cross-account bus |
| Huge fan-out push / SMS / mobile | SNS (not EventBridge) |
| Multi-step workflow, retries, audit | Step Functions |
| Workflow > 15 min | Step Functions (not Lambda chain) |
| Human approval / up to 1 year | Standard workflow |
| High-volume short workflow / ≤ 5 min | Express (async at-least-once; sync at-most-once; make side effects retry-safe) |
| For-each over items | Map state; Inline up to 40 concurrent iterations, Distributed Map for large/S3 datasets and high concurrency |
| Branching logic | Choice state |
| Backoff retries, no code | Step Functions Retry; EventBridge target retries + DLQ for failed delivery |

EventBridge decides *which* work should happen when an event arrives; Step Functions makes sure multi-step work *finishes correctly* — and next we meet the services that watch everything else: CloudWatch, CloudTrail, and Config.
