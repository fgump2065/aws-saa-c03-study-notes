# Section 21: Secrets Manager & Parameter Store

## The idea

Every app has secrets — database passwords, API keys, license codes — and the worst place for them is where developers love to put them: hardcoded in the source. AWS gives you two lockboxes, and the exam's whole game is making you pick the right one.

Picture two places to keep a spare house key. **Parameter Store** is a **key hook board in a locked closet**: cheap (free, in fact), tidy, labeled hooks arranged in neat rows — grab whatever key you need. **Secrets Manager** is a **hotel keycard system**: it costs money, but it **automatically reissues the keycards on a schedule**, so even a stolen card goes stale on its own.

Spell out the jargon: both are managed stores for configuration values and secrets, both use KMS for encryption where applicable, both can be fetched by apps at runtime via API. Secrets Manager always encrypts secret values with KMS; Parameter Store uses KMS for `SecureString` parameters only. **A key differentiator is managed rotation support**: Secrets Manager has rotation workflows; Parameter Store has no built-in secret-rotation workflow, though you can build automation around it.

## Secrets Manager — rotation is the whole point

- **Automatic rotation**: Secrets Manager supports managed rotation for some AWS-managed secrets (without a Lambda function) and Lambda-based rotation for supported databases and custom secrets. Current rotation templates cover RDS/Aurora, Redshift, DocumentDB, ElastiCache, and other listed services; confirm support for the exact engine and credential type. Rotation requires correct network access and permissions, and the application must retrieve/refresh the current secret and handle transient credential changes. Parameter Store has no built-in rotation workflow, but custom automation is possible.
- **Current example pricing (US East, verify before budgeting): $0.40 per secret/month + $0.05 per 10,000 API calls.** Lambda rotation, KMS customer-managed keys, and cross-Region replication can add separate charges.
- Secrets up to **64KB**.
- **Cross-account sharing** via resource policies — "share a secret with another AWS account" → Secrets Manager.
- Secret values are encrypted with **KMS**. Secrets Manager API calls are CloudTrail management events; verify your trail captures the needed events and retains them.
- Rotation can be designed to minimize disruption, but is not automatically downtime-free. Apps should refresh cached credentials, retry failed connections, and avoid assuming an environment variable injected at process start updates after rotation.

## Parameter Store (SSM Parameter Store) — free and hierarchical

- **Standard tier has no additional Parameter Store charge**: up to **4KB** per parameter and **10,000 standard parameters per account/Region**. KMS charges can still apply if you use a customer-managed key for `SecureString`.
- **Hierarchical paths**: `/prod/db/password`, `/dev/db/password` — use `GetParametersByPath` and scope IAM permissions by path. **IAM trap:** allowing recursive access to a parent path can expose all descendants, even if a child path has an explicit deny; grant only the narrowest required path.
- **SecureString** type = **KMS-encrypted** value — yes, Parameter Store can store encrypted secrets too.
- **Advanced tier**: up to **8KB** and **100,000 advanced parameters per account/Region**; supports parameter policies (expiration, expiration notification, no-change notification) and cross-account sharing through **AWS RAM**. Advanced parameters, API usage, and optional higher-throughput settings can be chargeable.
- **NO native rotation.** That's the dividing line.

"Store application config / feature flags / license keys / AMI IDs" or "**cheapest** option" → **Parameter Store**.

## The comparison table (memorize this)

| | **Secrets Manager** | **Parameter Store** |
|---|---|---|
| **Managed rotation workflow** | **YES — templates for supported database credentials; custom Lambda for other secrets** | **NO built-in workflow; custom automation possible** |
| Cost | $0.40/secret/month + API calls (current US East example; verify Region) | No additional charge for standard tier; advanced and some KMS usage can cost |
| Max size | 64KB | 4KB (8KB advanced) |
| Hierarchy | flat names | **paths** `/prod/db/...` |
| Cross-account sharing | Resource policy + identity policy; customer-managed KMS key shared separately | Advanced parameters via AWS RAM; SecureString requires customer-managed KMS key shared separately |
| KMS encryption | Always; AWS-managed key by default, CMK required for cross-account | SecureString only; standard/advanced use symmetric KMS keys |
| Built for | secrets that must rotate | config + secrets that don't |

```
"rotate automatically"? ──yes──▶ Secrets Manager
        │no
"cheapest / config / hierarchy"? ──▶ Parameter Store
```

## The runtime pattern (the "fix the hardcoded password" answer)

Both integrate with **Lambda and ECS**, but environment injection and runtime retrieval behave differently. ECS can inject secret values at task start; later secret rotation does not update an already-running task automatically. For applications that need fresh values, retrieve at runtime and refresh/cache with an appropriate TTL:

```
App (EC2/Lambda/ECS)
  │  IAM role attached — NO credentials in code or env files
  ▼
GetSecretValue / GetParameter (at runtime)
  ▼
KMS decrypts transparently ──▶ app connects to DB
```

**THE trap:** never hardcode credentials in source, AMIs, or repository files. Give the workload an IAM role with least-privilege read access. Use ECS secret injection for startup-time credentials or runtime retrieval when the application must refresh after rotation; neither service automatically guarantees zero downtime.

## Question patterns

> *"Automatically rotate the RDS database password every 30 days."* → **Secrets Manager** (native RDS rotation via built-in Lambda).

> *"Store application configuration values at the lowest possible cost."* → **Parameter Store standard tier** (free).

> *"Organize config per environment like /prod/db/url and /dev/db/url, with IAM scoped per environment."* → **Parameter Store hierarchical paths**.

> *"Share a database secret with an application in another AWS account."* → **Secrets Manager resource policy + caller IAM policy + customer-managed KMS key access**, or an **advanced Parameter Store parameter via AWS RAM**; for SecureString, share the customer-managed KMS key separately.

> *"Developers hardcoded the DB password in the code — what's the fix?"* → **Secrets Manager or SecureString + workload IAM role, app fetches at runtime** (never in code or repository files).

> *"Store a small encrypted value at the lowest service cost."* → **Parameter Store standard SecureString** (no Parameter Store charge; check any KMS key and throughput charges).

> *"Reduce downtime during credential rotation."* → **Secrets Manager alternating-users strategy** where supported, plus application refresh/retry logic. Rotation alone does not guarantee zero downtime.

> *"Secret is 20KB of JSON credentials."* → **Secrets Manager** (64KB limit; Parameter Store caps at 4/8KB).

> *"Audit who accessed the database secret."* → **Either service + CloudTrail**; capture the relevant management events and retain the trail records.

## Pocket card

| Keyword | Answer |
|---|---|
| "Automatic rotation" (any phrasing) | Secrets Manager |
| RDS/Redshift/DocumentDB creds | Secrets Manager (built-in rotation Lambda) |
| Cheapest / free config store | Parameter Store standard |
| Hierarchical paths /prod/... | Parameter Store |
| Cross-account secret sharing | Secrets Manager resource policy + caller IAM + shared customer-managed KMS key; or Parameter Store advanced + AWS RAM (SecureString also needs shared CMK) |
| Encrypted parameter | Parameter Store SecureString; KMS request charges may apply for a customer-managed key |
| > 8KB secret | Secrets Manager (64KB) |
| Hardcoded password fix | Secrets Manager + IAM role runtime fetch |
| Low-disruption credential rotation | Secrets Manager + compatible app refresh/retry behavior |
| Secrets Manager price | Per-secret + API-call charges; check current Region pricing |

### Official references

- [Secrets Manager pricing](https://aws.amazon.com/secrets-manager/pricing/)
- [Secrets Manager rotation](https://docs.aws.amazon.com/secretsmanager/latest/userguide/rotating-secrets.html)
- [Secrets Manager rotation templates](https://docs.aws.amazon.com/secretsmanager/latest/userguide/reference_available-rotation-templates.html)
- [Secrets Manager cross-account access](https://docs.aws.amazon.com/secretsmanager/latest/userguide/auth-and-access_examples_cross.html)
- [Parameter Store tiers](https://docs.aws.amazon.com/systems-manager/latest/userguide/systems-manager-parameter-store.html)
- [Parameter Store cross-account sharing](https://docs.aws.amazon.com/systems-manager/latest/userguide/parameter-store-shared-parameters.html)
- [Parameter Store SecureString KMS encryption](https://docs.aws.amazon.com/systems-manager/latest/userguide/secure-string-parameter-kms-encryption.html)
- [Restricting Parameter Store access by path](https://docs.aws.amazon.com/systems-manager/latest/userguide/ps-restrict-parameter-access.html)

Keys from Section 20 encrypt these secrets, CloudTrail from Section 19 audits access when configured to retain the needed events — the monitoring, key, and secret stories connect directly to exam scenarios.
