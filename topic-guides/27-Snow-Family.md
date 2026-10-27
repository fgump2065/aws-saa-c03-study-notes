# Section 27: Snow Family

## The idea

Snowball Edge was AWS's rugged device for moving data offline and running selected compute workloads at remote locations. **Availability changed:** since November 7, 2025, Snowball Edge is available only to existing customers. AWS plans to discontinue Snowball support in commercial Regions on December 31, 2026. Snowcone was discontinued in November 2024. Treat device sizes and ordering workflows as legacy exam material, and check the question's date and account eligibility.

For new customers, AWS points to **DataSync** for online data movement, **AWS Data Transfer Terminal** or partners for offline physical transfer, and **AWS Outposts** for edge compute. Data Transfer Terminal is a reservable physical facility where you bring your own storage device and connect to AWS over its high-speed network; it is not a device-shipping service like Snowball. Existing Snowball customers can continue using eligible devices through the announced support period.

**Bandwidth estimate:** 100 TB over a perfectly saturated 100 Mbps link takes about 93 days before protocol overhead and contention. Compare actual data volume, effective bandwidth, deadline, and logistics; “over one week means Snow” is only a rough study heuristic, not a universal AWS rule.

## Legacy device lineup (exam recognition)

| Device | Historical capability | Current note |
|---|---|---|
| **Snowcone** | Small rugged edge device; SSD/HDD models historically offered up to 8 TB | Discontinued; do not recommend ordering it. |
| **Snowball Edge Storage Optimized** | Current-generation device has 210 TB usable storage; older 80 TB model is retired | Existing customers only; legacy data-transfer and edge option. |
| **Snowball Edge Compute Optimized** | Up to 104 vCPUs, 416 GB usable memory, and 28 TB NVMe for compute | Existing customers only; no longer describe GPU as an optional current configuration. |
| **Snowmobile** | Historical proposal for very large transfers (up to 100 PB) | Do not treat as an orderable current product; consider Data Transfer Terminal / partners and confirm AWS guidance. |

Snowball Edge can run supported EC2-compatible instances and selected local services (including compatible Lambda workloads), enabling processing in disconnected or intermittent-connectivity environments. It is not a general-purpose local AWS Region. Verify supported instance types, APIs, services, and device configuration in the scenario.

## Legacy Snowball data-import flow

1. Eligible existing customer creates a Snowball Edge job.
2. AWS ships the device; the customer connects it locally and copies data.
3. Data is protected using the job's KMS key and device security controls.
4. The device is returned; AWS imports the data into the specified S3 bucket and sanitizes the device after the job.

**Exam distinction:** Snowball import jobs target Amazon S3, not S3 Glacier storage classes directly. Land objects in S3, then use an S3 Lifecycle rule to transition them to an archive class. Confirm current job and service availability before applying this workflow operationally.

AWS OpsHub is the graphical application used to configure and manage supported Snow devices. DataSync is a separate online transfer service; do not rely on Snowcone having a preinstalled DataSync agent because Snowcone is discontinued.

## Question patterns

> *“A disconnected vessel must process sensor data locally before synchronization”* → Historically, **Snowball Edge Compute Optimized** for an eligible existing customer; for a new customer, evaluate **Outposts** or another supported edge design.

> *“Import data using a Snowball job directly into S3 Glacier”* → **S3 first, then lifecycle transition**; do not select direct Glacier import.

> *“A new customer needs to move a large dataset offline”* → Evaluate **AWS Data Transfer Terminal** or an AWS Partner solution; DataSync is the online option.

> *“An eligible existing Snowball customer needs a current high-capacity transfer device”* → Snowball Edge Storage Optimized **210 TB** model; older 80 TB figures are stale.

## Pocket card

| Keyword | Answer |
|---|---|
| Snowball Edge availability | Existing customers only since Nov 7, 2025; commercial service discontinuation announced for Dec 31, 2026 |
| New-customer online transfer | DataSync |
| New-customer offline physical transfer | AWS Data Transfer Terminal or partner options |
| New-customer edge compute | Evaluate Outposts |
| Current Snowball Edge storage device | 210 TB usable (eligible existing customers) |
| 80 TB Snowball / Snowcone | Stale or discontinued device details |
| Straight to Glacier? | No — import to S3, then lifecycle transition |
| Snow device GUI | OpsHub |
| Snowcone DataSync agent | Historical claim; Snowcone is discontinued |

The next note covers CloudFormation: defining repeatable AWS infrastructure as code.


## Exam updates and authoritative references

- AWS [Snow device availability update](https://aws.amazon.com/blogs/storage/aws-snow-device-updates/) and [Snowball Edge hardware specifications](https://docs.aws.amazon.com/snowball/latest/developer-guide/device-differences.html): confirms new-customer restriction, announced commercial-Region end date, and current device specifications.
- [AWS Data Transfer Terminal overview](https://aws.amazon.com/data-transfer-terminal/) and [FAQ](https://aws.amazon.com/data-transfer-terminal/faqs/): bring your own storage device to a reserved terminal; location availability and supported AWS endpoints vary.
- [AWS Snowball Edge guide](https://docs.aws.amazon.com/snowball/latest/developer-guide/): check current supported device functions and job workflow before operational use.
