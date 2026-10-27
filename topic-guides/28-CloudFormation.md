# Section 28: CloudFormation

## The idea

Imagine you bake a spectacular cake once by improvising — a pinch of this, a swirl of that. Now bake an identical one next week. You can't; you never wrote it down. Clicking around the AWS console is improvised baking. **CloudFormation is the written recipe**: you describe your entire infrastructure — VPCs, EC2, RDS, IAM roles, everything — in a **YAML or JSON template**, and AWS "cooks" it for you. A running instance of a recipe is called a **stack**.

This is **Infrastructure as Code (IaC)**: templates live in version control, deploy identically to dev/test/prod or to a new region, and delete cleanly in one command. In standard stack operations, CloudFormation **rolls back automatically by default** if creation fails. Failure behavior is configurable; CloudFormation Express mode disables rollback by default, and preserve-successfully-provisioned options can leave completed resources for troubleshooting.

## Template anatomy (know the section names)

| Section | Job |
|---|---|
| **Parameters** | Inputs at deploy time (instance size, env name) |
| **Mappings** | Lookup tables, e.g. the right AMI ID per region |
| **Conditions** | "Only create this in prod" logic |
| **Resources** | **The only REQUIRED section** — what actually gets built |
| **Outputs** | Values to surface after creation; export for same-Region cross-stack references with **Fn::ImportValue**. An export cannot be removed or changed while another stack imports it. |

Intrinsic function one-liners: **!Ref** = parameter/resource reference, **!GetAtt** = resource attribute, **!Sub** = string substitution, **!Join** = join values. Intrinsic functions have type- and context-specific rules.

## Features → scenarios (this is the exam meat)

- **Change Sets** — preview the proposed resource actions before applying an update. They show likely effects such as replacement, but are not a guarantee that the update will succeed. "Team wants to see what a stack update will do first" → Change Set.
- **Stack Policies** — protect specific resources within a stack **from being modified by stack updates**.
- **Drift Detection** — compares supported resource properties with the template and parameters. Not every resource/property supports drift detection; `NOT_CHECKED` is not proof of no drift. "Detect manual changes" → Drift Detection.
- **StackSets** — deploy one template across accounts and Regions. For Organizations-wide service-managed permissions, enable trusted access; a management account or delegated administrator can manage the StackSet.
- **Nested Stacks** — stacks inside stacks; package common patterns (a standard VPC, say) as reusable components.
- **DeletionPolicy** — controls what happens when a resource is removed from a template or its stack is deleted: `Retain`, `Snapshot` (only supported resource types), or delete. It does not protect an old physical resource when an update replaces it; use `UpdateReplacePolicy` for replacement behavior. "Keep the database when the stack is deleted" → DeletionPolicy: Retain.

THE traps: drift detection is read-only and supports only listed resource types/properties; it does not reconcile changes. `DeletionPolicy` governs stack removal, while `UpdateReplacePolicy` governs the old resource during replacement. A retained resource remains outside the stack and may continue to incur charges.

**CDK in one line:** the Cloud Development Kit lets you write infrastructure in **Python/TypeScript/Java**, which *compiles down to CloudFormation templates*. "Developers want to define infrastructure in a real programming language with loops and logic" → **CDK**.

**Elastic Beanstalk contrast:** Beanstalk is web-app-shaped automation — hand it code, it builds the standard web stack (and uses CloudFormation underneath). CloudFormation can build a broad range of supported AWS and registered resource types. Beanstalk = specific meal deal; CloudFormation = whole grocery store.

## Question patterns

> *"Team must review what changes a template update will make before applying it"* → **Change Sets** (preview = change set, always)

> *"Deploy standardized resources to organization accounts and Regions"* → **StackSets with service-managed permissions** (trusted access enabled; management or delegated administrator deploys)

> *"Ensure the RDS database is not deleted when the stack is torn down"* → **DeletionPolicy: Retain** (or Snapshot if they want a final copy)

> *"Determine whether anyone modified stack resources manually via the console"* → **Drift Detection** (template vs. reality diff)

> *"Developers prefer defining infrastructure in TypeScript/Python rather than YAML"* → **AWS CDK** (code that compiles to CloudFormation)

> *"Deploy identical environments repeatedly across regions with no manual steps"* → **CloudFormation templates** (the core IaC pitch)

> *"Prevent accidental updates to a critical resource during stack updates"* → **Stack Policy** (update-protection inside a stack)

> *"Reuse a common VPC pattern across many templates"* → **Nested Stacks** (componentize the recipe)

> *"Adopt an existing resource into CloudFormation without replacing it"* → **Resource import**, if that resource type supports import; reconcile template properties and run drift detection afterward.

> *"Block deployment when a required resource configuration is missing"* → **CloudFormation Hook** configured to fail the operation (Guard alone is validation, not enforcement).

## Pocket card

| Keyword | Answer |
|---|---|
| Preview changes before update | Change Sets |
| Many accounts + Regions | StackSets; service-managed permissions use Organizations trusted access |
| Keep data on stack delete | DeletionPolicy Retain / Snapshot (supported types) |
| Preserve old resource during replacement | UpdateReplacePolicy |
| Detect out-of-band edits | Drift Detection (supported resources/properties only) |
| Infra in Python/TypeScript | CDK |
| Protect resource during updates | Stack Policy |
| Reusable template components | Nested Stacks |
| Existing supported resource, keep it and manage by template | Resource import, then drift detection |
| Enforce checks at provisioning time | CloudFormation Hook configured to fail; Guard alone does not block |
| Share values between stacks | Outputs + Export / ImportValue |
| Only required template section | Resources |
| Failed creation | Automatic rollback in standard mode (failure options can alter behavior) |

You now know how to stamp out infrastructure across many accounts — next comes the question of who governs all those accounts, which is Organizations and Control Tower territory.




## Exam updates and authoritative references

- [Stack failure options](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/stack-failure-options.html): standard rollback is configurable; preserve-successfully-provisioned and Express-mode behavior differ.
- [Resource import](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/import-resources-manually.html): only supported resources can be imported; template configuration must match, and AWS recommends drift detection after import.
- [CloudFormation Hooks](https://docs.aws.amazon.com/cloudformation-cli/latest/hooks-userguide/what-is-cloudformation-hooks.html) and [Guard](https://docs.aws.amazon.com/cfn-guard/latest/ug/what-is-guard.html): Hooks participate in provisioning workflows; Guard evaluates templates and is not an enforcement service by itself.
- [StackSets prerequisites](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/stacksets-prereqs.html): service-managed permissions use Organizations trusted access; self-managed permissions require IAM roles in target accounts.
