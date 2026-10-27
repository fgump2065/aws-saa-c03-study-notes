# Section 37: The Gap-Fill Services (small but tested)

## The idea

You've built the skyscrapers — EC2, S3, VPC, RDS. This section is the **spice rack**: dozens of small jars you'll each use once, but when the recipe calls for saffron, only saffron will do. These services can appear when they solve a specific architecture need, but the exam tests scenario reasoning, not keyword matching alone. Know the distinctive use case, key limitations, and alternatives. Confirm current exam scope in the official SAA-C03 guide.

Use signal words to identify candidates, then verify that the service meets every requirement.

## Migration & messaging

**Amazon MQ** — managed ActiveMQ or RabbitMQ brokers for workloads that need broker-compatible protocols/clients. **ActiveMQ** supports JMS and protocols such as OpenWire/STOMP; **RabbitMQ** is chosen for AMQP 0-9-1 compatibility (and supports other engine-specific protocols). Do not assume RabbitMQ is a JMS broker. Match the existing broker engine and required protocol/version. For new decoupled applications, SQS/SNS may be simpler.

**AWS Application Migration Service (MGN; also labeled AWS Transform MGN in current documentation)** — the **lift-and-shift (rehost)** tool. Agent-based replication provides continuous block-level replication into AWS; final cutover can take minutes when replication is caught up. Agentless replication is also available for eligible VMware environments but uses snapshot shipping and can have a longer cutover. MGN is for server disks, not a general file-share migration tool. Signal: *"migrate servers to AWS with minimal changes."*

**Elastic Disaster Recovery (DRS)** — MGN's twin, but for **DR instead of migration**: same continuous replication, but you only launch the recovery instances when disaster strikes. **RPO in seconds, RTO in minutes**, and it's cheap while idle. Signal: *"cost-effective disaster recovery for physical/virtual/cloud servers."*

**DMS + schema conversion** — **Database Migration Service** moves databases (and can do **ongoing replication**, source stays live during migration). If the engines differ — Oracle → Aurora PostgreSQL, for example — assess and convert the schema with **DMS Schema Conversion** (AWS recommends it) or the legacy **AWS Schema Conversion Tool (SCT)** where appropriate, then use DMS for data migration/replication. Schema conversion is not perfect: review assessment action items and manually convert unsupported objects/code. DMS alone does not automatically convert every schema/code object.

**The 7 Rs of migration** — one line each:

| R | Meaning |
|---|---|
| **Rehost** | Lift-and-shift, no changes (MGN) |
| **Replatform** | Lift-and-tinker (e.g., self-managed MySQL → RDS) |
| **Repurchase** | Drop it, buy SaaS instead |
| **Refactor** | Re-architect for cloud (e.g., monolith → serverless) |
| **Relocate** | Move VMware wholesale (VMware Cloud on AWS) |
| **Retain** | Leave it on-prem for now |
| **Retire** | Turn it off, nobody used it anyway |

## Certificates & network odds-and-ends

**ACM (AWS Certificate Manager)** — standard ACM public TLS certificates for integrated services such as ALB, CloudFront, and API Gateway are no additional charge and renew automatically. A CloudFront certificate must be in **us-east-1**; regional services use their Region. ACM now also offers paid **exportable public certificates** for EC2, containers, and on-premises servers: ACM renews them, but you must export and deploy the renewed certificate. For a private organizational CA, consider **AWS Private CA**; it is a separate paid CA service.

**Egress-only Internet Gateway** — the **IPv6 "NAT gateway."** IPv6 addresses are all public, so NAT doesn't apply; this gateway lets IPv6 instances make **outbound-only** connections while blocking inbound. Signal: *"IPv6 instances need outbound internet, no inbound."*

**Route 53 Resolver endpoints** — hybrid DNS plumbing. **Inbound endpoint**: **on-prem → VPC** DNS queries (your datacenter resolves AWS private names). **Outbound endpoint**: **VPC → on-prem** DNS queries (AWS resolves your corporate names). Remember it from the VPC's point of view: which way are the *queries coming*?

## Edge & hybrid infrastructure

| Service | One-liner | Signal keyword |
|---|---|---|
| **Outposts** | AWS-managed racks physically installed **in YOUR datacenter** | "data residency," "must stay on-premises but use AWS APIs" |
| **Local Zones** | AWS extension in a **metro city** near your users | "low-latency access to a metro area" (actual latency depends on user location/network) |
| **Wavelength** | AWS compute embedded in **5G telecom networks** | "5G," "mobile edge" |

## Analytics family

| Service | One-liner | Signal keyword |
|---|---|---|
| **Glue** | **Serverless ETL** (extract-transform-load) + **Data Catalog** + crawlers that auto-discover schemas | "serverless data preparation/catalog" |
| **EMR** | Managed **Hadoop/Spark** cluster; use **Spot for task nodes** to cut cost while keeping critical primary/core capacity resilient | "**Apache Spark**," "big data frameworks" |
| **MSK** | Managed **Apache Kafka** | the word "**Kafka**" — that's it |
| **Athena** | SQL queries directly on S3, pay per query (you know this one) | "query S3 with SQL" |
| **QuickSight** | **BI dashboards** and visualizations | "business dashboards for management" |
| **Lake Formation** | Build a **data lake** fast + **fine-grained (row/column) access control** | "central data lake with granular permissions" |
| **AppFlow** | Move data from **SaaS apps (Salesforce, Slack) → S3/Redshift**, no code | "Salesforce data into S3" |

**Availability notes (October 2026):** Amazon Forecast and Amazon Kendra are closed to new customers; Kendra is in maintenance mode. Snowball Edge is also closed to new customers. For new designs, evaluate current alternatives before matching the keyword alone.

THE trap: "streaming" alone → Kinesis; but "**Kafka**" named explicitly → **MSK**. AWS respects the proper noun.

## ML one-liners (pure keyword matching)

| Service | Does | Signal |
|---|---|---|
| **Rekognition** | Analyze **images/video** | face detection, content moderation |
| **Transcribe** | **Speech → text** | call transcripts, subtitles |
| **Polly** | **Text → speech** | "app reads articles aloud" |
| **Translate** | Language translation | "localize to 12 languages" |
| **Comprehend** | **NLP / sentiment** analysis | "customer review sentiment" |
| **Textract** | **Extract text + data from scanned forms/invoices** — understands tables and fields, **beyond simple OCR** | "process scanned documents/forms" |
| **Kendra** | Intelligent document search (**existing customers only; maintenance mode**) | For new search applications, evaluate Amazon Bedrock Knowledge Bases |
| **Personalize** | **Recommendations** engine | "customers also bought" |
| **Forecast** | Time-series predictions (**existing customers only**) | "predict inventory demand"; for new custom forecasting workflows, evaluate SageMaker AI options and validate their fit |
| **Lex** | **Chatbots** (the tech behind Alexa) | "conversational bot" |
| **SageMaker** | Build/train/deploy **custom ML models** | "data scientists need to train models" |

THE trap: scanned invoice/form extraction → **Textract**, not Rekognition (images ≠ documents) and not Comprehend (that's meaning, not extraction).

## Systems Manager (SSM) suite

One service, several exam-favorite features:

- **Session Manager** — shell access to instances with **no SSH keys, no bastion host, no open port 22**, all logged. Signal: *"secure instance access without opening inbound ports."*
- **Run Command** — execute scripts **across a fleet** at once, no SSH.
- **Patch Manager** — **automated OS patching** on a schedule (maintenance windows).
- **Hybrid**: install the SSM agent on **on-premises servers** and manage them alongside EC2.

## Developer & app services

**AWS Batch** — run **long batch jobs** as containerized jobs; schedules compute onto EC2/Spot or Fargate according to the compute environment. For hours-long work, it avoids Lambda’s standard 15-minute invocation cap. Signal: *"job runs for hours"* — the escape hatch from **Lambda's 15-minute limit**.

**AppSync** — managed **GraphQL** API. Signal words: "**GraphQL**," "**real-time subscriptions**," "**offline sync**" for mobile. Any of the three → AppSync.

**Amplify** — full-stack web/mobile app **quickstart**: hosting, auth, backend wired together. Signal: *"frontend team wants to build and deploy quickly without managing infrastructure."*

**SES (Simple Email Service)** — send **application emails** at scale (receipts, notifications, marketing). Signal: *"application must send emails."* (SNS emails are plain-text alerts for ops; SES is for real email.)

**S3 Batch Operations** — run one operation across **billions of EXISTING objects**: copy, tag, restore, or — the exam favorite — **"encrypt all existing objects in the bucket."** Default bucket encryption only covers *new* uploads; Batch Operations fixes history.

**Aurora cloning** (recap) — **copy-on-write clone** of a production Aurora DB in minutes, no full copy, cheap. Signal: *"test against production data quickly without impacting production."*

**AWS X-Ray** — **distributed tracing** backend: follow one request across services to find the slow/broken hop. Signal: *"identify performance bottlenecks across microservices."* New tracing instrumentation should use **OpenTelemetry**; X-Ray SDKs and daemon entered maintenance mode on Feb. 25, 2026 and are scheduled to reach end of support on Feb. 25, 2027. CloudWatch Application Signals can provide application performance monitoring built on OpenTelemetry.

**AWS Artifact** — self-service portal to download AWS compliance reports and manage agreements (SOC, PCI, ISO). It documents AWS and service compliance; it does not certify that your own workload is compliant. Signal: *"auditors need AWS compliance documentation."*

## Question patterns

> *"Existing on-prem app uses RabbitMQ with AMQP 0-9-1 and needs a managed compatible broker"* → **Amazon MQ for RabbitMQ** (verify engine version and feature compatibility)

> *"HTTPS on CloudFront with a custom domain — where's the certificate?"* → **ACM in us-east-1** (CloudFront only reads certs from N. Virginia)

> *"IPv6-only instances need outbound internet access but must block inbound"* → **Egress-only Internet Gateway** (the IPv6 answer; NAT gateway is IPv4)

> *"Automatically extract fields and tables from scanned invoices"* → **Textract** (forms/documents, beyond OCR — not Rekognition)

> *"Build a new enterprise knowledge search application"* → evaluate **Amazon Bedrock Knowledge Bases**; Kendra is in maintenance mode and closed to new customers since July 30, 2026.

> *"Migrate a self-managed Apache Kafka cluster with no application changes"* → **MSK** (check Kafka version, client compatibility, and migration design)

> *"Mobile app needs a GraphQL API with real-time data sync"* → **AppSync** (GraphQL/subscriptions/offline = AppSync every time)

> *"Automatically apply OS security patches to 500 EC2 instances monthly"* → **SSM Patch Manager** (fleet patching on a schedule)

> *"Encrypt eligible existing S3 objects"* → **S3 Batch Operations UpdateObjectEncryption**; use a Copy job where needed (bucket defaults affect new writes, not existing objects)

> *"Data team needs managed Apache Spark for nightly processing at low cost"* → **EMR with Spot task nodes** (Spark = EMR; Spot = cheap)

> *"Regulations require workloads to run in the company's own datacenter using AWS services"* → **Outposts** (AWS racks on your floor — data residency)

> *"Shell access to private instances without SSH keys or bastion hosts"* → **SSM Session Manager** (no port 22, fully audited)

> *"Migrate Oracle to Aurora PostgreSQL"* → **DMS + SCT** (different engines = heterogeneous = add the Schema Conversion Tool)

## Pocket card

| Keyword | Answer |
|---|---|
| Existing ActiveMQ/RabbitMQ protocol compatibility | Amazon MQ (select engine and verify protocol support) |
| Lift-and-shift servers (rehost) | MGN |
| DR replication, RPO seconds | Elastic Disaster Recovery (DRS) |
| DB migration, different engines | DMS Schema Conversion (or legacy SCT) + DMS |
| Integrated-service public TLS certs | ACM (exportable public certs cost extra) |
| CloudFront certificate region | us-east-1 |
| Private organizational certificate authority | AWS Private CA (paid CA service) |
| IPv6 outbound-only | Egress-only Internet Gateway |
| On-prem → VPC DNS | Resolver inbound endpoint |
| VPC → on-prem DNS | Resolver outbound endpoint |
| AWS racks in your datacenter | Outposts |
| Low-latency compute near a metro | Local Zones (latency depends on location/network) |
| 5G edge | Wavelength |
| Serverless ETL + catalog | Glue |
| Spark / Hadoop | EMR |
| Kafka | MSK |
| BI dashboards | QuickSight |
| Data lake + fine-grained access | Lake Formation |
| SaaS → S3 | AppFlow |
| Images/video analysis | Rekognition |
| Speech → text / text → speech | Transcribe / Polly |
| Sentiment | Comprehend |
| Scanned forms/invoices | Textract |
| New managed knowledge search | Amazon Bedrock Knowledge Bases (Kendra is closed to new customers) |
| Recommendations / forecasting / chatbots | Personalize / Forecast (existing customers) / Lex |
| Custom ML | SageMaker |
| No-SSH access / fleet scripts / auto-patching | Session Manager / Run Command / Patch Manager |
| Batch jobs > 15 min, Docker | AWS Batch |
| GraphQL, offline sync | AppSync |
| Full-stack web/mobile app development and hosting | Amplify |
| Deploy web app/API from source or image with managed operations | App Runner |
| Application emails | SES |
| Bulk ops / encryption updates on existing S3 objects | S3 Batch Operations (supported operations) |
| Instant prod DB copy for testing | Aurora cloning |
| Distributed tracing backend | X-Ray; use OpenTelemetry for new instrumentation |
| Compliance reports for auditors | AWS Artifact |






## Exam updates and authoritative references

- [Amazon Kendra availability change](https://docs.aws.amazon.com/kendra/latest/dg/kendra-availability-change.html): maintenance mode began June 30, 2026; closed to new customers July 30, 2026. AWS recommends Amazon Bedrock Knowledge Bases for similar new search workloads.
- [Amazon Forecast availability](https://docs.aws.amazon.com/forecast/latest/dg/what-is-forecast.html): no longer available to new customers; SageMaker AI Canvas supports time-series modeling, but evaluate the workflow and backend requirements before treating it as a drop-in replacement.
- [X-Ray SDK and daemon timeline](https://docs.aws.amazon.com/xray/latest/devguide/xray-sdk-daemon-timeline.html): SDKs/daemon entered maintenance mode Feb. 25, 2026 and are scheduled for end of support Feb. 25, 2027; AWS recommends OpenTelemetry.
- [ACM certificate options](https://docs.aws.amazon.com/acm/latest/userguide/service-options.html) and [exportable public certificates](https://docs.aws.amazon.com/acm/latest/userguide/acm-exportable-certificates.html): standard integrated-service certificates differ from paid exportable certificates; deployment of exports is customer managed.
- [Amazon MQ broker engines](https://docs.aws.amazon.com/amazon-mq/latest/developer-guide/amazon-mq-broker-architecture.html): select ActiveMQ or RabbitMQ based on broker/protocol compatibility.
- [AWS MGN replication and cutover](https://docs.aws.amazon.com/mgn/latest/ug/How-MGN-works.html) and [DMS Schema Conversion](https://docs.aws.amazon.com/dms/latest/userguide/schema-conversion.html): distinguish block-level server rehosting from database schema/data migration.
- [AppFlow S3 connector](https://docs.aws.amazon.com/appflow/latest/userguide/s3.html): same-Region S3 requirements and no cross-account S3 access apply.
- [AWS App Runner](https://docs.aws.amazon.com/apprunner/latest/dg/what-is-apprunner.html): managed deployment path for web apps and APIs from source or container images.

That completes this note set. Use it alongside the official SAA-C03 exam guide and practice questions; no note set can guarantee a particular score.
