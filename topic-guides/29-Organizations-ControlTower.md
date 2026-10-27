# Section 29: AWS Organizations & Control Tower

## The idea

Real companies don't run one AWS account — they run dozens: one per team, per environment, per project, because accounts are the strongest isolation boundary AWS offers. **AWS Organizations** is how you herd them: one **management account** at the top, and every other account (a **member account**) hangs off a tree: **Root → OUs (Organizational Units) → accounts**.

Think of it as an office building. The management account is the building owner. Each OU is a floor (Production floor, Sandbox floor), each account is an office on that floor. The owner can post rules on any floor — "no open flames on floor 3" — and every office on that floor must obey, *no matter what their own office policy says*. Those building rules are **SCPs**.

## Core concepts

**Consolidated billing** — the whole organization gets **one bill**, paid by the management account. Better yet, usage is **pooled for volume discounts**, and **Reserved Instances and Savings Plans are shared across accounts** by default: if account A bought an RI it isn't using, account B's matching instance gets the discount. "Multiple accounts, want one invoice and shared eligible discounts" → Organizations consolidated billing. Commitment discount sharing can be configured/disabled, and savings apply only to eligible matching usage under billing rules; verify sharing preferences.

**SCPs (Service Control Policies)** — the exam's favorite. They set maximum permissions for IAM users and roles in member accounts (including member-account root users); they do not grant access. Remember:

- SCPs are **permission CEILINGS**, not grants. They define the *maximum* of what identities in an account **can possibly do** — they **never give anyone permission**. A user still needs an IAM policy that allows the action.
- **Effective permission = SCP allows it AND IAM allows it.** Either one denying = denied.
- They attach to the **organization root, OUs, or individual accounts** and permissions must be allowed through every level. SCPs do not restrict service-linked roles. Classic use: region restrictions and preventing members from disabling required security controls.

THE trap: **SCPs do NOT apply to the management account.** The building owner is exempt from the building rules. If a question says "the restriction must also bind the management account," an SCP alone can't do it — and that's the point being tested. (Corollary best practice: keep workloads out of the management account.)

A second sneaky pattern: *"A user has AdministratorAccess in a member account but gets Access Denied."* Nothing is broken — **check the SCP** on their account or OU.

**Control Tower** — Organizations gives you the account hierarchy; **Control Tower orchestrates a governed multi-account landing zone** using Organizations, IAM Identity Center, CloudFormation, and other services. Account Factory provisions standardized accounts. Controls apply to OUs and their accounts; availability and defaults depend on landing-zone version. Proactive controls use CloudFormation Hooks, so they evaluate CloudFormation stack operations; they do not automatically intercept direct API/console changes or other IaC tools.

| Piece | What it does |
|---|---|
| **Account Factory** | Self-service creation of **new, standardized, pre-configured accounts** |
| **Preventive controls** | Use SCPs, RCPs, or declarative policies to deny disallowed actions; SCPs constrain identities in member accounts, while RCPs set maximum permissions on supported resources |
| **Detective controls** | Use AWS Config rules to detect noncompliance |
| **Proactive controls** | Use CloudFormation hooks to check resources before provisioning |

Signal phrase: "set up / automate a **governed, secure multi-account environment** with best practices" → **Control Tower**. If the question is just about grouping accounts or billing, plain Organizations suffices.

**RAM (Resource Access Manager)** — share actual **resources** across accounts without duplicating them. Sharing may be organization-wide or with specific principals; cross-account use can require Organizations sharing to be enabled, and some resources have service-specific prerequisites: **VPC subnets** (multiple accounts launching into one shared VPC), **Transit Gateways**, **Route 53 Resolver rules**, License Manager configs. "Avoid building the same networking in every account" → RAM.

## Question patterns

> *"Prevent all accounts in the organization from launching resources outside approved regions"* → **SCP on the root/OU** (org-wide ceiling = SCP)

> *"An SCP denies an action, yet the management account can still perform it — why?"* → **SCPs don't apply to the management account** (the exemption trap)

> *"New teams need AWS accounts that come pre-configured with security baselines, via self-service"* → **Control Tower Account Factory** (standardized account vending)

> *"Company wants a consolidated bill and eligible usage discounts shared across accounts"* → **Organizations consolidated billing** (check discount-sharing settings and eligibility)

> *"Multiple accounts must use the same VPC subnets / a central Transit Gateway"* → **AWS RAM** (share, don't duplicate)

> *"IAM user has full admin policy in a member account but is denied — what to check?"* → **The SCP** (ceiling overrides IAM allow)

> *"Automatically set up a multi-account environment following AWS best practices"* → **Control Tower** (landing zone + guardrails)

> *"A proactive Control Tower control must block a noncompliant resource"* → It blocks resources created or updated through CloudFormation when the Hook fails; it does not police all direct service API calls.

> *"Detect noncompliant deployed resources"* → **Detective control** (typically AWS Config rule); *"reject noncompliant CloudFormation resources before provisioning"* → **Proactive control** (CloudFormation hook)

## Pocket card

| Keyword | Answer |
|---|---|
| Block actions org-wide / by OU | SCP |
| SCP grants permissions? | Never — ceiling only (needs IAM allow too) |
| SCP vs management account | SCPs do not apply to management account |
| One bill, shared RI/SP discounts | Consolidated billing |
| Automated governed multi-account setup | Control Tower |
| Self-service standardized new accounts | Account Factory |
| Preventive guardrail | SCP (blocks) |
| Detective guardrail | Config rule (flags) |
| Proactive guardrail | CloudFormation Hook; only CloudFormation operations are evaluated |
| Resource maximum permissions | RCP (supported resources); SCP applies to member-account identities |
| Share subnets / TGW / resolver rules | RAM |
| Admin denied in member account | Check the SCP |

Governance says which accounts may do what — the next layer down is letting teams safely launch only pre-approved infrastructure, which is Service Catalog's job.






## Exam updates and authoritative references

- [SCP behavior and limits](https://docs.aws.amazon.com/organizations/latest/userguide/orgs_manage_policies_scps.html): applies to member accounts including their root users, not the management account or service-linked roles.
- [Control Tower control behavior](https://docs.aws.amazon.com/controltower/latest/userguide/how-controls-work.html) and [proactive control limitations](https://docs.aws.amazon.com/controltower/latest/controlreference/proactive-controls.html): preventive, detective, and proactive controls use different mechanisms; proactive controls evaluate CloudFormation provisioning operations.
- [RI and Savings Plans discount sharing](https://docs.aws.amazon.com/en_en/awsaccountbilling/latest/aboutv2/ri-turn-off.html): sharing preferences can be controlled by the management account; eligible benefits are subject to sharing settings and usage matching.
- [AWS RAM sharing overview](https://docs.aws.amazon.com/ram/latest/userguide/what-is.html): check organization sharing and resource-specific sharing support.
