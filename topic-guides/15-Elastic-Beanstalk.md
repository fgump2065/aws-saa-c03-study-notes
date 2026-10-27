# Section 15: Elastic Beanstalk

## The idea

Elastic Beanstalk is AWS saying: **"here's my code, you figure out the rest."**

Think of it as a managed application platform: you bring the application, and Beanstalk provisions and operates much of the environment. You control supported configuration and can extend the platform through documented mechanisms; the underlying resources remain managed by Elastic Beanstalk.

In a **Standard environment**, you upload application code or a supported container image and Elastic Beanstalk provisions and manages supporting resources such as EC2 instances, Auto Scaling, optional load balancing, and health monitoring. The exact resources depend on the platform and environment tier. You can configure supported options and customize supported platform behavior. Elastic Beanstalk also has a newer **Cluster environment** mode: it runs applications as containers on service-operated EKS infrastructure that Elastic Beanstalk manages, with multiple cluster environments able to share that infrastructure under supported conditions.

Two exam-critical identity facts:

- **EB is a managed application platform.** Standard environments expose supported configuration for the resources Beanstalk manages; direct edits to those resources can drift from Beanstalk configuration. Cluster environments run on AWS-managed EKS infrastructure and expose their own supported configuration. The exam signal is rapid application deployment with a managed platform and supported configuration control.
- **No Elastic Beanstalk platform fee** applies. You pay for the AWS resources used. Cluster environments also incur charges for resources such as the EKS cluster and EKS Auto Mode capacity.

Configuration can be supplied through Elastic Beanstalk options and **`.ebextensions`** YAML/JSON files in the source bundle. On Amazon Linux 2/2023 platforms, use **Buildfile**, **Procfile**, and **`.platform/hooks`** for many instance provisioning and deployment tasks; `.ebextensions` remains useful for supported settings and CloudFormation-resource-aware configuration.

There's also a **Worker environment**: instead of serving web traffic, it pulls jobs from an **SQS queue** — the background-processing tier of your app.

## Deployment policies

This is a key exam comparison. Match the deployment constraint to the policy and account for capacity, extra instances, health checks, and rollback behavior.

| Policy | How it works | Downtime? | Capacity during deploy | Extra cost? | Rollback | Pick when... |
|---|---|---|---|---|---|---|
| **All at once** | Update every instance simultaneously | **Possible brief outage** | All instances are out of service briefly | No added fleet | Redeploy old version | Fastest; **dev/test, brief outage OK** |
| **Rolling** | Update in batches | Normally avoids a complete outage | **Reduced** by the batch out of service | No added batch | Deploy old version; mixed versions can remain if deployment fails | Preserve service with reduced capacity and no extra batch |
| **Rolling with additional batch** | Launch one additional batch, then roll | Normally avoids a complete outage | **Full capacity maintained** | Temporary extra batch | Deploy old version | Must maintain capacity during deploy |
| **Immutable** | Build a **whole new fleet** alongside the old, swap when healthy | No | Full | Double, briefly | **Safest: just delete new fleet** | Production, **safest rollback** |
| **Blue/Green** | Clone the entire **environment**, test it, then **swap DNS CNAMEs** | No planned downtime | Full | Double while both exist | Swap CNAMEs back; DNS caching can delay full propagation | Separate environment and URL for validation; traffic moves after DNS propagation |
| **Traffic splitting** | Launch new instances and send a chosen percentage of traffic to them during an evaluation period | No planned interruption | Full | New fleet during evaluation | Automatically shifts back if new instances fail health checks; can also abort | Canary-test a version with a controlled traffic percentage (load-balanced environment) |

Constraint-matching cheats:
- "Fastest, downtime acceptable" → **All at once**
- "No full outage, no extra batch" → **Rolling**
- "Must maintain full capacity" → **Rolling with additional batch**
- "Safest / easiest rollback if instances fail" → **Immutable**
- "Test a new version in a separate environment, then switch the environment URL" → **Blue/Green (CNAME swap; DNS caching means propagation is not instantaneous)**
- "Canary-test a new version by sending a percentage of traffic to it" → **Traffic splitting**

## THE RDS trap

An RDS database **coupled to** an Elastic Beanstalk environment follows a configured **deletion policy** when you terminate, rebuild, or decouple the environment. Depending on that policy, Beanstalk can snapshot and delete it, delete it, or retain it as a standalone database. Do not assume the database is retained automatically.

```
DEV:   [ EB Environment ]           PROD:  [ EB Environment ]     [ RDS outside ]
       |  EC2 + ASG + ALB |                |  EC2 + ASG + ALB | -->(env vars:
       |  RDS  <-- deletion |               |                  |    conn string)
       |  policy applies   |               +------------------+   own lifecycle
       +------------------+
```

For production, commonly use an **external/decoupled RDS instance** so environment replacement and blue/green deployments do not control the database lifecycle. Configure connectivity and credentials securely; environment properties can provide connection details, but do not place secrets in plain-text variables.

If you need to move an existing coupled database out, either **decouple and retain** it as a standalone database, or take a snapshot and restore a standalone RDS instance. Update the application connection details and verify the database deletion policy.

## When Beanstalk is the distractor

EB is often a wrong answer planted next to the right one:

| Question really wants | Correct answer |
|---|---|
| Fine-grained, repeatable **infrastructure as code** | **CloudFormation** |
| **Microservices at scale** / container orchestration | **ECS / EKS** |
| **Event-driven**, sub-15-minute functions | **Lambda** |

EB is for managed application deployment: Standard environments commonly suit classic web apps; Cluster environments can run containerized applications on service-operated EKS infrastructure. Choose ECS/EKS directly when you need direct orchestration control or Kubernetes-specific configuration.

## Question patterns

> *"Developers want to deploy code quickly without managing the underlying platform, while still configuring its supported AWS resources"* → **Elastic Beanstalk** (managed platform with configuration control)
> *"Deploy new version as fast as possible; brief downtime is acceptable (dev environment)"* → **All at once** (speed + downtime-OK = the only reason to pick it)
> *"Deploy while retaining service and avoiding an additional batch"* → **Rolling** (batches reuse existing instances, capacity dips but nothing new is billed)
> *"Deploy with no downtime while maintaining full capacity"* → **Rolling with additional batch** (the extra batch covers the gap)
> *"Deployment must be safest possible with quick rollback if health checks fail"* → **Immutable** (bad deploy? delete the new fleet, old one untouched)
> *"Test the new version against a separate environment URL, then swap environment URLs"* → **Blue/Green with CNAME swap** (DNS propagation/caching means clients may not switch instantly)
> *"Send a percentage of production traffic to a new version for a canary evaluation period"* → **Traffic splitting** (new fleet plus controlled traffic percentage)
> *"Beanstalk app's database was lost when the environment was terminated — prevent this in production"* → **Create RDS outside the environment; connect via environment variables** (decouple lifecycles)
> *"Migrate a database out of an existing Beanstalk environment"* → **Snapshot the RDS instance → restore as standalone RDS** (then reconnect via env vars)
> *"Long-running background jobs from a queue alongside a Beanstalk web app"* → **Worker environment** (the SQS-consuming tier)
> *"Customize packages and configuration of Beanstalk instances at deploy time"* → **.ebextensions** (config files in the source bundle)

## Pocket card

| Keyword | Answer |
|---|---|
| "Deploy an app quickly on a managed platform" | Elastic Beanstalk (Standard or Cluster mode, depending on requirements) |
| Fastest deploy, downtime OK | All at once |
| Maintain service with reduced capacity, no extra batch | Rolling |
| Maintain full capacity during deployment | Rolling + additional batch |
| Safest rollback (delete new fleet) | Immutable |
| Separate environment + URL swap | Blue/Green; DNS propagation may take time |
| Canary traffic percentage during deploy | Traffic splitting |
| Control DB lifecycle separately | External/decoupled RDS or explicit Retain/Snapshot deletion policy |
| Move DB out of env | Decouple and retain, or snapshot → standalone RDS |
| SQS-driven background tier | Worker environment |
| Environment config/customization | `.ebextensions`; AL2/AL2023 also support `.platform/hooks`, Buildfile, Procfile |
| Beanstalk pricing | No platform fee; pay for AWS resources, including EKS resources in Cluster mode |
| Fine-grained IaC instead | CloudFormation |

## Current AWS references

- [What is Elastic Beanstalk?](https://docs.aws.amazon.com/elasticbeanstalk/latest/dg/Welcome.html)
- [Deployment policies and settings](https://docs.aws.amazon.com/elasticbeanstalk/latest/dg/using-features.rolling-version-deploy.html)
- [RDS lifecycle and decoupling](https://docs.aws.amazon.com/elasticbeanstalk/latest/dg/using-features.managing.db.html)
- [Configuration files and platform extensions](https://docs.aws.amazon.com/elasticbeanstalk/latest/dg/platforms-linux-extend.config-files.html)
- [Beanstalk Cluster environments](https://docs.aws.amazon.com/elasticbeanstalk/latest/dg/concepts-cluster.html)
- [Elastic Beanstalk pricing](https://aws.amazon.com/elasticbeanstalk/pricing/)

Beanstalk often provisions a load balancer for a scalable web environment. Next, API Gateway provides a managed front door for APIs.
