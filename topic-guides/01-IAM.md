# Section 1: IAM — Identity and Access Management

## The idea

Every single thing that happens in AWS — launching a server, reading a file, deleting a database — starts with the two questions: **who is making the request?** and **is the request authorized?** IAM provides identity and policy-based access controls for AWS requests; some services also support anonymous or service-specific access paths. It's the front door, the ID checker, and the rulebook, all in one — and it's **free** and **global** (not tied to any region).

Here's the analogy to carry through this whole section: **AWS is a giant office building.** IAM hands out the badges. A **user** is a long-lived identity (though AWS recommends workforce users use IAM Identity Center instead of IAM users). A **group** is a department — everyone in "Developers" gets whatever the department is allowed. A **role** is a **temporary costume**: a visitor's vest that a person, workload, another account, or identity provider can assume for a while, gain its powers, and then stop using. And **policies** are the written rules pinned to the wall saying which badges open which doors.

Role-based temporary credentials are a foundational IAM pattern, so start there.

## Users, groups, roles

| Identity | What it is | When to use |
|---|---|---|
| **User** | IAM identity with a console password and/or long-term access keys | Legacy or specific cases; prefer IAM Identity Center for workforce access across accounts |
| **Group** | A bucket of users that share policies. Groups contain **only users** — never other groups, never roles | Manage permissions by team, not per person |
| **Role** | An identity with permissions but **no standard long-term password or access keys**. It's *assumed* — put on like a costume — and provides **temporary credentials** | Services, cross-account access, federated humans, and workloads outside AWS (for example, IAM Roles Anywhere) |

**The golden rule: never put long-lived access keys on compute.** If an EC2 instance needs to read from S3, you do NOT create a user, generate access keys, and paste them into a config file on the box. Keys on a server can leak, never rotate themselves, and show up in every "what's wrong with this architecture?" exam question. Instead:

- **EC2 → attach an instance role** (delivered via an *instance profile*). The instance fetches auto-rotating temporary credentials from its metadata — no keys ever touch the disk.
- **Lambda → execution role.** The function runs with the permissions in its execution role; Lambda supplies and refreshes temporary credentials for the execution environment.
- **ECS tasks → distinguish two roles.** The **task role** gives application containers AWS permissions. The **task execution role** lets the ECS agent pull images, send logs, and retrieve referenced secrets/parameters. Do not give the application role agent-only permissions.

**THE trap:** any answer choice that says *"store access keys on the instance / in the AMI / in environment variables / in the code"* is wrong. For AWS workloads, use the appropriate role-based credentials; for non-AWS workloads, consider IAM Roles Anywhere or another supported federation method. If the exam says "credentials found hardcoded in an application on EC2" — the fix is *attach an IAM role to the instance*.

## Policy JSON anatomy

A policy is a JSON document. Read the language version, statements, actions, resources, effects, and conditions in the context of the identity or resource the policy applies to. `Version` identifies the policy language version (`2012-10-17` is current); `Sid` is an optional statement label. This example separates bucket-level listing from object-level reads and requires HTTPS:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ListReports",
      "Effect": "Allow",
      "Action": "s3:ListBucket",
      "Resource": "arn:aws:s3:::finance-reports",
      "Condition": { "Bool": { "aws:SecureTransport": "true" } }
    },
    {
      "Sid": "ReadReportObjects",
      "Effect": "Allow",
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::finance-reports/*",
      "Condition": { "Bool": { "aws:SecureTransport": "true" } }
    }
  ]
}
```

- **Statement** — one or more permission rules. Each statement has an `Effect` (`Allow` or `Deny`); `Sid` is optional.
- **Action** — which API calls (`s3:GetObject`, `ec2:*`...). Service prefix + verb.
- **Resource** — which resources, usually identified by an **ARN** (Amazon Resource Name). Some actions do not support resource-level permissions and require `"*"`.
- **Condition** — optional "only if" clauses: only with MFA, only from this IP range, only over HTTPS.

Resource-based policies add a **Principal** field to identify who may access the resource. Service-specific policy syntax has exceptions, so check that service's policy reference.

## How AWS decides yes or no

Memorize this evaluation logic — it's worth several exam questions:

1. **Default for IAM users and roles is implicit deny.** The account root user has broad default permissions, subject to applicable organization policies and other controls.
2. An **Allow** in an applicable policy opens the door.
3. An **explicit Deny in any applicable policy wins** over an Allow.

For IAM users and roles, access must be allowed by the applicable permission policies and must not be blocked by applicable controls. The exact evaluation depends on principal type, resource policy, account boundary, and request context:

```
Request ──► Check all applicable policies and request context
            explicit Deny? ── yes ──► ✘ Denied
            otherwise, does an applicable Allow survive all applicable limits?
               (identity/resource policies, boundary/session policy,
                SCP/RCP, and possibly VPC endpoint policy) ──► ✔ / ✘
```

*Important nuance: in the same account, an identity-policy Allow or resource-policy Allow can be enough in common cases, but resource-policy grants to a user ARN, role ARN, or role-session ARN interact differently with implicit denies from boundaries and session policies. For cross-account access, both the caller side and resource-owning side generally must allow the request. SCPs constrain principals in member accounts, not the management account or service-linked roles; RCPs constrain supported resources in accounts where they apply.*

**THE trap:** *"A user's policy clearly says Allow, but the action fails."* Check for an explicit Deny, an implicit deny from an applicable policy limit (such as an SCP, permissions boundary, or session policy), a missing resource-policy allow, or a failed condition/endpoint policy. Allow + Deny = Deny. Every time.

## The policy types table

| Policy type | Attached to | What it does |
|---|---|---|
| **Identity-based** | User, group, or role | The everyday "what can this identity do" |
| **Resource-based** | The resource itself (S3 bucket policy, SQS queue policy...) | "Who can touch *me*" — has a `Principal`, enables cross-account grants |
| **Permission boundary** | A user or role | A **maximum ceiling** for that one identity. Grants nothing itself — effective perms = identity policy ∩ boundary |
| **SCP** (Service Control Policy) | Organization root/OUs/accounts in **AWS Organizations** | Sets the maximum permissions for principals in member accounts, including the member-account root user. Does **not** affect the management account or service-linked roles; grants nothing |
| **RCP** (Resource Control Policy) | Organization root/OUs/accounts in **AWS Organizations** | A ceiling on permissions that can be granted to supported resources in member accounts; grants nothing |
| **VPC endpoint policy** | A VPC endpoint | Filters which principals/actions/resources can use that endpoint; it does not replace identity or resource permissions |
| **Session policy** | Passed when creating a supported STS role or federated-user session | Further limits the permissions for that one session |
| **ACL** (Access Control List) | S3 buckets/objects | Legacy S3-only mechanism. It cannot express JSON conditions or grant directly to specific IAM users; prefer IAM and bucket policies unless an ACL use case is required. Don't confuse with **Network ACLs** (a VPC subnet firewall — totally unrelated) |

**Service-linked role:** an AWS service creates and manages a predefined role so it can act in your account. Its trust and permissions are service-controlled; do not treat it like a customer-managed role.

Ceilings vs grants, one line: **boundary = ceiling for one identity's identity-based permissions; SCP = ceiling for principals in member accounts; RCP = ceiling for supported resources; none grants permissions by itself.**

Exam scenario for boundaries: *"Developers may create their own IAM roles, but must never be able to create roles more powerful than X"* → **permission boundary** (require it on every role they create).

## STS and roles: how the costume gets put on

**STS (Security Token Service)** is the coat-check counter that hands out costumes. When a caller successfully assumes a role, STS returns **temporary credentials** — an access key, secret key, and session token — that expire automatically. For `AssumeRole`, the default session is **1 hour**; the minimum is 15 minutes and the maximum is set on the role (up to 12 hours). Role chaining is limited to **1 hour**. Other federation and service credential flows can have different duration rules. Temporary credentials still need protection while valid, but they reduce reliance on long-lived keys.

A role has two distinct policy concepts to know:

- **Permissions policy** — what the costume lets you do.
- **Trust policy** — **who is allowed to put the costume on.** It's a resource-based policy on the role itself, naming the trusted principal (a service like `ec2.amazonaws.com`, another account, a SAML provider).

**THE traps:** *"Role has the right permissions but the caller cannot assume it"* → inspect the **trust policy** and caller permission for `sts:AssumeRole`. *"A service must use a role to access resources"* → the caller may need `iam:PassRole`, the role trust policy must trust the service, and the role permissions must allow the needed actions. `iam:PassRole` does not grant the caller the role's permissions.

## Cross-account access

Company A's auditors need to read Company B's S3 bucket. The canonical recipe:

1. **Account B (the target)** creates a role with the needed permissions.
2. B sets the role's **trust policy** to trust the appropriate principal in Account A. For a third-party service provider, require its unique `ExternalId` when appropriate to mitigate the confused deputy problem; an ExternalId is an identifier, **not a secret credential**. MFA can be required for supported human role-assumption flows.
3. **Account A's users** get permission to call `sts:AssumeRole` on that role's ARN.
4. They assume it, get temporary credentials, do the work, credentials expire.

No shared passwords or long-term keys. For a principal that should assume permissions in another account, use a **cross-account role and trust policy**. For sharing a supported resource directly, a resource policy or AWS RAM share can be more appropriate; follow the scenario.

## IAM Identity Center (the artist formerly known as AWS SSO)

One human, twelve AWS accounts, twelve passwords? No. **IAM Identity Center** gives your workforce **single sign-on (SSO): one login, a portal, and access to multiple AWS accounts** (plus supported business apps). A **permission set** is a reusable collection of policies assigned to users or groups in target accounts; Identity Center provisions and manages corresponding `AWSReservedSSO_` IAM roles in those accounts.

It also **federates**: connect an external identity provider such as **Okta or Microsoft Entra ID** using **SAML 2.0** for sign-in and typically **SCIM** (or manual provisioning) for users and groups. Active Directory can also be used through IAM Identity Center's supported directory options, including AWS Managed Microsoft AD. SAML authenticates users; it does not itself provision/query users and groups. Access is assigned centrally, and disabling a person in the IdP can stop future sign-ins; remove account assignments and revoke active sessions as part of offboarding.

**Signal decoding:** *"employees already have Active Directory / Okta credentials and shouldn't get separate IAM users"* or *"single sign-on across many AWS accounts"* → **IAM Identity Center**. (For federating *app customers* — sign in with Google/Facebook — that's **Amazon Cognito**, a different topic.)

## MFA and the root account

**MFA (multi-factor authentication)** = a password or other first factor *plus* a second factor (authenticator app, hardware security key/passkey). Policies can check **`aws:MultiFactorAuthPresent`**, but this key is present only for requests made with temporary credentials. A condition using it can behave unexpectedly with long-term IAM user access keys, where the key may be absent. For console/CLI/API MFA enforcement, prefer a carefully designed deny policy that handles missing keys (often `BoolIfExists`) and validate the credential flow; for role access, MFA can also be required in the role's trust policy. *"Require MFA for sensitive actions"* → use the appropriate MFA condition and account for the principal's credential type.

The **root user** (associated with the email used to create the account) has broad account-level privileges and can't have IAM identity policies or a permissions boundary attached. SCPs constrain root in **member accounts**, but do not affect the organization's management account. Best practice:

- **Enable MFA on root**. AWS requires root-user MFA for standalone, management, and member accounts; users must register MFA within 35 days of their first console sign-in attempt if it is not already enabled. Organizations can centrally remove member-account root credentials when root access management is enabled.
- **Delete root access keys** (never create them).
- **Don't use root for daily work** — use an administrative identity in IAM Identity Center for workforce access; use federation or an assumable role where appropriate. Reserve IAM users for cases that specifically need long-term IAM credentials or where federation is unavailable.
- Use root only for tasks that specifically require root-user credentials; check AWS's current list of root-only tasks.

Three useful review tools: **IAM Access Analyzer** can find external or internal resource access, unused access, and policy-validation issues; external/internal analysis is enabled per Region, while unused-access analysis is organization/account scoped. **Credential reports** summarize IAM user credentials. **Last accessed information** helps investigate unused services/actions. Treat findings as evidence to review before changing access.

## Question patterns

> *"An application on EC2 needs to write to DynamoDB. What's the MOST secure way to provide credentials?"* → **IAM role attached to the instance (instance profile)** — never access keys on the box.

> *"A Lambda function must read from an S3 bucket. How should it authenticate?"* → **Lambda execution role** with S3 read permissions — same role-based credential pattern.

> *"Users in Account A need temporary access to resources in Account B."* → **Use an Account B role trusted by the intended Account A principal; grant `sts:AssumeRole` to that caller** — then assume via STS. For direct access to a supported shared resource, consider its resource policy or AWS RAM instead.

> *"A user's identity policy allows s3:PutObject, but uploads fail with Access Denied."* → **Look for an explicit Deny — bucket policy, SCP, or permission boundary** — explicit Deny always beats Allow.

> *"An action works in a standalone account but fails in an account inside AWS Organizations."* → Check applicable **SCPs, RCPs, and organization-level policy conditions**, then inspect other policy layers.

> *"Developers may create IAM roles for their apps, but security wants a guarantee those roles can never exceed a defined permission set."* → **Permission boundaries** — "maximum permissions" / "cannot exceed" is the signal.

> *"5,000 employees with existing Active Directory logins need access to multiple AWS accounts without creating IAM users."* → **IAM Identity Center with SAML federation to AD** — "existing corporate directory" + "multiple accounts" + "no IAM users".

> *"An application needs short-lived credentials that expire automatically."* → **STS AssumeRole** — "temporary/short-lived credentials" is literally STS's product.

> *"Require that users can only terminate EC2 instances if they've signed in with MFA."* → **Use an MFA-aware policy condition such as `aws:MultiFactorAuthPresent`** for supported temporary credentials; long-term access keys lack this context key.

> *"A new AWS account was just created. What should be done FIRST to secure it?"* → **Enable MFA on the root user, delete/avoid root access keys, and set up an administrative workforce identity in IAM Identity Center for daily work (or use the appropriate federated/role-based setup).**

## Pocket card

| Keyword in the question | Answer |
|---|---|
| EC2/app needs AWS access, "most secure" | Instance role (instance profile), never keys |
| Lambda needs permissions | Execution role |
| Hardcoded / stored access keys | Wrong — replace with a role |
| Temporary / short-lived role credentials | STS AssumeRole |
| Access across AWS accounts | Role in target account + trust policy |
| Third party assumes your role safely | Unique ExternalId condition in trust policy (identifier, not a password) |
| Role exists but "can't be assumed" | Check caller sts:AssumeRole and role trust policy |
| Service needs to use a role | Caller iam:PassRole + role trust for service + role permissions |
| Allow exists but action denied | Explicit Deny / SCP / permission boundary |
| Member account guardrail, including root | SCP (AWS Organizations; exceptions apply) |
| Cap max permissions of ONE user/role | Permission boundary |
| Policy on the resource, has a Principal | Resource-based policy (e.g., bucket policy) |
| Legacy S3 grant mechanism, avoid | S3 ACL (≠ Network ACL) |
| SSO, one login → many AWS accounts | IAM Identity Center permission sets |
| Federate Okta / Microsoft Entra ID | IAM Identity Center + SAML 2.0 (SCIM or manual provisioning) |
| Federate app customers (Google/Facebook login) | Cognito |
| Require MFA for an action | MFA condition (credential-flow caveats apply) |
| Root account | MFA on, no access keys, don't use daily; use IAM Identity Center/federation for workforce administration |
| Who is my resource shared with externally? | IAM Access Analyzer |
| Find unused users / stale permissions | Credentials report / access advisor |

IAM is the "who may act" layer under everything else — next up, S3, where you'll see these same policies show up on the resource side as bucket policies.


## Current AWS references

- [IAM policy evaluation logic](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_evaluation-logic.html)
- [IAM policy types and permissions](https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies.html)
- [IAM security best practices](https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html)
- [Root user best practices](https://docs.aws.amazon.com/IAM/latest/UserGuide/root-user-best-practices.html)
- [AWS Organizations SCPs](https://docs.aws.amazon.com/organizations/latest/userguide/orgs_manage_policies_scps.html)
- [IAM role session duration](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_manage-assume.html)
- [IAM Identity Center external identity providers](https://docs.aws.amazon.com/singlesignon/latest/userguide/manage-your-identity-source-idp.html)
- [IAM Identity Center permission sets](https://docs.aws.amazon.com/singlesignon/latest/userguide/permissionsetsconcept.html)
- [Amazon ECS task and execution roles](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/security-iam-roles.html)
- [IAM external IDs](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_common-scenarios_third-party.html)
- [IAM service-linked roles](https://docs.aws.amazon.com/IAM/latest/UserGuide/using-service-linked-roles.html)
- [AWS global condition keys](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_condition-keys.html)






