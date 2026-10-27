# Section 30: Service Catalog & Trusted Advisor

## The idea

Two small services, one shared theme: keeping humans out of trouble.

**AWS Service Catalog** is a **vending machine of pre-approved infrastructure**. The cloud team stocks the machine; everyone else just presses a button and gets a compliant, working stack — no keys to the kitchen required. Concretely: administrators define **products** (commonly **CloudFormation** or **Terraform** products) and group them into **portfolios**, then grant end users access to launch them. The magic trick: users can launch these stacks **without holding broad IAM permissions themselves** — Service Catalog launches on their behalf using a configured **launch constraint role** (or the end user's own credentials if no launch constraint is configured). So a data scientist can spin up "the approved EMR cluster" without ever having permission to create EMR clusters directly.

Signal phrase: "allow teams to deploy **only approved, standardized, compliant configurations** via self-service" → **Service Catalog**.

**Trusted Advisor** is your **automated AWS consultant** — a robot auditor that continuously scans your account and nags you about the exact things a human consultant would bill you for.

## Trusted Advisor check categories

| Category | Example checks |
|---|---|
| **Cost Optimization** | Idle EC2 instances, unattached Elastic IPs, underused RDS |
| **Performance** | Overutilized instances, high-latency configs |
| **Security** | Security groups open to 0.0.0.0/0, **MFA missing on root**, public S3 buckets |
| **Fault Tolerance** | Missing Multi-AZ, snapshots not taken, single-AZ exposure |
| **Service Limits** | You're approaching a **service quota** (e.g., near your VPC or EC2 limit) |
| **Operational Excellence** | Current category; review the check catalog for examples |

**Plan names and check access have changed.** Basic and Developer Support include all Service Limits checks and selected Security and Fault Tolerance checks; access to all checks and the Trusted Advisor API requires **Business Support+, Enterprise Support, or Unified Operations**. Check current AWS Support plan names when applying this outside an exam question.

Trusted Advisor check availability depends on the support plan; the console includes all Service Limits checks plus selected Security/Fault Tolerance checks on Basic and Developer. The API/CLI access level also depends on plan.

Also worth one neuron each:
- Trusted Advisor **recommends**; it doesn't fix. Pair it with EventBridge/CloudWatch for alerting on check status changes.
- Distinguish from neighbors: **Config** = "is this resource *compliant with my rules*?"; **Inspector** = software vulnerabilities on workloads; **Trusted Advisor** = broad best-practice checks across current check categories, including cost and limits.

## Question patterns

> *"Non-technical teams must deploy infrastructure, but only pre-approved configurations, without granting them broad IAM permissions"* → **Service Catalog** (vending machine: products in portfolios, launch-on-behalf)

> *"Identify idle instances and unattached Elastic IPs to reduce the bill"* → **Trusted Advisor** (Cost Optimization pillar)

> *"Team can only see a few Trusted Advisor checks — why?"* → **Support plan** (Basic/Developer include Service Limits and selected Security/Fault Tolerance checks; all checks require Business Support+, Enterprise Support, or Unified Operations)

> *"See whether current usage is approaching a service quota"* → **Trusted Advisor Service Limits check** (snapshot-based, not a guaranteed real-time alert). For quota visibility and increase requests, use **Service Quotas**; configure quota monitoring/alarms for proactive alerting.

> *"Flag security groups allowing unrestricted access and missing root MFA"* → **Trusted Advisor** (Security pillar)

> *"Central IT curates standard CloudFormation-based products for business units"* → **Service Catalog portfolios** (products live in portfolios, shared to users/accounts)

## Pocket card

| Keyword | Answer |
|---|---|
| Self-service approved stacks, minimal IAM | Service Catalog |
| Product / portfolio | Service Catalog terms (CFN template / group of products) |
| Idle / unused / unattached resources | Trusted Advisor (Cost) |
| Check quota usage snapshot | Trusted Advisor (Service Limits) |
| View/manage quotas or request increase | Service Quotas |
| Open SGs, root MFA check | Trusted Advisor (Security) |
| Full checks and TA API/CLI | Business Support+, Enterprise Support, or Unified Operations |
| Check categories | Cost, Performance, Security, Fault Tolerance, Service Limits, Operational Excellence |

Trusted Advisor tells you the bill *could* be smaller — the cost management tool zoo in the next section is how you actually see, alert on, and shrink it.





## Exam updates and authoritative references

- [Service Catalog launch constraints](https://docs.aws.amazon.com/servicecatalog/latest/adminguide/constraints-launch.html): the constraint is attached per product and portfolio association; without it, end users need their own provisioning permissions. Terraform products require a launch constraint.
- [Trusted Advisor check reference](https://docs.aws.amazon.com/awssupport/latest/user/trusted-advisor-check-reference.html): documents the six categories and support-plan access levels.
- [Trusted Advisor Service Limits checks](https://docs.aws.amazon.com/awssupport/latest/user/service-limits.html): thresholds use a utilization snapshot and may lag; use Service Quotas for quota management and increase requests.
