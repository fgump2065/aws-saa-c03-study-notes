# Section 19: CloudWatch, CloudTrail & AWS Config

## The idea

Three services all help observe AWS, and questions often swap them. Here is the practical split.

Picture a **hospital**. **CloudWatch** is the bank of bedside monitors: heart rate, blood pressure, alarms when a value crosses a line — "**how is the patient doing?**" **CloudTrail** is the visitor logbook at the front desk: who came in, what they did, when, from where — "**WHO did WHAT?**" **AWS Config** is the patient's medical chart: what the patient's state *was* at any point in history, and whether it matches the doctor's orders — "**what did it look like at time T, and is it compliant?**"

Spell it out: **CloudWatch** = performance and health (**metrics**, **logs**, **alarms**). **CloudTrail** = **API audit** — records supported AWS API activity, with management-event history available automatically and data events requiring explicit selection. **AWS Config** = **configuration history + compliance** — snapshots of your resources' settings over time, checked against rules.

Read the question's verb: *slow/high/alert* → CloudWatch. *Who/deleted/changed by whom* → CloudTrail. *What did it look like / is it compliant* → Config.

## CloudWatch — "how is it doing?"

**Metrics.** Numbers over time. EC2 sends **CPU and network metrics by default** — instance-store disk operations are reported where applicable, but attached EBS volume metrics are published by EBS at the volume level. **MEMORY and filesystem usage are NOT default metrics**. Install the **CloudWatch agent** to collect those guest OS metrics. This is a classic trap: "alert when instance memory exceeds 80%" → the answer involves the **agent + custom metric**, never a default metric.

**Alarms.** Watch a metric, cross a threshold, take action: notify **SNS**, trigger **Auto Scaling**, or run **EC2 actions** (stop/terminate/recover). **Composite alarms** combine several alarms with AND/OR to **reduce alert noise** — "too many alarms firing at once" → composite alarm.

**Logs.** Log **groups** (per app) contain log **streams** (per instance/container). Retention configurable **1 day to 10 years** (default: forever). Three power features:

- **Metric filters**: turn a log pattern into a metric — "**count ERROR lines** and alarm when > 100/min" → metric filter + alarm.
- **Logs Insights**: interactive log analysis. It supports **CloudWatch Logs Insights QL**, **OpenSearch PPL**, and **OpenSearch SQL**; choose the language supported by the query source.
- **Subscription filters**: stream log events near real time to **Kinesis Data Streams, Amazon Data Firehose, Lambda, or an OpenSearch Service destination** — "process or export logs as they arrive" → subscription filter.

**Dashboards** are **cross-region** — one pane of glass for a global app.

## CloudTrail — "WHO did WHAT?"

CloudTrail records supported AWS account activity from the console, CLI, SDKs, and service integrations. Event contents vary by event; do not assume every API operation or every request parameter is recorded.

- The **Event history** is free and automatically available for the last **90 days of management events in one Region**; it does not include data events or organization-wide aggregation. For ongoing storage, create a **multi-Region trail → S3** or a **CloudTrail Lake event data store** for managed querying and retention.
- **Management events** (control plane: create/terminate/modify resources) are logged **by default**. **DATA events** (S3 **object-level** reads/writes, Lambda invokes) are **opt-in and cost extra** — THE trap: *"who deleted the object in the bucket?"* → default CloudTrail can't say; you need **data events enabled**.
- **Log file integrity validation**: cryptographically prove logs weren't tampered with — the "forensics/court" keyword.
- **CloudTrail Insights**: detects unusual **management-event API call rates or API error rates** against a learned baseline; data-event Insights are also available when configured on a trail. Insights events can incur additional charges.

## AWS Config — "what did it look like, and is it compliant?"

- A **configuration recorder** creates configuration items for resource types in its recording scope when resources are discovered or change, giving you a **timeline** from when recording starts — "what did this security group look like **last Tuesday**?" → Config. Coverage depends on supported resource types, Region, and recorder settings.
- **Config rules** (**AWS managed**, **custom Lambda-backed**, or **custom policy-based**) evaluate resource configuration for compliance: "no security group may allow SSH from 0.0.0.0/0". **Conformance packs** group rules/remediation actions; **aggregators** provide a multi-account/Region view. Results appear in a compliance dashboard.
- **Auto-remediation**: a noncompliant resource can trigger an **SSM Automation document** to fix itself — "automatically close world-open SSH" → **Config rule + remediation action**.

**THE trap: a Config rule is not an enforcement gate.** Detective evaluation flags deployed resources; proactive evaluation can assess a proposed resource configuration before deployment, but Config evaluation by itself does not block deployment or remediate it. To prevent API actions, use **SCPs/IAM**; for CloudFormation deployments, use **CloudFormation Hooks** or applicable Control Tower proactive controls to block noncompliant provisioning.

```
Question verb          →  Service
─────────────────────────────────
"is it slow/unhealthy?"→  CloudWatch
"who changed it?"      →  CloudTrail
"what was it / legal?" →  Config
```

**X-Ray one-liner:** distributed **tracing** follows a request across service hops to locate latency and errors. CloudWatch provides metrics, logs, alarms, and service health views; CloudWatch Application Signals can correlate service health with X-Ray traces. *"Which hop adds latency?"* → inspect the trace.

## Question patterns

> *"Determine who terminated a production EC2 instance last week."* → **CloudTrail** (API audit = who did what).

> *"Alert when application memory usage exceeds 80% on EC2."* → **CloudWatch agent + custom metric + alarm** (memory is not a default metric).

> *"Trigger an alarm when the app logs more than 100 ERROR lines in 5 minutes."* → **Metric filter on CloudWatch Logs + alarm**.

> *"Show the configuration of a security group as of last Tuesday, and flag any SG allowing SSH from the internet."* → **AWS Config** (timeline + managed rule).

> *"Automatically fix noncompliant security groups without manual work."* → **Config rule + SSM Automation remediation**.

> *"A request spans 10 microservices; find which one is slow."* → **X-Ray** (distributed tracing).

> *"Process log entries in real time as they are written."* → **CloudWatch Logs subscription filter → Kinesis Data Streams, Data Firehose, Lambda, or OpenSearch Service**.

> *"Identify who downloaded a specific S3 object."* → **CloudTrail data events** (object-level = opt-in, extra cost).

> *"Keep API activity records for 7 years, tamper-evident."* → **Trail → S3 + log file integrity validation** (free Event history is only 90 days); use S3 Object Lock if immutable retention is required.

> *"Prevent anyone in the org from disabling CloudTrail."* → **SCP** (Config detects; SCP prevents).

## Pocket card

| Keyword | Answer |
|---|---|
| Performance, health, alarms | CloudWatch |
| Who did what / API audit | CloudTrail |
| Config history / compliance | AWS Config |
| EC2 memory or disk-space metric | CloudWatch agent (not default) |
| Count log pattern → alarm | Metric filter |
| Query logs interactively | Logs Insights QL, OpenSearch PPL, or OpenSearch SQL (supported sources) |
| Near-real-time log streaming | Subscription filter → Kinesis Data Streams, Data Firehose, Lambda, or OpenSearch Service |
| Too many alarms / noise | Composite alarm |
| S3 object-level "who" | CloudTrail data events (opt-in) |
| Logs beyond 90 days | Multi-Region trail → S3 or CloudTrail Lake event data store |
| Verify CloudTrail log integrity | Log file integrity validation; use S3 Object Lock for immutable retention |
| Unusual API spike | CloudTrail Insights |
| Auto-fix noncompliance | Config + SSM remediation |
| Prevent API actions / block a deployment | SCP or IAM / CloudFormation Hooks or applicable Control Tower proactive controls; Config rules evaluate |
| Trace across microservices | X-Ray traces; CloudWatch Application Signals integrates service health and traces |
| Cross-account/Region compliance view | AWS Config aggregator + conformance packs |

### Official references

- [CloudWatch metrics for EC2 instances](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/viewing_metrics_with_cloudwatch.html)
- [CloudWatch Logs Insights query languages](https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/CWL_AnalyzeLogData_Languages.html)
- [CloudWatch Logs subscriptions](https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/Subscriptions.html)
- [CloudTrail event history](https://docs.aws.amazon.com/awscloudtrail/latest/userguide/view-cloudtrail-events.html)
- [CloudTrail Insights](https://docs.aws.amazon.com/awscloudtrail/latest/userguide/logging-insights-events-with-cloudtrail.html)
- [AWS Config resource recording](https://docs.aws.amazon.com/config/latest/developerguide/select-resources-console.html)
- [AWS Config proactive evaluation](https://docs.aws.amazon.com/config/latest/developerguide/evaluating-your-resources.html)
- [CloudFormation proactive controls](https://docs.aws.amazon.com/prescriptive-guidance/latest/aws-security-controls/proactive-controls.html)
- [AWS X-Ray and CloudWatch](https://docs.aws.amazon.com/xray/latest/devguide/xray-services-cloudwatch.html)

Now you know who's watching the house — next comes who holds the keys: KMS and CloudHSM.
