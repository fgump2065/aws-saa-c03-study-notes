# Section 31: Cost Management Tools

## The idea

AWS billing tools all sound alike, so think of your AWS bill as a household budget. One tool is the **bank app** where you browse where the money went (Cost Explorer). One is the **spending alarm** on your phone (Budgets). One is the **detailed cost-and-usage export** (Data Exports / CUR 2.0). One is your **suspicious spouse** noticing you spent triple the usual on takeout (Anomaly Detection). One is the **personal trainer** telling you your gym membership is too big for your usage (Compute Optimizer). Exam scenarios ask you to match the tool to the analysis, alerting, or optimization requirement.

## The tool zoo

| Tool | One-liner | Signal words |
|---|---|---|
| **Cost Explorer** | Analyze and forecast costs; filter/group historical spend and get eligible RI/Savings Plans recommendations | "analyze," "visualize," "which service drives the bill" |
| **AWS Budgets** | Set thresholds on cost or usage; **alert** (or trigger actions) when actual/forecast crosses them | "notify," "alert at 80%," "exceeds" |
| **Data Exports / CUR 2.0** | AWS's recommended detailed cost-and-usage export; deliver to **S3**, query with **Athena** or visualize with QuickSight; also supports FOCUS exports and other billing datasets | "granular," "most detailed," "line items," "SQL" |
| **Cost Anomaly Detection** | **Machine learning** watches spend and alerts on **unusual spikes** — no thresholds needed | "unexpected," "unusual," "anomaly" |
| **Compute Optimizer** | ML recommendations for supported EC2, Auto Scaling, EBS, Lambda, ECS Fargate, and selected RDS/Aurora resources (support, opt-in, and metric requirements vary) | "overprovisioned," "rightsize," "recommend instance size" |
| **Cost Allocation Tags / Cost Categories** | Activate supported user-defined tags for cost allocation; use Cost Categories to group cost data by business rules | "cost per team/department/project," "chargeback" |

Two footnotes:
- Savings Plans and Reserved Instances are commitment discounts. Current Savings Plans types include **Compute**, **EC2 Instance**, **SageMaker AI**, and **Database Savings Plans**. Cost Explorer provides recommendations; commitments are not capacity reservations, are term commitments, and should be based on stable usage.
- **Cost Optimization Hub** — after opt-in, consolidates recommendations across accounts/Regions (rightsizing, idle resources, and commitment discounts), accounting for applicable discounts and deduplicating overlaps. Organization-wide views require management-account setup; Compute Optimizer must also be enabled for its recommendations to flow in.
- **Billing Conductor** — build customized (pro forma) billing views/rates for internal groups or customers.

THE trap: **Budgets alert; Explorer analyzes.** Budgets can notify on actual or forecast thresholds and can trigger supported actions, but cost data is delayed and alerts are not a hard spending cap. Use Cost Explorer for interactive historical analysis and forecasts.

Second nuance worth a mark: tags don't help billing **retroactively or automatically** — a cost allocation tag only starts appearing in billing data **after you activate it**, and normally apply to costs after activation; the management/payer account can request a supported backfill for up to 12 months.

**The decision line:** **SEE** spend → Cost Explorer. **ALERT** on spend → Budgets. **RAW detail** → Data Exports CUR 2.0 + Athena. **UNUSUAL** spend → Anomaly Detection. **RIGHTSIZE** → Compute Optimizer. **Per-team chargeback** → Cost Allocation Tags.

## Question patterns

> *"Receive a notification when forecasted spend reaches 80% of the monthly budget"* → **AWS Budgets** (threshold + notify = Budgets, every time)

> *"Finance needs to attribute AWS costs to individual teams and projects"* → **Cost Allocation Tags** (tag, activate in billing, slice the bill)

> *"Analysts need the most granular billing data, queryable with standard SQL"* → **CUR + Athena** (detailed line items land in S3; Athena is the SQL)

> *"Identify EC2 instances that are overprovisioned and get sizing recommendations"* → **Compute Optimizer** (ML rightsizing)

> *"Get alerted about unexpected spending spikes without setting thresholds"* → **Cost Anomaly Detection** (ML learns 'normal', flags weird)

> *"Understand which service caused last month's bill increase and forecast next quarter"* → **Cost Explorer** (visualize historical costs + forecast future spend)

> *"Decide how much Savings Plan commitment to purchase"* → **Cost Explorer recommendations** (based on your historical usage)

## Pocket card

| Keyword | Answer |
|---|---|
| Visualize / analyze spend, forecast | Cost Explorer |
| Alert at % of budget | AWS Budgets |
| Detailed cost and usage export / SQL | Data Exports CUR 2.0 + S3 + Athena |
| Unusual spike, ML detection | Cost Anomaly Detection |
| Rightsize EC2/EBS/Lambda | Compute Optimizer |
| Cost per team / chargeback | Cost Allocation Tags (activate first) |
| RI / Savings Plan buy advice | Cost Explorer |
| Consolidate cost-saving recommendations | Cost Optimization Hub |
| Custom internal billing views | Billing Conductor |

That closes out the governance-and-cost corner of the exam — from here, every scenario about "who pays, who sees, who's warned" should feel like matching verbs to vending machines.





## Exam updates and authoritative references

- [AWS Data Exports overview](https://docs.aws.amazon.com/cur/latest/userguide/what-is-data-exports.html) and [CUR 2.0 migration details](https://docs.aws.amazon.com/cur/latest/userguide/dataexports-migrate.html): CUR 2.0 is the recommended detailed export; Data Exports supports additional tables/formats including FOCUS.
- [Cost Optimization Hub](https://docs.aws.amazon.com/cost-management/latest/userguide/cost-optimization-hub.html) and [setup requirements](https://docs.aws.amazon.com/cost-management/latest/userguide/coh-getting-started.html): opt-in, Organizations configuration, and Compute Optimizer enrollment affect coverage.
- [Compute Optimizer supported resources](https://docs.aws.amazon.com/compute-optimizer/latest/ug/supported-resources.html): RDS/Aurora, ECS/Fargate, and other recommendations have engine, resource, and metric eligibility rules.
- [Cost allocation tag backfill](https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/cost-allocation-backfill.html): management account can request up to 12 months of backfill, only for periods when the tag existed on the resource.
